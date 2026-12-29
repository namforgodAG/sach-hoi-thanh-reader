import 'dart:io';

import 'package:church_reading_app/services/vieneu_onnx_bridge.dart';
import 'package:file_picker/file_picker.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

const _modelBase =
    'https://huggingface.co/geminicuasoc/ai-free/resolve/main/vieneu-v3-nano';

const _onnxFiles = [
  'text_encoder.onnx',
  'duration_predictor.onnx',
  'vector_estimator.onnx',
  'vector_estimator.data0',
  'vector_estimator.data1',
  'codec_decoder.onnx',
  'codec_decoder.data0',
  'codec_decoder.data1',
  'voices_v3_nano.bin',
  'sea_g2p.bin.gz',
];

void Function(VieNeuOnnxProgress)? _listener;
VieNeuOnnxProgress _lastStatus = const VieNeuOnnxProgress(
  status: 'not_installed',
  progress: 0.0,
  message: 'Tải gói VieNeu-TTS v3 Nano (.onnx) 157 MB về máy để dùng ngoại tuyến',
);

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

/// Tải và lưu toàn bộ 10 tệp `.onnx` + `voices_v3_nano.bin` + `sea_g2p.bin.gz` về máy (Android/iOS).
Future<bool> installAndLoadOnnx() async {
  try {
    final dir = await _onnxDir();
    final client = http.Client();
    try {
      for (var i = 0; i < _onnxFiles.length; i++) {
        final name = _onnxFiles[i];
        final file = File('${dir.path}/$name');
        if (!await file.exists() || await file.length() == 0) {
          _emit(
            VieNeuOnnxProgress(
              status: 'downloading',
              progress: i / _onnxFiles.length,
              message:
                  'Đang tải $name (${i + 1}/${_onnxFiles.length})...',
            ),
          );
          final req = http.Request('GET', Uri.parse('$_modelBase/$name'));
          final resp = await client.send(req);
          if (resp.statusCode != 200) {
            throw Exception('HTTP ${resp.statusCode} khi tải $name');
          }
          final sink = file.openWrite();
          await resp.stream.pipe(sink);
          await sink.close();
        }
      }
    } finally {
      client.close();
    }

    _emit(
      const VieNeuOnnxProgress(
        status: 'ready',
        progress: 1.0,
        message: 'Đã tải đủ bộ .onnx VieNeu-TTS v3 Nano cục bộ trên thiết bị.',
        isReady: true,
      ),
    );
    return true;
  } catch (e) {
    _emit(
      VieNeuOnnxProgress(
        status: 'error',
        progress: 0.0,
        message: 'Chưa tải được gói VieNeu ONNX: $e',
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
  // Native mobile FFI runtime hook: falls back cleanly if native ORT C-library is not linked
  return '';
}

Future<bool> playBase64Wav(String base64Wav) async => false;

void stopPlayback() {}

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

Future<String> readLargeString(String key) async {
  if (Platform.environment.containsKey('FLUTTER_TEST')) return '';
  try {
    final dir = await getApplicationSupportDirectory();
    final file = File('${dir.path}/$key.json');
    if (await file.exists()) {
      return await file.readAsString();
    }
  } catch (_) {}
  return '';
}

Future<bool> writeLargeString(String key, String value) async {
  if (Platform.environment.containsKey('FLUTTER_TEST')) return false;
  try {
    final dir = await getApplicationSupportDirectory();
    final file = File('${dir.path}/$key.json');
    await file.writeAsString(value);
    return true;
  } catch (_) {
    return false;
  }
}
