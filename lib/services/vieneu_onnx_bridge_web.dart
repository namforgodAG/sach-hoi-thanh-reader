import 'dart:convert';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:church_reading_app/services/vieneu_onnx_bridge.dart';

@JS('VieNeuOnnx')
external _JsVieNeuOnnx? get _jsBridge;

@JS('__vieNeuOnProgress')
external set _jsProgressCallback(JSFunction? fn);

@JS('__vieNeuOnMediaAction')
external set _jsMediaActionCallback(JSFunction? fn);

extension type _JsVieNeuOnnx._(JSObject _) implements JSObject {
  external String getStatus();
  external void unlockAudio();
  external JSPromise<JSBoolean> initEngine();
  external JSPromise<JSString> synthesizeBase64Wav(
    String text,
    String voiceKey,
    double speed,
  );
  external JSPromise<JSBoolean> playBase64Wav(String base64Wav);
  external void preloadBase64Wav(String base64Wav);
  external void stopPlayback();
  external void updateMediaSession(String jsonStr);
  external JSPromise<JSString> pickBookFileWeb();
  external JSPromise<JSString> idbGet(String key);
  external JSPromise<JSBoolean> idbSet(String key, String val);
  external JSPromise<JSBoolean> idbDelete(String key);
  external JSBoolean downloadTextFileWeb(String fileName, String content);
  external JSPromise<JSString> pickTextFileWeb();
}

VieNeuOnnxProgress _parseStatus(String raw) {
  try {
    final map = jsonDecode(raw) as Map<String, dynamic>;
    return VieNeuOnnxProgress(
      status: map['status'] as String? ?? 'not_installed',
      progress: (map['progress'] as num?)?.toDouble() ?? 0.0,
      message: map['message'] as String? ?? '',
      isReady: map['ready'] as bool? ?? (map['status'] == 'ready'),
    );
  } catch (_) {
    return const VieNeuOnnxProgress(
      status: 'not_installed',
      progress: 0,
      message: 'Sẵn sàng tải gói VieNeu ONNX (157 MB)',
    );
  }
}

void setProgressListener(void Function(VieNeuOnnxProgress) onProgress) {
  _jsProgressCallback = ((JSString raw) {
    onProgress(_parseStatus(raw.toDart));
  }).toJS;
}

VieNeuOnnxProgress getStatus() {
  final bridge = _jsBridge;
  if (bridge == null) {
    return const VieNeuOnnxProgress(
      status: 'error',
      progress: 0,
      message: 'Chưa nạp được bộ máy VieNeu ONNX Web.',
    );
  }
  return _parseStatus(bridge.getStatus());
}

void unlockAudio() {
  _jsBridge?.unlockAudio();
}

Future<bool> installAndLoadOnnx() async {
  final bridge = _jsBridge;
  if (bridge == null) return false;
  final result = await bridge.initEngine().toDart;
  return result.toDart;
}

Future<String> synthesizeBase64Wav({
  required String text,
  required String voiceKey,
  required double speed,
}) async {
  final bridge = _jsBridge;
  if (bridge == null) return '';
  final res = await bridge.synthesizeBase64Wav(text, voiceKey, speed).toDart;
  return res.toDart;
}

Future<bool> playBase64Wav(String base64Wav) async {
  final bridge = _jsBridge;
  if (bridge == null || base64Wav.isEmpty) return false;
  final res = await bridge.playBase64Wav(base64Wav).toDart;
  return res.toDart;
}

Future<void> preloadBase64Wav(String base64Wav) async {
  final bridge = _jsBridge;
  if (bridge == null || base64Wav.isEmpty) return;
  bridge.preloadBase64Wav(base64Wav);
}

void stopPlayback() {
  _jsBridge?.stopPlayback();
}

void setMediaActionListener(void Function(String action) onAction) {
  _jsMediaActionCallback = ((JSString action) {
    onAction(action.toDart);
  }).toJS;
}

void updateMediaSession(String jsonMetadata) {
  _jsBridge?.updateMediaSession(jsonMetadata);
}

Future<PickedBookFile?> pickBookFile() async {
  final bridge = _jsBridge;
  if (bridge == null) return null;
  final raw = (await bridge.pickBookFileWeb().toDart).toDart;
  if (raw.isEmpty) return null;
  final data = jsonDecode(raw) as Map<String, dynamic>;
  if (data['error'] != null) {
    throw Exception(data['error']);
  }
  final name = data['name'] as String? ?? 'book.txt';
  final b64 = data['base64'] as String? ?? '';
  if (b64.isEmpty) return null;
  return PickedBookFile(name: name, bytes: base64Decode(b64));
}

Future<String> readLargeString(String key) async {
  final bridge = _jsBridge;
  if (bridge == null) return '';
  return (await bridge.idbGet(key).toDart).toDart;
}

Future<bool> writeLargeString(String key, String value) async {
  final bridge = _jsBridge;
  if (bridge == null) return false;
  return (await bridge.idbSet(key, value).toDart).toDart;
}

Future<bool> deleteLargeString(String key) async {
  final bridge = _jsBridge;
  if (bridge == null) return false;
  return (await bridge.idbDelete(key).toDart).toDart;
}

Future<String?> saveOfflineBookFile({
  required String bookId,
  required String fileName,
  required Uint8List bytes,
}) async {
  // Trên trình duyệt Web, sách đã được lưu tách từng cuốn trong IndexedDB
  return null;
}

Future<void> deleteOfflineBookFile(String? localPath) async {}

Future<String?> exportTextFile({
  required String fileName,
  required String content,
}) async {
  final bridge = _jsBridge;
  if (bridge == null) return null;
  final ok = bridge.downloadTextFileWeb(fileName, content).toDart;
  return ok ? fileName : null;
}

Future<String?> pickJsonBackupFile() async {
  final bridge = _jsBridge;
  if (bridge == null) return null;
  final text = (await bridge.pickTextFileWeb().toDart).toDart;
  return text.isEmpty ? null : text;
}
