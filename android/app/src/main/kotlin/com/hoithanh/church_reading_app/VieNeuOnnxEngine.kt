package com.hoithanh.church_reading_app

import ai.onnxruntime.OnnxTensor
import ai.onnxruntime.OrtEnvironment
import ai.onnxruntime.OrtSession
import java.io.File
import java.io.FileInputStream
import java.io.FileOutputStream
import java.io.RandomAccessFile
import java.nio.ByteBuffer
import java.nio.ByteOrder
import java.nio.FloatBuffer
import java.nio.LongBuffer
import java.nio.MappedByteBuffer
import java.nio.channels.FileChannel
import java.nio.charset.StandardCharsets
import java.util.Random
import java.util.zip.GZIPInputStream
import kotlin.math.cos
import kotlin.math.exp
import kotlin.math.max
import kotlin.math.min
import kotlin.math.roundToInt

/**
 * Bộ máy VieNeu-TTS v3 Nano (.onnx) chạy 100% trực tiếp trên CPU điện thoại Android
 * (ONNX Runtime Android C++ ARM64/ARMv7), hoàn toàn KHÔNG lệ thuộc giọng hệ thống hay Internet
 * sau khi tải gói mô hình lần đầu.
 *
 * Tối ưu RAM siêu nhẹ cho Android 15/16:
 * - Giải nén streaming `sea_g2p.bin.gz` thẳng ra tệp `sea_g2p.bin` (chỉ 16 KB RAM) và đọc qua MappedByteBuffer (0 MB Java Heap)
 * - Nạp 4 mô hình `.onnx` với `BASIC_OPT` + tắt memory pattern & CPU arena thừa để tránh sốc RAM OOM
 */
class VieNeuOnnxEngine {
    companion object {
        private const val SAMPLE_RATE = 24000
        private const val FLOW_FPS = 15.625
        private const val STRIDE_FLOATS = 192 + 50 * 256 // 12,992 float32 per voice

        private val VOICE_SLOTS = mapOf(
            "null_cfg" to 0,
            "minh_quan" to 1,
            "adam" to 2,
            "ai_han" to 3,
            "my_duyen" to 4,
            "duc_tri" to 5,
            "huu_quan" to 6,
            "xuan_tien" to 7,
            "mai_anh" to 8,
            "truc_ly" to 9,
            "anh_khoi" to 10,
            "manh_dung" to 11,
        )

        private val VOCAB: Map<Char, Long> = mapOf(
            ' ' to 3L, '!' to 4L, ',' to 5L, '-' to 6L, '.' to 7L,
            '1' to 8L, '2' to 9L, '4' to 10L, '5' to 11L, '6' to 12L, '7' to 13L, '?' to 14L,
            'a' to 15L, 'b' to 16L, 'c' to 17L, 'd' to 18L, 'e' to 19L, 'f' to 20L,
            'h' to 21L, 'i' to 22L, 'j' to 23L, 'k' to 24L, 'l' to 25L, 'm' to 26L,
            'n' to 27L, 'o' to 28L, 'p' to 29L, 's' to 30L, 't' to 31L, 'u' to 32L,
            'v' to 33L, 'w' to 34L, 'x' to 35L, 'y' to 36L, 'z' to 37L,
            'æ' to 38L, 'ð' to 39L, 'ŋ' to 40L, 'ɐ' to 41L, 'ɑ' to 42L, 'ɔ' to 43L,
            'ɗ' to 44L, 'ə' to 45L, 'ɚ' to 46L, 'ɛ' to 47L, 'ɜ' to 48L, 'ɡ' to 49L,
            'ɣ' to 50L, 'ɪ' to 51L, 'ɲ' to 52L, 'ɹ' to 53L, 'ɾ' to 54L, 'ʃ' to 55L,
            'ʊ' to 56L, 'ʌ' to 57L, 'ʐ' to 58L, 'ʒ' to 59L, 'ˈ' to 60L, 'ˌ' to 61L,
            'ː' to 62L, '̪' to 63L, 'θ' to 64L, 'ᵻ' to 65L, 'ʔ' to 66L, '̩' to 67L,
            '̃' to 68L, 'ʲ' to 69L, 'ɬ' to 70L, 'r' to 71L,
        )
    }

    private val lock = Any()
    private var initializedDir: String? = null

    private var env: OrtEnvironment? = null
    private var sText: OrtSession? = null
    private var sDur: OrtSession? = null
    private var sVe: OrtSession? = null
    private var sDec: OrtSession? = null

    private var g2pDict: SeapDict? = null
    private var voicesFloat32: FloatArray? = null
    private var thucDoanFloat32: FloatArray? = null
    private var nullCtxData: FloatArray? = null
    private var nullCtxShape: LongArray? = null

    private val rng = Random()

    fun isReady(): Boolean = synchronized(lock) {
        sText != null && sDur != null && sVe != null && sDec != null && g2pDict != null
    }

    fun init(modelDirPath: String): Boolean = synchronized(lock) {
        if (isReady() && initializedDir == modelDirPath) {
            if (thucDoanFloat32 == null) {
                loadThucDoanIfPresent(File(modelDirPath))
            }
            return true
        }

        val dir = File(modelDirPath)
        val required = listOf(
            "text_encoder.onnx",
            "duration_predictor.onnx",
            "vector_estimator.onnx",
            "vector_estimator.data0",
            "vector_estimator.data1",
            "codec_decoder.onnx",
            "codec_decoder.data0",
            "codec_decoder.data1",
            "voices_v3_nano.bin",
            "sea_g2p.bin.gz",
        )
        for (name in required) {
            val f = File(dir, name)
            if (!f.exists() || f.length() == 0L) {
                return false
            }
        }

        releaseLocked()

        try {
            // 1. Giải nén streaming sea_g2p.bin.gz ra ổ đĩa (16 KB RAM) rồi memory-map (0 MB Java Heap)
            val g2pBinFile = ensureUncompressedG2pFile(dir)
            g2pDict = SeapDict.openMapped(g2pBinFile)

            // 2. Nạp bảng giọng (~620 KB + 51 KB)
            voicesFloat32 = readLittleEndianFloats(File(dir, "voices_v3_nano.bin"))
            loadThucDoanIfPresent(dir)

            // 3. Khởi tạo ONNX Runtime với cấu hình tiết kiệm RAM cho điện thoại Android
            val ortEnv = OrtEnvironment.getEnvironment()
            env = ortEnv
            OrtSession.SessionOptions().use { opts ->
                opts.setOptimizationLevel(OrtSession.SessionOptions.OptLevel.BASIC_OPT)
                opts.setMemoryPatternOptimization(false)
                opts.setCPUArenaAllocator(false)
                val threads = max(1, min(2, Runtime.getRuntime().availableProcessors() / 2))
                opts.setIntraOpNumThreads(threads)
                opts.setInterOpNumThreads(1)
                try {
                    opts.addConfigEntry("session.use_env_allocators", "1")
                } catch (_: Throwable) {}

                sText = ortEnv.createSession(File(dir, "text_encoder.onnx").absolutePath, opts)
                sDur = ortEnv.createSession(File(dir, "duration_predictor.onnx").absolutePath, opts)
                sVe = ortEnv.createSession(File(dir, "vector_estimator.onnx").absolutePath, opts)
                sDec = ortEnv.createSession(File(dir, "codec_decoder.onnx").absolutePath, opts)
            }

            // 4. Tính sẵn vector ngữ cảnh không điều kiện (CFG) 1 lần duy nhất
            val (_, nullStyle) = getVoiceArrays("null_cfg")
            val nullIds = longArrayOf(1L, 2L)
            OnnxTensor.createTensor(ortEnv, LongBuffer.wrap(nullIds), longArrayOf(1L, 2L)).use { idsT ->
                OnnxTensor.createTensor(ortEnv, FloatBuffer.wrap(nullStyle), longArrayOf(1L, 50L, 256L)).use { styleT ->
                    sText!!.run(mapOf("ids" to idsT, "style" to styleT)).use { res ->
                        val outT = res[0] as OnnxTensor
                        val fb = outT.floatBuffer
                        val arr = FloatArray(fb.remaining())
                        fb.get(arr)
                        nullCtxData = arr
                        nullCtxShape = outT.info.shape
                    }
                }
            }

            initializedDir = modelDirPath
            true
        } catch (t: Throwable) {
            releaseLocked()
            throw t
        }
    }

    private fun loadThucDoanIfPresent(dir: File) {
        val tdFile = File(dir, "thuc_doan_v3_nano.bin")
        if (tdFile.exists() && tdFile.length() == (STRIDE_FLOATS * 4).toLong()) {
            thucDoanFloat32 = readLittleEndianFloats(tdFile)
        }
    }

    fun synthesizeToWavFile(
        modelDirPath: String,
        text: String,
        voiceKey: String,
        speed: Double,
        outputPath: String,
    ): Boolean = synchronized(lock) {
        if (!isReady() || initializedDir != modelDirPath) {
            if (!init(modelDirPath)) return false
        }

        val ortEnv = env ?: return false
        val textSession = sText ?: return false
        val durSession = sDur ?: return false
        val veSession = sVe ?: return false
        val decSession = sDec ?: return false
        val dict = g2pDict ?: return false
        val nullCtxArr = nullCtxData ?: return false
        val nullCtxDims = nullCtxShape ?: return false

        val phonemes = dict.phonemizeVietnamese(text)
        if (phonemes.isBlank()) return false

        val idsArr = encodePhonemes(phonemes)
        val seqLen = idsArr.size
        val (spk, style) = getVoiceArrays(voiceKey)
        val (nullSpk, nullStyle) = getVoiceArrays("null_cfg")

        val maskBool = arrayOf(BooleanArray(seqLen) { true })
        val nullMaskBool = arrayOf(BooleanArray(2) { true })

        OnnxTensor.createTensor(ortEnv, LongBuffer.wrap(idsArr), longArrayOf(1L, seqLen.toLong())).use { idsT ->
            OnnxTensor.createTensor(ortEnv, maskBool).use { maskT ->
                OnnxTensor.createTensor(ortEnv, nullMaskBool).use { nullMaskT ->
                    OnnxTensor.createTensor(ortEnv, FloatBuffer.wrap(spk), longArrayOf(1L, 192L)).use { spkT ->
                        OnnxTensor.createTensor(ortEnv, FloatBuffer.wrap(style), longArrayOf(1L, 50L, 256L)).use { styleT ->
                            OnnxTensor.createTensor(ortEnv, FloatBuffer.wrap(nullSpk), longArrayOf(1L, 192L)).use { nullSpkT ->
                                OnnxTensor.createTensor(ortEnv, FloatBuffer.wrap(nullStyle), longArrayOf(1L, 50L, 256L)).use { nullStyleT ->
                                    OnnxTensor.createTensor(ortEnv, FloatBuffer.wrap(nullCtxArr), nullCtxDims).use { nullCtxT ->
                                        // 1. Text Encoder
                                        val ctxArr: FloatArray
                                        val ctxDims: LongArray
                                        textSession.run(mapOf("ids" to idsT, "style" to styleT)).use { res ->
                                            val t = res[0] as OnnxTensor
                                            val fb = t.floatBuffer
                                            ctxArr = FloatArray(fb.remaining())
                                            fb.get(ctxArr)
                                            ctxDims = t.info.shape
                                        }

                                        OnnxTensor.createTensor(ortEnv, FloatBuffer.wrap(ctxArr), ctxDims).use { ctxT ->
                                            // 2. Duration Predictor
                                            val logS: Float
                                            durSession.run(
                                                mapOf(
                                                    "ctx" to ctxT,
                                                    "ctx_mask" to maskT,
                                                    "spk" to spkT,
                                                )
                                            ).use { res ->
                                                val t = res[0] as OnnxTensor
                                                logS = t.floatBuffer.get(0)
                                            }

                                            val safeSpeed = speed.coerceIn(0.5, 2.0)
                                            val secs = min(exp(logS.toDouble()) / safeSpeed, 15.0)
                                            val framesT = max(2, (secs * FLOW_FPS).roundToInt())

                                            // 3. Flow-Matching Vector Estimator (8 Euler steps, sway=-1, cfg=3.0)
                                            val xLen = 144 * framesT
                                            val xData = FloatArray(xLen) { rng.nextGaussian().toFloat() }
                                            val steps = 8
                                            val sway = -1.0
                                            val cfg = 3.0f
                                            val tg = DoubleArray(steps + 1) { i ->
                                                val u = i.toDouble() / steps
                                                u + sway * (cos((Math.PI / 2.0) * u) - 1.0 + u)
                                            }

                                            val xShape = longArrayOf(1L, 144L, framesT.toLong())
                                            val tShape = longArrayOf(1L)

                                            for (step in 0 until steps) {
                                                OnnxTensor.createTensor(ortEnv, FloatBuffer.wrap(xData), xShape).use { xT ->
                                                    OnnxTensor.createTensor(
                                                        ortEnv,
                                                        FloatBuffer.wrap(floatArrayOf(tg[step].toFloat())),
                                                        tShape
                                                    ).use { tT ->
                                                        val vCond: FloatArray
                                                        veSession.run(
                                                            mapOf(
                                                                "x" to xT,
                                                                "t" to tT,
                                                                "ctx" to ctxT,
                                                                "ctx_mask" to maskT,
                                                                "spk" to spkT,
                                                                "style" to styleT,
                                                            )
                                                        ).use { res ->
                                                            val out = res[0] as OnnxTensor
                                                            val fb = out.floatBuffer
                                                            vCond = FloatArray(fb.remaining())
                                                            fb.get(vCond)
                                                        }

                                                        val vUncond: FloatArray
                                                        veSession.run(
                                                            mapOf(
                                                                "x" to xT,
                                                                "t" to tT,
                                                                "ctx" to nullCtxT,
                                                                "ctx_mask" to nullMaskT,
                                                                "spk" to nullSpkT,
                                                                "style" to nullStyleT,
                                                            )
                                                        ).use { res ->
                                                            val out = res[0] as OnnxTensor
                                                            val fb = out.floatBuffer
                                                            vUncond = FloatArray(fb.remaining())
                                                            fb.get(vUncond)
                                                        }

                                                        val dt = (tg[step + 1] - tg[step]).toFloat()
                                                        for (j in 0 until xLen) {
                                                            val v = vUncond[j] + cfg * (vCond[j] - vUncond[j])
                                                            xData[j] += dt * v
                                                        }
                                                    }
                                                }
                                            }

                                            // 4. Codec Decoder -> 24 kHz waveform
                                            val wavSamples: FloatArray
                                            OnnxTensor.createTensor(ortEnv, FloatBuffer.wrap(xData), xShape).use { xFinal ->
                                                decSession.run(mapOf("x" to xFinal)).use { res ->
                                                    val out = res[0] as OnnxTensor
                                                    val fb = out.floatBuffer
                                                    wavSamples = FloatArray(fb.remaining())
                                                    fb.get(wavSamples)
                                                }
                                            }

                                            writeWav24k(wavSamples, File(outputPath))
                                            true
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    private fun getVoiceArrays(voiceKey: String): Pair<FloatArray, FloatArray> {
        if (voiceKey == "thuc_doan" && thucDoanFloat32 != null) {
            val td = thucDoanFloat32!!
            val spk = td.copyOfRange(0, 192)
            val style = td.copyOfRange(192, STRIDE_FLOATS)
            return spk to style
        }
        val voices = voicesFloat32!!
        val slot = VOICE_SLOTS[voiceKey] ?: VOICE_SLOTS["ai_han"]!!
        val base = slot * STRIDE_FLOATS
        val spk = voices.copyOfRange(base, base + 192)
        val style = voices.copyOfRange(base + 192, base + STRIDE_FLOATS)
        return spk to style
    }

    private fun encodePhonemes(phonemes: String): LongArray {
        val ids = ArrayList<Long>(phonemes.length + 2)
        ids.add(1L) // <bos>
        for (ch in phonemes) {
            val id = VOCAB[ch]
            if (id != null) ids.add(id)
        }
        ids.add(2L) // <eos>
        return ids.toLongArray()
    }

    /// Giải nén streaming sea_g2p.bin.gz thẳng ra tệp sea_g2p.bin trên bộ nhớ máy (chỉ dùng 16 KB RAM)
    /// để các lần sau mở tức thì trong 1ms bằng MappedByteBuffer mà tốn 0 MB Java Heap.
    private fun ensureUncompressedG2pFile(dir: File): File {
        val gzFile = File(dir, "sea_g2p.bin.gz")
        val binFile = File(dir, "sea_g2p.bin")
        if (binFile.exists() &&
            binFile.length() > 1024 &&
            binFile.lastModified() >= gzFile.lastModified() &&
            hasSeapMagicHeader(binFile)
        ) {
            return binFile
        }

        val tmpFile = File(dir, "sea_g2p.bin.tmp")
        if (tmpFile.exists()) tmpFile.delete()
        try {
            GZIPInputStream(FileInputStream(gzFile)).use { gz ->
                FileOutputStream(tmpFile).use { fos ->
                    val buf = ByteArray(16384)
                    while (true) {
                        val n = gz.read(buf)
                        if (n <= 0) break
                        fos.write(buf, 0, n)
                    }
                    fos.fd.sync()
                }
            }
            if (!hasSeapMagicHeader(tmpFile)) {
                tmpFile.delete()
                throw IllegalStateException("Tệp từ điển sea_g2p.bin.gz không hợp lệ sau khi giải nén.")
            }
            if (binFile.exists()) binFile.delete()
            if (!tmpFile.renameTo(binFile)) {
                tmpFile.copyTo(binFile, overwrite = true)
                tmpFile.delete()
            }
            return binFile
        } catch (t: Throwable) {
            try { tmpFile.delete() } catch (_: Throwable) {}
            throw t
        }
    }

    private fun hasSeapMagicHeader(file: File): Boolean {
        if (!file.exists() || file.length() < 32) return false
        return try {
            FileInputStream(file).use { fis ->
                val hdr = ByteArray(4)
                fis.read(hdr) == 4 &&
                    hdr[0] == 0x53.toByte() &&
                    hdr[1] == 0x45.toByte() &&
                    hdr[2] == 0x41.toByte() &&
                    hdr[3] == 0x50.toByte()
            }
        } catch (_: Throwable) {
            false
        }
    }

    private fun readLittleEndianFloats(file: File): FloatArray {
        val bytes = file.readBytes()
        val bb = ByteBuffer.wrap(bytes).order(ByteOrder.LITTLE_ENDIAN)
        val out = FloatArray(bytes.size / 4)
        bb.asFloatBuffer().get(out)
        return out
    }

    private fun trimSilenceSamples(samples: FloatArray): FloatArray {
        if (samples.size <= 1600) return samples
        val threshold = 0.0075f
        val win = 48 // 2ms window để tránh cắt mất phụ âm nhẹ đầu/cuối từ
        var start = 0
        while (start + win < samples.size) {
            var peak = 0f
            for (k in 0 until win) {
                val a = kotlin.math.abs(samples[start + k])
                if (a > peak) peak = a
            }
            if (peak >= threshold) break
            start += win
        }

        var end = samples.size
        while (end - win > start) {
            var peak = 0f
            for (k in 1..win) {
                val a = kotlin.math.abs(samples[end - k])
                if (a > peak) peak = a
            }
            if (peak >= threshold) break
            end -= win
        }

        // Giữ lại khoảng thở siêu ngắn tự nhiên (~22ms đầu, ~42ms cuối) để nối câu mềm mượt
        val keepLead = 528
        val keepTrail = 1008
        val trimmedStart = max(0, start - keepLead)
        val trimmedEnd = min(samples.size, end + keepTrail)
        if (trimmedEnd <= trimmedStart + 240) return samples
        return samples.copyOfRange(trimmedStart, trimmedEnd)
    }

    private fun writeWav24k(rawSamples: FloatArray, outFile: File) {
        val samples = trimSilenceSamples(rawSamples)
        // Fade-in 10ms & fade-out 14ms theo đường cong cosine (Hann) tránh tiếng "tách" giữa các câu
        val fadeIn = min(240, samples.size / 4)
        for (i in 0 until fadeIn) {
            val w = 0.5f * (1f - cos(Math.PI * i / fadeIn).toFloat())
            samples[i] *= w
        }
        val fadeOut = min(336, samples.size / 4)
        for (i in 0 until fadeOut) {
            val w = 0.5f * (1f - cos(Math.PI * i / fadeOut).toFloat())
            samples[samples.size - 1 - i] *= w
        }

        val dataBytes = samples.size * 2
        val header = ByteBuffer.allocate(44 + dataBytes).order(ByteOrder.LITTLE_ENDIAN)
        header.put("RIFF".toByteArray(StandardCharsets.US_ASCII))
        header.putInt(36 + dataBytes)
        header.put("WAVE".toByteArray(StandardCharsets.US_ASCII))
        header.put("fmt ".toByteArray(StandardCharsets.US_ASCII))
        header.putInt(16)
        header.putShort(1) // PCM
        header.putShort(1) // Mono
        header.putInt(SAMPLE_RATE)
        header.putInt(SAMPLE_RATE * 2)
        header.putShort(2)
        header.putShort(16)
        header.put("data".toByteArray(StandardCharsets.US_ASCII))
        header.putInt(dataBytes)
        for (s in samples) {
            val clamped = s.coerceIn(-1f, 1f)
            header.putShort((clamped * 32767f).roundToInt().toShort())
        }
        outFile.parentFile?.mkdirs()
        FileOutputStream(outFile).use { fos ->
            fos.write(header.array())
        }
    }

    private fun releaseLocked() {
        try { sText?.close() } catch (_: Throwable) {}
        try { sDur?.close() } catch (_: Throwable) {}
        try { sVe?.close() } catch (_: Throwable) {}
        try { sDec?.close() } catch (_: Throwable) {}
        try { g2pDict?.close() } catch (_: Throwable) {}
        sText = null
        sDur = null
        sVe = null
        sDec = null
        g2pDict = null
        initializedDir = null
    }

    fun close() = synchronized(lock) {
        releaseLocked()
    }

    /**
     * Exact SEAP v1/v2 Binary Dictionary Reader dùng MappedByteBuffer (0 MB Java Heap)
     * + phát âm riêng chữ Christ/Krist -> /kɹˈiːst/.
     */
    private class SeapDict private constructor(
        private val bb: MappedByteBuffer,
        private val raf: RandomAccessFile,
    ) {
        companion object {
            fun openMapped(file: File): SeapDict {
                val raf = RandomAccessFile(file, "r")
                try {
                    val channel = raf.channel
                    val size = channel.size()
                    require(size >= 32 && size <= Int.MAX_VALUE) {
                        "Kích thước từ điển SEAP không hợp lệ: $size"
                    }
                    val mapped = channel.map(FileChannel.MapMode.READ_ONLY, 0, size)
                    mapped.order(ByteOrder.LITTLE_ENDIAN)
                    return SeapDict(mapped, raf)
                } catch (t: Throwable) {
                    try { raf.close() } catch (_: Throwable) {}
                    throw t
                }
            }
        }

        private val fileSize: Int = bb.limit()
        private val version: Int
        private val stringCount: Int
        private val mergedCount: Int
        private val commonCount: Int
        private val stringOffsetsPos: Int
        private val mergedPos: Int
        private val commonPos: Int
        private val stringBase: Int

        init {
            require(
                fileSize >= 32 &&
                    bb.get(0) == 0x53.toByte() &&
                    bb.get(1) == 0x45.toByte() &&
                    bb.get(2) == 0x41.toByte() &&
                    bb.get(3) == 0x50.toByte()
            ) { "Invalid SEAP dictionary header" }
            version = bb.getInt(4)
            stringCount = bb.getInt(8)
            mergedCount = bb.getInt(12)
            commonCount = bb.getInt(16)
            stringOffsetsPos = bb.getInt(20)
            mergedPos = bb.getInt(24)
            commonPos = bb.getInt(28)
            stringBase = if (version >= 2) 48 else 32
        }

        fun close() {
            try { raf.close() } catch (_: Throwable) {}
        }

        private fun getStringStart(id: Int): Int {
            if (id < 0 || id >= stringCount) return -1
            return stringBase + bb.getInt(stringOffsetsPos + id * 4)
        }

        private fun getStringEnd(start: Int): Int {
            var end = start
            while (end < fileSize && bb.get(end) != 0.toByte()) end++
            return end
        }

        private fun getString(id: Int): String {
            val s = getStringStart(id)
            if (s < 0) return ""
            val e = getStringEnd(s)
            val len = e - s
            if (len <= 0) return ""
            val tmp = ByteArray(len)
            for (i in 0 until len) {
                tmp[i] = bb.get(s + i)
            }
            return String(tmp, StandardCharsets.UTF_8)
        }

        private fun compareKey(id: Int, targetUtf8: ByteArray): Int {
            val s = getStringStart(id)
            if (s < 0) return -1
            val e = getStringEnd(s)
            val lenA = e - s
            val lenB = targetUtf8.size
            val minLen = min(lenA, lenB)
            for (i in 0 until minLen) {
                val diff = (bb.get(s + i).toInt() and 0xFF) - (targetUtf8[i].toInt() and 0xFF)
                if (diff != 0) return diff
            }
            return lenA - lenB
        }

        private fun lookupMerged(wordUtf8: ByteArray): String? {
            var lo = 0
            var hi = mergedCount - 1
            while (lo <= hi) {
                val mid = (lo + hi) ushr 1
                val ptr = mergedPos + mid * 8
                val wId = bb.getInt(ptr)
                val cmp = compareKey(wId, wordUtf8)
                when {
                    cmp == 0 -> return getString(bb.getInt(ptr + 4))
                    cmp < 0 -> lo = mid + 1
                    else -> hi = mid - 1
                }
            }
            return null
        }

        private fun lookupCommonVi(wordUtf8: ByteArray): String? {
            var lo = 0
            var hi = commonCount - 1
            while (lo <= hi) {
                val mid = (lo + hi) ushr 1
                val ptr = commonPos + mid * 12
                val wId = bb.getInt(ptr)
                val cmp = compareKey(wId, wordUtf8)
                when {
                    cmp == 0 -> return getString(bb.getInt(ptr + 4))
                    cmp < 0 -> lo = mid + 1
                    else -> hi = mid - 1
                }
            }
            return null
        }

        fun phonemizeVietnamese(text: String): String {
            val cleaned = text
                .replace(Regex("[“”\"«»()\\[\\]{}]"), " ")
                .replace(Regex("[—–]"), ", ")
                .replace(Regex("[:;]"), ", ")
                .replace("…", ".")
                .replace(Regex("\\s+"), " ")
                .trim()

            val tokenRegex = Regex("[\\p{L}\\p{N}]+|[.,!?]")
            val digits = arrayOf(
                "x o ŋ m 1", "m o t 6", "h aː j 1", "ɓ aː 1", "ɓ o n 5",
                "n a m 1", "s a w 5", "ɓ a j 4", "t aː m 5", "c i n 5"
            )
            val out = ArrayList<String>()

            for (match in tokenRegex.findAll(cleaned)) {
                val tok = match.value
                if (tok.length == 1 && tok[0] in ".,!?") {
                    if (out.isNotEmpty()) {
                        out[out.lastIndex] = out[out.lastIndex] + tok
                    }
                    continue
                }
                val lower = tok.lowercase()
                if (lower == "christ" || lower == "krist") {
                    out.add("kɹˈiːst")
                    continue
                }
                val utf8 = lower.toByteArray(StandardCharsets.UTF_8)
                var phone = lookupCommonVi(utf8)
                if (phone == null) {
                    phone = lookupMerged(utf8)
                    if (phone != null && phone.startsWith("<en>")) {
                        phone = phone.replace(Regex("</?en>"), "").trim()
                    }
                }
                if (phone != null && phone.isNotEmpty()) {
                    out.add(phone)
                } else if (lower.all { it in '0'..'9' }) {
                    for (ch in lower) {
                        out.add(digits[ch - '0'])
                    }
                }
            }

            var joined = out.joinToString(" ").replace(Regex("\\s+"), " ").trim()
            if (joined.isNotEmpty() && joined.last() !in ".!?") {
                joined += "."
            }
            return joined
        }
    }
}
