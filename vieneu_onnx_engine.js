/**
 * VieNeu-TTS v3 Nano ONNX Engine (100% on-device via onnxruntime-web + Cache API).
 * Runs exact 4 ONNX graphs (text_encoder, duration_predictor, vector_estimator, codec_decoder)
 * + SEAP binary Vietnamese G2P dictionary + Southern Vietnamese Male (Adam) & Female (Ái Hân)
 * + Mỹ Duyên & Đức Trí — zero server inference, zero dependency on iOS/Android device TTS.
 *
 * Upstream Apache-2.0 credits:
 * - VieNeu-TTS v3 Nano & sea-g2p: Pham Nguyen Ngoc Bao (pnnbao97/VieNeu-TTS)
 * - FP16 sharded ONNX web bundle: geminicuasoc/ai-free & khanhphan/sonabooks-vieneu-onnx
 */
(function () {
  'use strict';

  const MODEL_BASE =
    'https://huggingface.co/geminicuasoc/ai-free/resolve/main/vieneu-v3-nano';
  const CACHE_NAME = 'vieneu-v3-nano-onnx-v1';
  const ORT_CDN =
    'https://cdn.jsdelivr.net/npm/onnxruntime-web@1.21.0/dist/ort.min.js';
  const ORT_WASM_DIR =
    'https://cdn.jsdelivr.net/npm/onnxruntime-web@1.21.0/dist/';

  // Exact file list matching manifest.json of geminicuasoc/ai-free/vieneu-v3-nano
  const MODEL_FILES = [
    { name: 'text_encoder.onnx', size: 13340087 },
    { name: 'duration_predictor.onnx', size: 367551 },
    { name: 'vector_estimator.onnx', size: 282270 },
    { name: 'vector_estimator.data0', size: 39878656 },
    { name: 'vector_estimator.data1', size: 37748736 },
    { name: 'codec_decoder.onnx', size: 74657 },
    { name: 'codec_decoder.data0', size: 39198720 },
    { name: 'codec_decoder.data1', size: 10485760 },
    { name: 'voices_v3_nano.bin', size: 623616 },
    { name: 'sea_g2p.bin.gz', size: 15133303 },
  ];
  const TOTAL_BYTES = MODEL_FILES.reduce((s, f) => s + f.size, 0);

  // Exact slot indices verified against voices_v3_nano.bin (51,968 bytes per slot: 192 spk + 50*256 style)
  const VOICE_SLOTS = {
    null_cfg: 0,
    minh_quan: 1,
    adam: 2,       // Nam • Miền Nam (Natural)
    ai_han: 3,     // Nữ • Miền Nam (Clear)
    my_duyen: 4,   // Nữ • Đọc truyện
    duc_tri: 5,    // Nam • Đọc truyện
    huu_quan: 6,
    xuan_tien: 7,
    mai_anh: 8,
    truc_ly: 9,
    anh_khoi: 10,
    manh_dung: 11,
  };

  // Exact phoneme vocabulary from pnnbao-ump/VieNeu-TTS-v3-Nano/config.json
  const VOCAB = {
    '<pad>': 0, '<bos>': 1, '<eos>': 2, ' ': 3, '!': 4, ',': 5, '-': 6, '.': 7,
    '1': 8, '2': 9, '4': 10, '5': 11, '6': 12, '7': 13, '?': 14,
    'a': 15, 'b': 16, 'c': 17, 'd': 18, 'e': 19, 'f': 20, 'h': 21, 'i': 22,
    'j': 23, 'k': 24, 'l': 25, 'm': 26, 'n': 27, 'o': 28, 'p': 29, 's': 30,
    't': 31, 'u': 32, 'v': 33, 'w': 34, 'x': 35, 'y': 36, 'z': 37,
    'æ': 38, 'ð': 39, 'ŋ': 40, 'ɐ': 41, 'ɑ': 42, 'ɔ': 43, 'ɗ': 44, 'ə': 45,
    'ɚ': 46, 'ɛ': 47, 'ɜ': 48, 'ɡ': 49, 'ɣ': 50, 'ɪ': 51, 'ɲ': 52, 'ɹ': 53,
    'ɾ': 54, 'ʃ': 55, 'ʊ': 56, 'ʌ': 57, 'ʐ': 58, 'ʒ': 59, 'ˈ': 60, 'ˌ': 61,
    'ː': 62, '̪': 63, 'θ': 64, 'ᵻ': 65, 'ʔ': 66, '̩': 67, '̃': 68, 'ʲ': 69,
    'ɬ': 70, 'r': 71,
  };

  const SAMPLE_RATE = 24000;
  const FLOW_FPS = 15.625;
  const STRIDE_FLOATS = 192 + 50 * 256; // 12,992 float32 per slot

  const textEncoder = new TextEncoder();
  const textDecoder = new TextDecoder('utf-8');

  let state = {
    status: 'not_installed', // not_installed | downloading | loading | ready | error
    progress: 0.0,
    message: 'Chưa tải gói mô hình VieNeu ONNX (157 MB, tải 1 lần dùng mãi ngoại tuyến)',
    ortLoaded: false,
    sessionsReady: false,
    sText: null,
    sDur: null,
    sVe: null,
    sDec: null,
    voicesFloat32: null,
    thucDoanFloat32: null,
    nullCtx: null,
    nullMask: null,
    g2pDict: null,
    loadingPromise: null,
    audioCtx: null,
    activeSource: null,
  };

  function emitProgress(status, progress, message) {
    state.status = status;
    state.progress = Math.max(0, Math.min(1, progress));
    state.message = message;
    if (typeof window.__vieNeuOnProgress === 'function') {
      try {
        window.__vieNeuOnProgress(
          JSON.stringify({
            status: state.status,
            progress: state.progress,
            message: state.message,
          })
        );
      } catch (_) {}
    }
  }

  // Unlock iOS Safari / Android Chrome Web Audio inside a user tap
  function unlockAudio() {
    try {
      const AC = window.AudioContext || window.webkitAudioContext;
      if (!AC) return;
      if (!state.audioCtx) {
        state.audioCtx = new AC();
      }
      if (state.audioCtx.state === 'suspended') {
        state.audioCtx.resume().catch(() => {});
      }
    } catch (_) {}
  }

  async function ensureOrtScript() {
    if (window.ort) {
      window.ort.env.wasm.wasmPaths = ORT_WASM_DIR;
      window.ort.env.wasm.numThreads = 1; // Safe without COOP/COEP headers on GitHub Pages
      return window.ort;
    }

    let scriptUrl = ORT_CDN;
    let blobUrl = null;
    try {
      if ('caches' in window) {
        const cache = await caches.open(CACHE_NAME);
        let resp = await cache.match(ORT_CDN);
        if (!resp) {
          const fetched = await fetch(ORT_CDN, { mode: 'cors' });
          if (fetched.ok) {
            await cache.put(ORT_CDN, fetched.clone());
            resp = fetched;
          }
        }
        if (resp) {
          const jsText = await resp.text();
          blobUrl = URL.createObjectURL(
            new Blob([jsText], { type: 'application/javascript' })
          );
          scriptUrl = blobUrl;
        }
      }
    } catch (_) {}

    await new Promise((resolve, reject) => {
      const script = document.createElement('script');
      script.src = scriptUrl;
      script.async = true;
      script.onload = resolve;
      script.onerror = () => reject(new Error('Không tải được ONNX Runtime Web.'));
      document.head.appendChild(script);
    });
    if (blobUrl) {
      try { URL.revokeObjectURL(blobUrl); } catch (_) {}
    }
    window.ort.env.wasm.wasmPaths = ORT_WASM_DIR;
    window.ort.env.wasm.numThreads = 1;
    state.ortLoaded = true;
    return window.ort;
  }

  async function isCached() {
    if (!('caches' in window)) return false;
    try {
      const cache = await caches.open(CACHE_NAME);
      for (const f of MODEL_FILES) {
        const hit = await cache.match(`${MODEL_BASE}/${f.name}`);
        if (!hit) return false;
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  async function fetchFileWithCache(cache, fileInfo, baseLoadedBytes) {
    const url = `${MODEL_BASE}/${fileInfo.name}`;
    if (cache) {
      const cached = await cache.match(url);
      if (cached) {
        const buf = await cached.arrayBuffer();
        return new Uint8Array(buf);
      }
    }

    const resp = await fetch(url, { mode: 'cors' });
    if (!resp.ok) {
      throw new Error(`Tải tệp ${fileInfo.name} thất bại (HTTP ${resp.status})`);
    }

    if (!resp.body) {
      const buf = await resp.arrayBuffer();
      if (cache) {
        try {
          await cache.put(url, new Response(buf));
        } catch (_) {}
      }
      return new Uint8Array(buf);
    }

    const reader = resp.body.getReader();
    const chunks = [];
    let received = 0;
    while (true) {
      const { done, value } = await reader.read();
      if (done) break;
      chunks.push(value);
      received += value.byteLength;
      const pct = (baseLoadedBytes + received) / TOTAL_BYTES;
      const mbDone = ((baseLoadedBytes + received) / (1024 * 1024)).toFixed(1);
      const mbTotal = (TOTAL_BYTES / (1024 * 1024)).toFixed(0);
      emitProgress(
        'downloading',
        pct * 0.85,
        `Đang tải VieNeu ONNX: ${mbDone} / ${mbTotal} MB (${Math.round(pct * 100)}%)`
      );
    }

    const out = new Uint8Array(received);
    let offset = 0;
    for (const c of chunks) {
      out.set(c, offset);
      offset += c.byteLength;
    }
    if (cache) {
      try {
        await cache.put(
          url,
          new Response(out, {
            headers: { 'Content-Type': 'application/octet-stream' },
          })
        );
      } catch (_) {}
    }
    return out;
  }

  async function gunzipBytes(gzBytes) {
    if (typeof DecompressionStream === 'undefined') {
      throw new Error('Trình duyệt chưa hỗ trợ DecompressionStream gzip.');
    }
    const ds = new DecompressionStream('gzip');
    const stream = new Blob([gzBytes]).stream().pipeThrough(ds);
    const ab = await new Response(stream).arrayBuffer();
    return new Uint8Array(ab);
  }

  // --- Exact SEAP v1/v2 Binary Dictionary Reader (matches sea-g2p/src/core/dict.rs) ---
  class SeapDict {
    constructor(bytes) {
      this.bytes = bytes;
      this.view = new DataView(bytes.buffer, bytes.byteOffset, bytes.byteLength);
      if (
        bytes.length < 32 ||
        bytes[0] !== 0x53 || // S
        bytes[1] !== 0x45 || // E
        bytes[2] !== 0x41 || // A
        bytes[3] !== 0x50    // P
      ) {
        throw new Error('Định dạng từ điển sea_g2p.bin không hợp lệ.');
      }
      this.version = this.view.getUint32(4, true);
      this.stringCount = this.view.getUint32(8, true);
      this.mergedCount = this.view.getUint32(12, true);
      this.commonCount = this.view.getUint32(16, true);
      this.stringOffsetsPos = this.view.getUint32(20, true);
      this.mergedPos = this.view.getUint32(24, true);
      this.commonPos = this.view.getUint32(28, true);
      this.stringBase = this.version >= 2 ? 48 : 32;
    }

    getStringBounds(id) {
      if (id >= this.stringCount) return [0, 0];
      const offset = this.view.getUint32(this.stringOffsetsPos + id * 4, true);
      const start = this.stringBase + offset;
      let end = start;
      while (end < this.bytes.length && this.bytes[end] !== 0) end++;
      return [start, end];
    }

    getString(id) {
      const [s, e] = this.getStringBounds(id);
      if (e <= s) return '';
      return textDecoder.decode(this.bytes.subarray(s, e));
    }

    compareKey(id, targetUtf8) {
      const [s, e] = this.getStringBounds(id);
      const lenA = e - s;
      const lenB = targetUtf8.length;
      const minLen = lenA < lenB ? lenA : lenB;
      for (let i = 0; i < minLen; i++) {
        const diff = this.bytes[s + i] - targetUtf8[i];
        if (diff !== 0) return diff;
      }
      return lenA - lenB;
    }

    lookupMerged(wordUtf8) {
      let lo = 0;
      let hi = this.mergedCount - 1;
      while (lo <= hi) {
        const mid = (lo + hi) >> 1;
        const ptr = this.mergedPos + mid * 8;
        const wId = this.view.getUint32(ptr, true);
        const cmp = this.compareKey(wId, wordUtf8);
        if (cmp === 0) {
          return this.getString(this.view.getUint32(ptr + 4, true));
        } else if (cmp < 0) {
          lo = mid + 1;
        } else {
          hi = mid - 1;
        }
      }
      return null;
    }

    lookupCommonVi(wordUtf8) {
      let lo = 0;
      let hi = this.commonCount - 1;
      while (lo <= hi) {
        const mid = (lo + hi) >> 1;
        const ptr = this.commonPos + mid * 12;
        const wId = this.view.getUint32(ptr, true);
        const cmp = this.compareKey(wId, wordUtf8);
        if (cmp === 0) {
          return this.getString(this.view.getUint32(ptr + 4, true)); // vi_id
        } else if (cmp < 0) {
          lo = mid + 1;
        } else {
          hi = mid - 1;
        }
      }
      return null;
    }

    phonemizeVietnamese(text) {
      const cleaned = text
        .replace(/[“”"«»()\[\]{}]/g, ' ')
        .replace(/[—–]/g, ', ')
        .replace(/[:;]/g, ', ')
        .replace(/…/g, '.')
        .replace(/\s+/g, ' ')
        .trim();

      const tokens = cleaned.match(/[\p{L}\p{N}]+|[.,!?]/gu) || [];
      const out = [];
      for (const tok of tokens) {
        if (/^[.,!?]$/.test(tok)) {
          if (out.length > 0) {
            out[out.length - 1] = out[out.length - 1] + tok;
          }
          continue;
        }
        const lower = tok.toLowerCase();
        if (lower === 'christ' || lower === 'krist') {
          // Đọc 1 âm tiết chuẩn tiếng Anh giữ nguyên âm "i" (/kɹˈiːst/, như "priest" đổi p -> k)
          out.push('kɹˈiːst');
          continue;
        }
        const utf8 = textEncoder.encode(lower);
        let phone = this.lookupCommonVi(utf8);
        if (!phone) {
          phone = this.lookupMerged(utf8);
          if (phone && phone.startsWith('<en>')) {
            phone = phone.replace(/<\/?en>/g, '').trim();
          }
        }
        if (phone) {
          out.push(phone);
        } else if (/^\d+$/.test(lower)) {
          // Simple Vietnamese digit fallback
          const digits = ['x o ŋ m 1', 'm o t 6', 'h aː j 1', 'ɓ aː 1', 'ɓ o n 5', 'n a m 1', 's a w 5', 'ɓ a j 4', 't aː m 5', 'c i n 5'];
          for (const ch of lower) out.push(digits[Number(ch)] || '');
        }
      }
      let joined = out.join(' ').replace(/\s+/g, ' ').trim();
      if (joined && !/[.!?]$/.test(joined)) joined += '.';
      return joined;
    }
  }

  function encodePhonemes(phonemes) {
    const ids = [1]; // <bos>
    for (const ch of phonemes) {
      const id = VOCAB[ch];
      if (id !== undefined) ids.push(id);
    }
    ids.push(2); // <eos>
    return BigInt64Array.from(ids.map((n) => BigInt(n)));
  }

  function getVoiceSlot(slotIndex) {
    const base = slotIndex * STRIDE_FLOATS;
    const spk = state.voicesFloat32.subarray(base, base + 192);
    const style = state.voicesFloat32.subarray(base + 192, base + STRIDE_FLOATS);
    return { spk, style };
  }

  function randn() {
    let u = 0, v = 0;
    while (u === 0) u = Math.random();
    while (v === 0) v = Math.random();
    return Math.sqrt(-2.0 * Math.log(u)) * Math.cos(2.0 * Math.PI * v);
  }

  function trimSilenceSamples(rawSamples) {
    if (rawSamples.length <= 1600) return rawSamples;
    const threshold = 0.0075;
    const win = 48; // 2ms window để không cắt nhầm phụ âm nhẹ
    let start = 0;
    while (start + win < rawSamples.length) {
      let peak = 0;
      for (let k = 0; k < win; k++) {
        const a = Math.abs(rawSamples[start + k]);
        if (a > peak) peak = a;
      }
      if (peak >= threshold) break;
      start += win;
    }

    let end = rawSamples.length;
    while (end - win > start) {
      let peak = 0;
      for (let k = 1; k <= win; k++) {
        const a = Math.abs(rawSamples[end - k]);
        if (a > peak) peak = a;
      }
      if (peak >= threshold) break;
      end -= win;
    }

    // Giữ lại khoảng thở ngắn tự nhiên (~22ms đầu, ~42ms cuối)
    const keepLead = 528;
    const keepTrail = 1008;
    const trimmedStart = Math.max(0, start - keepLead);
    const trimmedEnd = Math.min(rawSamples.length, end + keepTrail);
    if (trimmedEnd <= trimmedStart + 240) return rawSamples;
    return rawSamples.subarray(trimmedStart, trimmedEnd);
  }

  function encodeWav24k(rawSamples) {
    const samples = trimSilenceSamples(rawSamples);
    // Hann cosine fade-in 10ms & fade-out 14ms loại bỏ hoàn toàn tiếng tách khi nối câu
    const fadeIn = Math.min(240, Math.floor(samples.length / 4));
    for (let i = 0; i < fadeIn; i++) {
      const w = 0.5 * (1 - Math.cos((Math.PI * i) / fadeIn));
      samples[i] *= w;
    }
    const fadeOut = Math.min(336, Math.floor(samples.length / 4));
    for (let i = 0; i < fadeOut; i++) {
      const w = 0.5 * (1 - Math.cos((Math.PI * i) / fadeOut));
      samples[samples.length - 1 - i] *= w;
    }
    const dataBytes = samples.length * 2;
    const buf = new ArrayBuffer(44 + dataBytes);
    const view = new DataView(buf);
    const writeStr = (off, s) => {
      for (let i = 0; i < s.length; i++) view.setUint8(off + i, s.charCodeAt(i));
    };
    writeStr(0, 'RIFF');
    view.setUint32(4, 36 + dataBytes, true);
    writeStr(8, 'WAVE');
    writeStr(12, 'fmt ');
    view.setUint32(16, 16, true);
    view.setUint16(20, 1, true);
    view.setUint16(22, 1, true);
    view.setUint32(24, SAMPLE_RATE, true);
    view.setUint32(28, SAMPLE_RATE * 2, true);
    view.setUint16(32, 2, true);
    view.setUint16(34, 16, true);
    writeStr(36, 'data');
    view.setUint32(40, dataBytes, true);
    for (let i = 0; i < samples.length; i++) {
      const s = Math.max(-1, Math.min(1, samples[i]));
      view.setInt16(44 + i * 2, Math.round(s * 32767), true);
    }
    return new Uint8Array(buf);
  }

  async function initEngine() {
    if (state.sessionsReady) return true;
    if (state.loadingPromise) return state.loadingPromise;

    state.loadingPromise = (async () => {
      try {
        unlockAudio();
        emitProgress('downloading', 0.02, 'Đang nạp ONNX Runtime Web...');
        const ort = await ensureOrtScript();
        const cache = 'caches' in window ? await caches.open(CACHE_NAME) : null;

        const loaded = {};
        let baseBytes = 0;
        for (const f of MODEL_FILES) {
          loaded[f.name] = await fetchFileWithCache(cache, f, baseBytes);
          baseBytes += f.size;
        }

        emitProgress('loading', 0.88, 'Đang giải nén từ điển phát âm tiếng Việt...');
        const g2pRaw = await gunzipBytes(loaded['sea_g2p.bin.gz']);
        state.g2pDict = new SeapDict(g2pRaw);
        const voicesBytes = loaded['voices_v3_nano.bin'];
        state.voicesFloat32 = new Float32Array(
          voicesBytes.buffer,
          voicesBytes.byteOffset,
          voicesBytes.byteLength / 4
        );

        // Nạp giọng Thục Đoan (Nữ Miền Nam kể chuyện) đã đóng gói sẵn trong ứng dụng (51 KB)
        try {
          const tdUrl = new URL('thuc_doan_v3_nano.bin', document.baseURI).href;
          let tdBuf = null;
          if (cache) {
            const hit = await cache.match(tdUrl);
            if (hit) tdBuf = await hit.arrayBuffer();
          }
          if (!tdBuf) {
            const tdResp = await fetch(tdUrl);
            if (tdResp.ok) {
              tdBuf = await tdResp.arrayBuffer();
              if (cache) {
                try {
                  await cache.put(tdUrl, new Response(tdBuf.slice(0)));
                } catch (_) {}
              }
            }
          }
          if (tdBuf && tdBuf.byteLength === STRIDE_FLOATS * 4) {
            state.thucDoanFloat32 = new Float32Array(tdBuf);
          }
        } catch (_) {}

        emitProgress('loading', 0.92, 'Đang nạp 4 mô hình .onnx VieNeu-TTS...');
        const opts = { executionProviders: ['wasm'] };
        state.sText = await ort.InferenceSession.create(
          loaded['text_encoder.onnx'],
          opts
        );
        state.sDur = await ort.InferenceSession.create(
          loaded['duration_predictor.onnx'],
          opts
        );
        state.sVe = await ort.InferenceSession.create(
          loaded['vector_estimator.onnx'],
          {
            executionProviders: ['wasm'],
            externalData: [
              { path: 'vector_estimator.data0', data: loaded['vector_estimator.data0'] },
              { path: 'vector_estimator.data1', data: loaded['vector_estimator.data1'] },
            ],
          }
        );
        state.sDec = await ort.InferenceSession.create(
          loaded['codec_decoder.onnx'],
          {
            executionProviders: ['wasm'],
            externalData: [
              { path: 'codec_decoder.data0', data: loaded['codec_decoder.data0'] },
              { path: 'codec_decoder.data1', data: loaded['codec_decoder.data1'] },
            ],
          }
        );

        // Precompute unconditional CFG text context once
        const { style: nullStyle } = getVoiceSlot(VOICE_SLOTS.null_cfg);
        const nullIds = new ort.Tensor('int64', BigInt64Array.from([1n, 2n]), [1, 2]);
        const nullStyleTensor = new ort.Tensor('float32', nullStyle, [1, 50, 256]);
        const nullOut = await state.sText.run({ ids: nullIds, style: nullStyleTensor });
        state.nullCtx = nullOut[state.sText.outputNames[0]];
        state.nullMask = new ort.Tensor('bool', new Uint8Array([1, 1]), [1, 2]);

        state.sessionsReady = true;
        emitProgress(
          'ready',
          1.0,
          'Giọng Thục Đoan VieNeu-TTS ONNX (.onnx) đã sẵn sàng 100% trên thiết bị!'
        );
        return true;
      } catch (err) {
        const msg = err && err.message ? err.message : String(err);
        emitProgress('error', 0, `Lỗi nạp VieNeu ONNX: ${msg}`);
        state.loadingPromise = null;
        return false;
      }
    })();

    return state.loadingPromise;
  }

  async function synthesizeBase64Wav(text, voiceKey, speed) {
    const ok = await initEngine();
    if (!ok) return '';

    const ort = window.ort;
    let spk, style;
    if (voiceKey === 'thuc_doan' && state.thucDoanFloat32) {
      spk = state.thucDoanFloat32.subarray(0, 192);
      style = state.thucDoanFloat32.subarray(192, STRIDE_FLOATS);
    } else {
      const slot = VOICE_SLOTS[voiceKey] !== undefined ? VOICE_SLOTS[voiceKey] : VOICE_SLOTS.ai_han;
      const v = getVoiceSlot(slot);
      spk = v.spk;
      style = v.style;
    }
    const { spk: nullSpk, style: nullStyle } = getVoiceSlot(VOICE_SLOTS.null_cfg);

    const phonemes = state.g2pDict.phonemizeVietnamese(text);
    if (!phonemes) return '';

    const idsArr = encodePhonemes(phonemes);
    const L = idsArr.length;
    const idsTensor = new ort.Tensor('int64', idsArr, [1, L]);
    const maskBytes = new Uint8Array(L);
    maskBytes.fill(1);
    const maskTensor = new ort.Tensor('bool', maskBytes, [1, L]);
    const spkTensor = new ort.Tensor('float32', spk, [1, 192]);
    const styleTensor = new ort.Tensor('float32', style, [1, 50, 256]);
    const nullSpkTensor = new ort.Tensor('float32', nullSpk, [1, 192]);
    const nullStyleTensor = new ort.Tensor('float32', nullStyle, [1, 50, 256]);

    // 1. Text Encoder
    const textOut = await state.sText.run({ ids: idsTensor, style: styleTensor });
    const ctxTensor = textOut[state.sText.outputNames[0]];

    // 2. Duration Predictor
    const durOut = await state.sDur.run({
      ctx: ctxTensor,
      ctx_mask: maskTensor,
      spk: spkTensor,
    });
    const logS = durOut[state.sDur.outputNames[0]].data[0];
    const safeSpeed = Math.max(0.5, Math.min(2.0, Number(speed) || 1.0));
    const secs = Math.min(Math.exp(logS) / safeSpeed, 15.0);
    const T = Math.max(2, Math.round(secs * FLOW_FPS));

    // 3. Flow-Matching Vector Estimator (8 Euler steps with sway=-1, cfg=3.0 -> fast & natural on iPad/Android)
    const xLen = 144 * T;
    const xData = new Float32Array(xLen);
    for (let i = 0; i < xLen; i++) xData[i] = randn();

    const steps = 8;
    const sway = -1.0;
    const cfg = 3.0;
    const tg = new Float64Array(steps + 1);
    for (let i = 0; i <= steps; i++) {
      const u = i / steps;
      tg[i] = u + sway * (Math.cos((Math.PI / 2) * u) - 1 + u);
    }

    for (let i = 0; i < steps; i++) {
      const xTensor = new ort.Tensor('float32', xData, [1, 144, T]);
      const tTensor = new ort.Tensor('float32', new Float32Array([tg[i]]), [1]);

      const vCondOut = await state.sVe.run({
        x: xTensor,
        t: tTensor,
        ctx: ctxTensor,
        ctx_mask: maskTensor,
        spk: spkTensor,
        style: styleTensor,
      });
      const vCond = vCondOut[state.sVe.outputNames[0]].data;

      const vUncondOut = await state.sVe.run({
        x: xTensor,
        t: tTensor,
        ctx: state.nullCtx,
        ctx_mask: state.nullMask,
        spk: nullSpkTensor,
        style: nullStyleTensor,
      });
      const vUncond = vUncondOut[state.sVe.outputNames[0]].data;

      const dt = tg[i + 1] - tg[i];
      for (let j = 0; j < xLen; j++) {
        const v = vUncond[j] + cfg * (vCond[j] - vUncond[j]);
        xData[j] += dt * v;
      }
      // Nhường event loop nhẹ giữa từng bước để trang sách/highlight luôn mượt khi tổng hợp trước ở nền
      await new Promise((r) => setTimeout(r, 0));
    }

    // 4. Codec Decoder -> 24 kHz waveform
    const xFinal = new ort.Tensor('float32', xData, [1, 144, T]);
    const decOut = await state.sDec.run({ x: xFinal });
    const wavFloat = new Float32Array(decOut[state.sDec.outputNames[0]].data);
    const wavBytes = encodeWav24k(wavFloat);

    // Encode to base64 cleanly without stack overflow
    let bin = '';
    const chunk = 0x8000;
    for (let i = 0; i < wavBytes.length; i += chunk) {
      bin += String.fromCharCode.apply(null, wavBytes.subarray(i, i + chunk));
    }
    return btoa(bin);
  }

  // Double-buffered HTML5 <audio> pool -> nạp trước câu kế tiếp vào thẻ dự bị để nối câu/đoạn 0ms trễ!
  let audioPool = [null, null];
  let activePoolIdx = 0;
  let poolBlobUrls = [null, null];
  let preloadedSlot = null; // { idx, key, blobUrl }
  let currentPlayResolver = null;

  function ensureAudioPool() {
    for (let i = 0; i < 2; i++) {
      if (!audioPool[i]) {
        const el = document.createElement('audio');
        el.setAttribute('playsinline', '');
        el.setAttribute('webkit-playsinline', '');
        el.preload = 'auto';
        el.style.display = 'none';
        document.body.appendChild(el);
        audioPool[i] = el;
      }
    }
    return audioPool;
  }

  function wavFingerprint(base64Wav) {
    const len = base64Wav.length;
    if (len <= 64) return `${len}:${base64Wav}`;
    return `${len}:${base64Wav.slice(0, 32)}:${base64Wav.slice(len - 32)}`;
  }

  function base64ToBytes(base64Wav) {
    const bin = atob(base64Wav);
    const bytes = new Uint8Array(bin.length);
    for (let i = 0; i < bin.length; i++) bytes[i] = bin.charCodeAt(i);
    return bytes;
  }

  // Silent 50ms WAV to unlock persistent HTML5 <audio> during first user gesture on iPad/iOS Safari
  const SILENT_WAV_DATA_URI =
    'data:audio/wav;base64,UklGRigAAABXQVZFZm10IBIAAAABAAEARKwAAIhYAQACABAAAABkYXRhAgAAAAEA';

  function unlockHtmlAudio() {
    try {
      const pool = ensureAudioPool();
      for (const el of pool) {
        if (!el.src || el.paused) {
          el.src = SILENT_WAV_DATA_URI;
          const p = el.play();
          if (p && p.catch) p.catch(() => {});
        }
      }
    } catch (_) {}
  }

  function dispatchMediaAction(action) {
    if (typeof window.__vieNeuOnMediaAction === 'function') {
      try {
        window.__vieNeuOnMediaAction(action);
      } catch (_) {}
    }
  }

  function setupMediaSessionHandlers() {
    if (!('mediaSession' in navigator)) return;
    const bind = (name, fn) => {
      try {
        navigator.mediaSession.setActionHandler(name, fn);
      } catch (_) {}
    };
    bind('play', () => dispatchMediaAction('play'));
    bind('pause', () => dispatchMediaAction('pause'));
    bind('previoustrack', () => dispatchMediaAction('previous'));
    bind('nexttrack', () => dispatchMediaAction('next'));
    bind('seekbackward', () => dispatchMediaAction('previous'));
    bind('seekforward', () => dispatchMediaAction('next'));
    bind('stop', () => dispatchMediaAction('stop'));
  }

  function updateMediaSession(jsonStr) {
    if (!('mediaSession' in navigator)) return;
    try {
      if (!jsonStr) {
        navigator.mediaSession.metadata = null;
        navigator.mediaSession.playbackState = 'none';
        return;
      }
      const meta = JSON.parse(jsonStr);
      const artworkUrl = new URL(
        meta.artworkPath || 'icons/Icon-512.png',
        document.baseURI
      ).href;
      const artworkType =
        artworkUrl.endsWith('.jpg') || artworkUrl.endsWith('.jpeg')
          ? 'image/jpeg'
          : 'image/png';
      if (typeof MediaMetadata !== 'undefined') {
        navigator.mediaSession.metadata = new MediaMetadata({
          title: meta.bookTitle || 'Thiên Thư',
          artist: `${meta.chapterTitle || ''} • ${meta.voiceName || 'VieNeu ONNX'}`,
          album: 'Thiên Thư',
          artwork: [
            { src: artworkUrl, sizes: '512x512', type: artworkType },
            {
              src: new URL('icons/Icon-192.png', document.baseURI).href,
              sizes: '192x192',
              type: 'image/png',
            },
          ],
        });
      }
      navigator.mediaSession.playbackState = meta.isPlaying ? 'playing' : 'paused';
      setupMediaSessionHandlers();
      if (
        typeof navigator.mediaSession.setPositionState === 'function' &&
        meta.totalSentences > 0
      ) {
        const dur = Math.max(1, meta.totalSentences * 6);
        const pos = Math.min(dur, Math.max(0, (meta.sentenceIndex || 0) * 6));
        navigator.mediaSession.setPositionState({
          duration: dur,
          playbackRate: meta.speed || 1.0,
          position: pos,
        });
      }
    } catch (_) {}
  }

  function revokeSlotUrl(idx) {
    if (poolBlobUrls[idx]) {
      try {
        URL.revokeObjectURL(poolBlobUrls[idx]);
      } catch (_) {}
      poolBlobUrls[idx] = null;
    }
  }

  function preloadBase64Wav(base64Wav) {
    if (!base64Wav) return;
    try {
      const key = wavFingerprint(base64Wav);
      if (preloadedSlot && preloadedSlot.key === key) return;
      const pool = ensureAudioPool();
      const standbyIdx = 1 - activePoolIdx;
      const el = pool[standbyIdx];
      el.onended = null;
      el.onerror = null;
      try {
        el.pause();
      } catch (_) {}
      revokeSlotUrl(standbyIdx);
      const bytes = base64ToBytes(base64Wav);
      const blobUrl = URL.createObjectURL(new Blob([bytes], { type: 'audio/wav' }));
      poolBlobUrls[standbyIdx] = blobUrl;
      el.src = blobUrl;
      el.currentTime = 0;
      el.load();
      preloadedSlot = { idx: standbyIdx, key, blobUrl };
    } catch (_) {
      preloadedSlot = null;
    }
  }

  function stopPlayback() {
    if (state.activeSource) {
      try {
        state.activeSource.stop();
      } catch (_) {}
      state.activeSource = null;
    }
    for (let i = 0; i < 2; i++) {
      const el = audioPool[i];
      if (el) {
        try {
          el.onended = null;
          el.onerror = null;
          el.pause();
        } catch (_) {}
      }
      revokeSlotUrl(i);
    }
    preloadedSlot = null;
    if (currentPlayResolver) {
      const r = currentPlayResolver;
      currentPlayResolver = null;
      r(false);
    }
  }

  // Persistent double-buffered HTML5 <audio> playback -> supports iOS Lock Screen, Dynamic Island & gapless sentence handoff!
  async function playBase64Wav(base64Wav) {
    if (!base64Wav) return false;
    unlockAudio();

    if (currentPlayResolver) {
      const r = currentPlayResolver;
      currentPlayResolver = null;
      r(false);
    }

    const key = wavFingerprint(base64Wav);
    const pool = ensureAudioPool();
    const usePreloaded = preloadedSlot && preloadedSlot.key === key;
    const prevIdx = activePoolIdx;
    const nextIdx = usePreloaded ? preloadedSlot.idx : 1 - activePoolIdx;
    const el = pool[nextIdx];
    let blobUrl;

    try {
      if (usePreloaded) {
        blobUrl = preloadedSlot.blobUrl;
        preloadedSlot = null;
        el.currentTime = 0;
      } else {
        const bytes = base64ToBytes(base64Wav);
        revokeSlotUrl(nextIdx);
        blobUrl = URL.createObjectURL(new Blob([bytes], { type: 'audio/wav' }));
        poolBlobUrls[nextIdx] = blobUrl;
        el.src = blobUrl;
        el.currentTime = 0;
      }

      activePoolIdx = nextIdx;
      // Dừng nhẹ thẻ cũ nếu khác thẻ đang phát
      if (prevIdx !== nextIdx && pool[prevIdx]) {
        try {
          pool[prevIdx].onended = null;
          pool[prevIdx].onerror = null;
          pool[prevIdx].pause();
        } catch (_) {}
      }

      return await new Promise((resolve) => {
        currentPlayResolver = resolve;
        el.onended = () => {
          if (currentPlayResolver === resolve) {
            currentPlayResolver = null;
          }
          if (poolBlobUrls[nextIdx] === blobUrl) {
            revokeSlotUrl(nextIdx);
          }
          resolve(true);
        };
        el.onerror = () => {
          if (currentPlayResolver === resolve) {
            currentPlayResolver = null;
          }
          resolve(false);
        };
        const playPromise = el.play();
        if (playPromise && playPromise.catch) {
          playPromise.catch(() => {
            if (currentPlayResolver === resolve) {
              currentPlayResolver = null;
            }
            resolve(false);
          });
        }
      });
    } catch (_) {
      // Fallback to Web Audio API if HTMLAudioElement is unavailable
      const bytes = base64ToBytes(base64Wav);
      const AC = window.AudioContext || window.webkitAudioContext;
      if (!state.audioCtx) state.audioCtx = new AC();
      if (state.audioCtx.state === 'suspended') {
        await state.audioCtx.resume();
      }
      const audioBuffer = await state.audioCtx.decodeAudioData(bytes.buffer.slice(0));
      return new Promise((resolve) => {
        const src = state.audioCtx.createBufferSource();
        src.buffer = audioBuffer;
        src.connect(state.audioCtx.destination);
        state.activeSource = src;
        src.onended = () => {
          if (state.activeSource === src) state.activeSource = null;
          resolve(true);
        };
        src.start(0);
      });
    }
  }

  // Reliable iPad Safari / Android Chrome HTML5 file picker (never grays out .epub!)
  function pickBookFileWeb() {
    return new Promise((resolve) => {
      const input = document.createElement('input');
      input.type = 'file';
      input.accept = '*/*';
      input.style.position = 'fixed';
      input.style.top = '-1000px';
      input.style.opacity = '0';
      document.body.appendChild(input);

      let settled = false;
      const finish = (val) => {
        if (settled) return;
        settled = true;
        if (input.parentNode) input.parentNode.removeChild(input);
        resolve(val);
      };

      input.addEventListener('change', async () => {
        const file = input.files && input.files[0];
        if (!file) {
          finish('');
          return;
        }
        try {
          const ab = await file.arrayBuffer();
          const u8 = new Uint8Array(ab);
          let bin = '';
          const chunk = 0x8000;
          for (let i = 0; i < u8.length; i += chunk) {
            bin += String.fromCharCode.apply(null, u8.subarray(i, i + chunk));
          }
          finish(JSON.stringify({ name: file.name, base64: btoa(bin) }));
        } catch (e) {
          finish(JSON.stringify({ error: String(e) }));
        }
      });

      input.addEventListener('cancel', () => finish(''));
      input.click();
    });
  }

  // IndexedDB storage for user-imported books on Web (bypasses 5MB localStorage limit!)
  const IDB_NAME = 'SachHoiThanhBooksDB';
  const IDB_STORE = 'kv';

  function openIdb() {
    return new Promise((resolve, reject) => {
      const req = indexedDB.open(IDB_NAME, 1);
      req.onupgradeneeded = () => {
        if (!req.result.objectStoreNames.contains(IDB_STORE)) {
          req.result.createObjectStore(IDB_STORE);
        }
      };
      req.onsuccess = () => resolve(req.result);
      req.onerror = () => reject(req.error);
    });
  }

  async function idbGet(key) {
    try {
      const db = await openIdb();
      return await new Promise((resolve) => {
        const tx = db.transaction(IDB_STORE, 'readonly');
        const req = tx.objectStore(IDB_STORE).get(key);
        req.onsuccess = () => resolve(req.result || '');
        req.onerror = () => resolve('');
      });
    } catch (_) {
      return '';
    }
  }

  async function idbSet(key, val) {
    try {
      const db = await openIdb();
      return await new Promise((resolve) => {
        const tx = db.transaction(IDB_STORE, 'readwrite');
        tx.objectStore(IDB_STORE).put(val, key);
        tx.oncomplete = () => resolve(true);
        tx.onerror = () => resolve(false);
      });
    } catch (_) {
      return false;
    }
  }

  async function idbDelete(key) {
    try {
      const db = await openIdb();
      return await new Promise((resolve) => {
        const tx = db.transaction(IDB_STORE, 'readwrite');
        tx.objectStore(IDB_STORE).delete(key);
        tx.oncomplete = () => resolve(true);
        tx.onerror = () => resolve(false);
      });
    } catch (_) {
      return false;
    }
  }

  function downloadTextFileWeb(fileName, content) {
    try {
      const blob = new Blob([content], { type: 'application/json;charset=utf-8' });
      const url = URL.createObjectURL(blob);
      const a = document.createElement('a');
      a.href = url;
      a.download = fileName || 'thien_thu_backup.json';
      a.style.display = 'none';
      document.body.appendChild(a);
      a.click();
      setTimeout(() => {
        if (a.parentNode) a.parentNode.removeChild(a);
        try {
          URL.revokeObjectURL(url);
        } catch (_) {}
      }, 1200);
      return true;
    } catch (_) {
      return false;
    }
  }

  function pickTextFileWeb() {
    return new Promise((resolve) => {
      const input = document.createElement('input');
      input.type = 'file';
      input.accept = '.json,application/json,text/plain';
      input.style.position = 'fixed';
      input.style.top = '-1000px';
      input.style.opacity = '0';
      document.body.appendChild(input);

      let settled = false;
      const finish = (val) => {
        if (settled) return;
        settled = true;
        if (input.parentNode) input.parentNode.removeChild(input);
        resolve(val);
      };

      input.addEventListener('change', async () => {
        const file = input.files && input.files[0];
        if (!file) {
          finish('');
          return;
        }
        try {
          const text = await file.text();
          finish(text || '');
        } catch (_) {
          finish('');
        }
      });

      input.addEventListener('cancel', () => finish(''));
      input.click();
    });
  }

  // Initialize cached status silently on startup
  isCached().then((cached) => {
    if (cached) {
      emitProgress(
        'not_installed',
        1.0,
        'Đã lưu sẵn VieNeu ONNX trên máy (bấm nghe để nạp tức thì)'
      );
    }
  });

  window.VieNeuOnnx = {
    getStatus: () =>
      JSON.stringify({
        status: state.status,
        progress: state.progress,
        message: state.message,
        ready: state.sessionsReady,
      }),
    isCached,
    unlockAudio: () => {
      unlockAudio();
      unlockHtmlAudio();
    },
    initEngine,
    synthesizeBase64Wav,
    playBase64Wav,
    preloadBase64Wav,
    stopPlayback,
    updateMediaSession,
    pickBookFileWeb,
    idbGet,
    idbSet,
    idbDelete,
    downloadTextFileWeb,
    pickTextFileWeb,
  };
})();
