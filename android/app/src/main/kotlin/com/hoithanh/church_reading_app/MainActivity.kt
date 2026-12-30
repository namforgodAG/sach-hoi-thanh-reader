package com.hoithanh.church_reading_app

import android.Manifest
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.Executors

class MainActivity : FlutterActivity() {
    private val bgChannelName = "com.hoithanh.church_reading_app/background_audio"
    private val onnxChannelName = "com.hoithanh.church_reading_app/vieneu_onnx"
    private val onnxEngine = VieNeuOnnxEngine()
    private val onnxExecutor = Executors.newSingleThreadExecutor()
    private var requestedNotificationPermission = false

    private fun ensureNotificationPermissionIfNeeded() {
        if (requestedNotificationPermission) return
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            if (checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) !=
                PackageManager.PERMISSION_GRANTED
            ) {
                requestedNotificationPermission = true
                requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), 4611)
            }
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger

        // 1. Kênh điều khiển phát nền & màn hình khóa
        val bgChannel = MethodChannel(messenger, bgChannelName)
        BackgroundAudioService.onRemoteAction = { action ->
            runOnUiThread {
                bgChannel.invokeMethod("remoteAction", action)
            }
        }

        bgChannel.setMethodCallHandler { call, result ->
            when (call.method) {
                "updateNowPlaying" -> {
                    ensureNotificationPermissionIfNeeded()
                    val intent = Intent(this, BackgroundAudioService::class.java).apply {
                        action = BackgroundAudioService.ACTION_UPDATE
                        putExtra("bookTitle", call.argument<String>("bookTitle") ?: "Thiên Thư")
                        putExtra("chapterTitle", call.argument<String>("chapterTitle") ?: "")
                        putExtra("voiceName", call.argument<String>("voiceName") ?: "Thục Đoan")
                        putExtra("isPlaying", call.argument<Boolean>("isPlaying") ?: false)
                        putExtra("speed", call.argument<Double>("speed") ?: 1.0)
                        putExtra("sentenceIndex", call.argument<Int>("sentenceIndex") ?: 0)
                        putExtra("totalSentences", call.argument<Int>("totalSentences") ?: 1)
                    }
                    try {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                            startForegroundService(intent)
                        } else {
                            startService(intent)
                        }
                    } catch (_: Throwable) {
                        // Tránh lỗi hệ thống khi gọi từ nền trên Android 12+
                    }
                    result.success(true)
                }
                "clearNowPlaying" -> {
                    val intent = Intent(this, BackgroundAudioService::class.java).apply {
                        action = BackgroundAudioService.ACTION_CLEAR
                    }
                    try {
                        startService(intent)
                    } catch (_: Throwable) {}
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }

        // 2. Kênh VieNeu-TTS v3 Nano ONNX chạy 100% trực tiếp trên máy Android (Thục Đoan, Ái Hân, Adam...)
        val onnxChannel = MethodChannel(messenger, onnxChannelName)
        onnxChannel.setMethodCallHandler { call, result ->
            when (call.method) {
                "initEngine" -> {
                    val modelDir = call.argument<String>("modelDir") ?: ""
                    onnxExecutor.execute {
                        try {
                            val ok = onnxEngine.init(modelDir)
                            runOnUiThread { result.success(ok) }
                        } catch (t: Throwable) {
                            val detail = "${t.javaClass.simpleName}: ${t.message ?: "Lỗi nạp VieNeu ONNX"}"
                            runOnUiThread {
                                result.error("ONNX_INIT_ERROR", detail, null)
                            }
                        }
                    }
                }
                "synthesizeToFile" -> {
                    val modelDir = call.argument<String>("modelDir") ?: ""
                    val text = call.argument<String>("text") ?: ""
                    val voiceKey = call.argument<String>("voiceKey") ?: "thuc_doan"
                    val speed = call.argument<Double>("speed") ?: 1.0
                    val outputPath = call.argument<String>("outputPath") ?: ""
                    onnxExecutor.execute {
                        try {
                            val ok = onnxEngine.synthesizeToWavFile(
                                modelDirPath = modelDir,
                                text = text,
                                voiceKey = voiceKey,
                                speed = speed,
                                outputPath = outputPath,
                            )
                            runOnUiThread { result.success(ok) }
                        } catch (t: Throwable) {
                            val detail = "${t.javaClass.simpleName}: ${t.message ?: "Lỗi tổng hợp giọng nói"}"
                            runOnUiThread {
                                result.error("ONNX_SYNTH_ERROR", detail, null)
                            }
                        }
                    }
                }
                else -> result.notImplemented()
            }
        }
    }

    override fun onDestroy() {
        try {
            onnxExecutor.execute {
                try {
                    onnxEngine.close()
                } catch (_: Throwable) {}
            }
            onnxExecutor.shutdown()
        } catch (_: Throwable) {}
        super.onDestroy()
    }
}
