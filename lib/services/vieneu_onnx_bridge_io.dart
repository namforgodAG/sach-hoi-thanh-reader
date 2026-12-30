import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:church_reading_app/services/vieneu_onnx_bridge.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

const _modelBase =
    'https://huggingface.co/geminicuasoc/ai-free/resolve/main/vieneu-v3-nano';

const _onnxFiles = [
  ('text_encoder.onnx', 13340087),
  ('duration_predictor.onnx', 367551),
  ('vector_estimator.onnx', 282270),
  ('vector_estimator.data0', 39878656),
  ('vector_estimator.data1', 37748736),
  ('codec_decoder.onnx', 74657),
  ('codec_decoder.data0', 39198720),
  ('codec_decoder.data1', 10485760),
  ('voices_v3_nano.bin', 623616),
  ('sea_g2p.bin.gz', 15133303),
];

const _onnxChannel = MethodChannel('com.hoithanh.church_reading_app/vieneu_onnx');

void Function(VieNeuOnnxProgress)? _listener;
VieNeuOnnxProgress _lastStatus = const VieNeuOnnxProgress(
  status: 'not_installed',
  progress: 0.0,
  message: 'Sẵn sàng cài đặt giọng Thục Đoan VieNeu-TTS (.onnx) 100% trực tiếp vào máy',
);

bool _nativeEngineLoaded = false;
Future<bool>? _installFuture;

void _emit(VieNeuOnnxProgress p) {
  _lastStatus = p;
  _listener?.call(p);
}

void setProgressListener(void Function(VieNeuOnnxProgress) onProgress) {
  _listener = onProgress;
}

VieNeuOnnxProgress getStatus() => _lastStatus;

void unlockAudio() {}

Future<Directory> _onnxDir() async {
  final dir = await getApplicationSupportDirectory();
  final sub = Directory('${dir.path}/vieneu_v3_nano_onnx');
  if (!await sub.exists()) {
    await sub.create(recursive: true);
  }
  return sub;
}

/// Giải nén tệp nhúng giọng Thục Đoan (`assets/voices/thuc_doan_v3_nano.bin`, 51 KB) vào thư mục mô hình trên máy.
Future<void> _ensureThucDoanAsset(Directory dir) async {
  final dst = File('${dir.path}/thuc_doan_v3_nano.bin');
  if (await dst.exists() && await dst.length() == 51968) return;
  try {
    final bd = await rootBundle.load('assets/voices/thuc_doan_v3_nano.bin');
    await dst.writeAsBytes(
      bd.buffer.asUint8List(bd.offsetInBytes, bd.lengthInBytes),
      flush: true,
    );
  } catch (_) {}
}

/// Tải 1 lần toàn bộ 10 tệp `.onnx` + `voices_v3_nano.bin` + `sea_g2p.bin.gz` về bộ nhớ máy
/// và nạp trực tiếp vào ONNX Runtime Android (chạy 100% ngoại tuyến không lệ thuộc thiết bị).
Future<bool> installAndLoadOnnx() {
  if (_nativeEngineLoaded) return Future.value(true);
  _installFuture ??= _runInstallAndLoadOnnx().whenComplete(() {
    _installFuture = null;
  });
  return _installFuture!;
}

Future<bool> _isValidLocalModelFile(File file, String name, int expectedSize) async {
  if (!await file.exists()) return false;
  final len = await file.length();
  // Cho phép sai số tối đa 1% phòng trường hợp tệp trên server cập nhật nhẹ, nhưng chặn 100% tệp tải dở
  final minAcceptable = (expectedSize * 0.99).round();
  if (len < minAcceptable) return false;
  if (name.endsWith('.gz')) {
    try {
      final raf = await file.open();
      final header = await raf.read(2);
      await raf.close();
      if (header.length < 2 || header[0] != 0x1F || header[1] != 0x8B) {
        return false;
      }
    } catch (_) {
      return false;
    }
  }
  return true;
}

Future<bool> _runInstallAndLoadOnnx() async {
  try {
    final dir = await _onnxDir();
    await _ensureThucDoanAsset(dir);

    final totalBytes = _onnxFiles.fold<int>(0, (s, f) => s + f.$2);
    var downloadedBytes = 0;

    // Đếm trước dung lượng các tệp đã tải đủ & toàn vẹn trên máy (xóa bỏ tệp lỗi/dở dang nếu có)
    for (final (name, expectedSize) in _onnxFiles) {
      final f = File('${dir.path}/$name');
      if (await _isValidLocalModelFile(f, name, expectedSize)) {
        downloadedBytes += expectedSize;
      } else if (await f.exists()) {
        try {
          await f.delete();
        } catch (_) {}
        if (name == 'sea_g2p.bin.gz') {
          final uncompressed = File('${dir.path}/sea_g2p.bin');
          if (await uncompressed.exists()) {
            try {
              await uncompressed.delete();
            } catch (_) {}
          }
        }
      }
    }

    final client = http.Client();
    try {
      for (var i = 0; i < _onnxFiles.length; i++) {
        final (name, expectedSize) = _onnxFiles[i];
        final file = File('${dir.path}/$name');
        if (await _isValidLocalModelFile(file, name, expectedSize)) {
          continue;
        }
        final tmpFile = File('${dir.path}/$name.part');
        if (await tmpFile.exists()) {
          try {
            await tmpFile.delete();
          } catch (_) {}
        }
        final req = http.Request('GET', Uri.parse('$_modelBase/$name'));
        final resp = await client.send(req);
        if (resp.statusCode != 200) {
          throw Exception('HTTP ${resp.statusCode} khi tải $name');
        }
        final expectedHttpLen = resp.contentLength;
        final sink = tmpFile.openWrite();
        var fileGot = 0;
        var lastReportMs = 0;
        try {
          await for (final chunk in resp.stream) {
            sink.add(chunk);
            fileGot += chunk.length;
            final nowMs = DateTime.now().millisecondsSinceEpoch;
            if (nowMs - lastReportMs > 180) {
              lastReportMs = nowMs;
              final totalGot = downloadedBytes + fileGot;
              final pct = (totalGot / totalBytes).clamp(0.0, 1.0);
              final mbDone = (totalGot / (1024 * 1024)).toStringAsFixed(1);
              final mbAll = (totalBytes / (1024 * 1024)).toStringAsFixed(0);
              _emit(
                VieNeuOnnxProgress(
                  status: 'downloading',
                  progress: pct * 0.88,
                  message:
                      'Đang cài giọng Thục Đoan VieNeu ONNX: $mbDone / $mbAll MB (${(pct * 100).round()}%)',
                ),
              );
            }
          }
          await sink.flush();
        } finally {
          await sink.close();
        }

        if (expectedHttpLen != null &&
            expectedHttpLen > 0 &&
            fileGot != expectedHttpLen) {
          try {
            await tmpFile.delete();
          } catch (_) {}
          throw Exception(
            'Tệp $name tải chưa đủ dung lượng ($fileGot/$expectedHttpLen bytes). Vui lòng thử lại khi mạng ổn định.',
          );
        }
        if (await file.exists()) {
          await file.delete();
        }
        await tmpFile.rename(file.path);
        downloadedBytes += expectedSize;
      }
    } finally {
      client.close();
    }

    _emit(
      const VieNeuOnnxProgress(
        status: 'loading',
        progress: 0.94,
        message: 'Đang nạp mô hình VieNeu-TTS (.onnx) trực tiếp trên máy...',
      ),
    );

    if (Platform.isAndroid) {
      final ok = await _onnxChannel.invokeMethod<bool>('initEngine', {
        'modelDir': dir.path,
      });
      if (ok == true) {
        _nativeEngineLoaded = true;
        _emit(
          const VieNeuOnnxProgress(
            status: 'ready',
            progress: 1.0,
            message: 'Giọng Thục Đoan VieNeu ONNX đã cài trực tiếp trên máy 100%!',
            isReady: true,
          ),
        );
        return true;
      }
      throw Exception('Không khởi tạo được ONNX Runtime trên thiết bị.');
    }

    _emit(
      const VieNeuOnnxProgress(
        status: 'ready',
        progress: 1.0,
        message: 'Đã lưu trọn bộ .onnx VieNeu-TTS v3 Nano cục bộ trên thiết bị.',
        isReady: true,
      ),
    );
    return true;
  } on PlatformException catch (e) {
    _emit(
      VieNeuOnnxProgress(
        status: 'error',
        progress: 0.0,
        message: 'Lỗi nạp mô hình giọng trên máy: ${e.message ?? e.code}',
      ),
    );
    return false;
  } catch (e) {
    _emit(
      VieNeuOnnxProgress(
        status: 'error',
        progress: 0.0,
        message: 'Chưa tải được gói VieNeu ONNX (cần mạng lần đầu): $e',
      ),
    );
    return false;
  }
}

Future<String> synthesizeBase64Wav({
  required String text,
  required String voiceKey,
  required double speed,
}) async {
  if (Platform.environment.containsKey('FLUTTER_TEST')) return '';
  if (!Platform.isAndroid) return '';

  final ready = await installAndLoadOnnx();
  if (!ready) return '';

  try {
    final dir = await _onnxDir();
    final tmpDir = await getTemporaryDirectory();
    final outFile = File(
      '${tmpDir.path}/vieneu_tts_${DateTime.now().microsecondsSinceEpoch}.wav',
    );
    final ok = await _onnxChannel.invokeMethod<bool>('synthesizeToFile', {
      'modelDir': dir.path,
      'text': text,
      'voiceKey': voiceKey,
      'speed': speed,
      'outputPath': outFile.path,
    });
    if (ok == true && await outFile.exists() && await outFile.length() > 44) {
      final bytes = await outFile.readAsBytes();
      try {
        await outFile.delete();
      } catch (_) {}
      return base64Encode(bytes);
    }
  } catch (_) {}
  return '';
}

AudioPlayer? _playerA;
AudioPlayer? _playerB;
AudioPlayer? _activePlayer;
AudioPlayer? _preloadedPlayer;
String? _preloadedKey;
Completer<bool>? _playCompleter;

AudioPlayer _getPlayerA() => _playerA ??= AudioPlayer(playerId: 'vieneu_onnx_a');
AudioPlayer _getPlayerB() => _playerB ??= AudioPlayer(playerId: 'vieneu_onnx_b');

AudioPlayer _pickStandbyPlayer() {
  final a = _getPlayerA();
  final b = _getPlayerB();
  return identical(_activePlayer, a) ? b : a;
}

String _wavFingerprint(String base64Wav) {
  final len = base64Wav.length;
  if (len <= 64) return '$len:$base64Wav';
  return '$len:${base64Wav.substring(0, 32)}:${base64Wav.substring(len - 32)}';
}

Future<void> preloadBase64Wav(String base64Wav) async {
  if (base64Wav.isEmpty || Platform.environment.containsKey('FLUTTER_TEST')) {
    return;
  }
  final key = _wavFingerprint(base64Wav);
  if (_preloadedKey == key && _preloadedPlayer != null) return;
  try {
    final standby = _pickStandbyPlayer();
    final bytes = base64Decode(base64Wav);
    await standby.setReleaseMode(ReleaseMode.stop);
    await standby.setSource(BytesSource(bytes, mimeType: 'audio/wav'));
    _preloadedPlayer = standby;
    _preloadedKey = key;
  } catch (_) {
    _preloadedPlayer = null;
    _preloadedKey = null;
  }
}

Future<bool> playBase64Wav(String base64Wav) async {
  if (base64Wav.isEmpty) return false;

  // Hoàn tất completer cũ nếu đang còn treo nhưng không hủy buffer đã preload sẵn
  if (_playCompleter != null && !_playCompleter!.isCompleted) {
    _playCompleter!.complete(false);
  }
  _playCompleter = null;

  final key = _wavFingerprint(base64Wav);
  final usePreloaded = _preloadedPlayer != null && _preloadedKey == key;

  try {
    final AudioPlayer player;
    if (usePreloaded) {
      player = _preloadedPlayer!;
      _preloadedPlayer = null;
      _preloadedKey = null;
    } else {
      player = _pickStandbyPlayer();
      await player.setReleaseMode(ReleaseMode.stop);
    }

    // Dừng nhẹ player cũ nếu khác player sắp phát
    final prev = _activePlayer;
    _activePlayer = player;
    if (prev != null && !identical(prev, player)) {
      try {
        await prev.stop();
      } catch (_) {}
    }

    final completer = Completer<bool>();
    _playCompleter = completer;

    late StreamSubscription<void> sub;
    sub = player.onPlayerComplete.listen((_) {
      sub.cancel();
      if (!completer.isCompleted) {
        completer.complete(true);
      }
    });

    if (usePreloaded) {
      await player.resume();
    } else {
      final bytes = base64Decode(base64Wav);
      await player.play(BytesSource(bytes, mimeType: 'audio/wav'));
    }

    final result = await completer.future;
    await sub.cancel();
    return result;
  } catch (_) {
    return false;
  }
}

void stopPlayback() {
  if (_playCompleter != null && !_playCompleter!.isCompleted) {
    _playCompleter!.complete(false);
  }
  _playCompleter = null;
  _preloadedPlayer = null;
  _preloadedKey = null;
  try {
    _playerA?.stop();
  } catch (_) {}
  try {
    _playerB?.stop();
  } catch (_) {}
}

void setMediaActionListener(void Function(String action) onAction) {}

void updateMediaSession(String jsonMetadata) {}

Future<PickedBookFile?> pickBookFile() async {
  // Dùng FileType.any để iOS Files / Android không làm mờ tệp .epub
  final files = await FilePicker.pickFiles(type: FileType.any);
  if (files.isEmpty) return null;
  final f = files.first;
  final bytes = await f.readAsBytes();
  if (bytes.isEmpty) return null;
  return PickedBookFile(name: f.name, bytes: bytes, path: f.path);
}

Future<Directory> _offlineStoreDir() async {
  final dir = await getApplicationSupportDirectory();
  final sub = Directory('${dir.path}/offline_store');
  if (!await sub.exists()) {
    await sub.create(recursive: true);
  }
  return sub;
}

Future<Directory> _offlineBookFilesDir() async {
  final dir = await getApplicationSupportDirectory();
  final sub = Directory('${dir.path}/offline_book_files');
  if (!await sub.exists()) {
    await sub.create(recursive: true);
  }
  return sub;
}

String _sanitizeKey(String key) =>
    key.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');

Future<String> readLargeString(String key) async {
  if (Platform.environment.containsKey('FLUTTER_TEST')) return '';
  try {
    final safe = _sanitizeKey(key);
    final store = await _offlineStoreDir();
    final file = File('${store.path}/$safe.json');
    if (await file.exists()) {
      return await file.readAsString();
    }
    // Tương thích ngược với file lưu ở thư mục gốc phiên bản cũ
    final rootDir = await getApplicationSupportDirectory();
    final legacy = File('${rootDir.path}/$key.json');
    if (await legacy.exists()) {
      return await legacy.readAsString();
    }
  } catch (_) {}
  return '';
}

Future<bool> writeLargeString(String key, String value) async {
  if (Platform.environment.containsKey('FLUTTER_TEST')) return false;
  try {
    final safe = _sanitizeKey(key);
    final store = await _offlineStoreDir();
    final target = File('${store.path}/$safe.json');
    final tmp = File('${store.path}/$safe.json.tmp');
    await tmp.writeAsString(value, flush: true);
    if (await target.exists()) {
      await target.delete();
    }
    await tmp.rename(target.path);
    return true;
  } catch (_) {
    return false;
  }
}

Future<bool> deleteLargeString(String key) async {
  if (Platform.environment.containsKey('FLUTTER_TEST')) return false;
  try {
    final safe = _sanitizeKey(key);
    final store = await _offlineStoreDir();
    final file = File('${store.path}/$safe.json');
    if (await file.exists()) {
      await file.delete();
    }
    return true;
  } catch (_) {
    return false;
  }
}

Future<String?> saveOfflineBookFile({
  required String bookId,
  required String fileName,
  required Uint8List bytes,
}) async {
  if (Platform.environment.containsKey('FLUTTER_TEST') || bytes.isEmpty) {
    return null;
  }
  try {
    final dir = await _offlineBookFilesDir();
    final safeName = _sanitizeKey(fileName);
    final target = File('${dir.path}/${_sanitizeKey(bookId)}_$safeName');
    final tmp = File('${target.path}.tmp');
    await tmp.writeAsBytes(bytes, flush: true);
    if (await target.exists()) {
      await target.delete();
    }
    await tmp.rename(target.path);
    return target.path;
  } catch (_) {
    return null;
  }
}

Future<void> deleteOfflineBookFile(String? localPath) async {
  if (localPath == null ||
      localPath.isEmpty ||
      Platform.environment.containsKey('FLUTTER_TEST')) {
    return;
  }
  try {
    final dir = await _offlineBookFilesDir();
    final file = File(localPath);
    // Chỉ xóa an toàn tệp nằm trong thư mục offline riêng của ứng dụng
    if (file.path.startsWith(dir.path) && await file.exists()) {
      await file.delete();
    }
  } catch (_) {}
}

Future<String?> exportTextFile({
  required String fileName,
  required String content,
}) async {
  if (Platform.environment.containsKey('FLUTTER_TEST')) return null;
  try {
    Directory baseDir;
    try {
      baseDir = await getApplicationDocumentsDirectory();
    } catch (_) {
      baseDir = await getApplicationSupportDirectory();
    }
    final backupDir = Directory('${baseDir.path}/ThienThu_Backups');
    if (!await backupDir.exists()) {
      await backupDir.create(recursive: true);
    }
    final safeName = _sanitizeKey(fileName);
    final target = File('${backupDir.path}/$safeName');
    final tmp = File('${target.path}.tmp');
    await tmp.writeAsString(content, flush: true);
    if (await target.exists()) {
      await target.delete();
    }
    await tmp.rename(target.path);
    return target.path;
  } catch (_) {
    return null;
  }
}

Future<String?> pickJsonBackupFile() async {
  if (Platform.environment.containsKey('FLUTTER_TEST')) return null;
  final files = await FilePicker.pickFiles(type: FileType.any);
  if (files.isEmpty) return null;
  final bytes = await files.first.readAsBytes();
  if (bytes.isEmpty) return null;
  return utf8.decode(bytes, allowMalformed: true);
}
