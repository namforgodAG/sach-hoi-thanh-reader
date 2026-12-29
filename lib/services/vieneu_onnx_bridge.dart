import 'dart:typed_data';

import 'vieneu_onnx_bridge_io.dart'
    if (dart.library.js_interop) 'vieneu_onnx_bridge_web.dart' as impl;

class VieNeuOnnxProgress {
  const VieNeuOnnxProgress({
    required this.status,
    required this.progress,
    required this.message,
    this.isReady = false,
  });

  final String status; // not_installed | downloading | loading | ready | error
  final double progress;
  final String message;
  final bool isReady;
}

class PickedBookFile {
  const PickedBookFile({
    required this.name,
    required this.bytes,
    this.path,
  });

  final String name;
  final Uint8List bytes;
  final String? path;
}

/// Cầu nối đa nền tảng cho:
/// 1) Mô hình VieNeu-TTS v3 Nano `.onnx` chạy 100% trên thiết bị (ONNX Runtime Web trên trình duyệt iPad/Android & tải cục bộ trên Android/iOS)
/// 2) Chọn tệp sách ổn định trên iPad Safari / Android Chrome / iOS / Android
/// 3) Lưu trữ dung lượng lớn cho sách đã nhập (IndexedDB trên Web, tránh giới hạn 5 MB của localStorage)
class VieNeuOnnxBridge {
  VieNeuOnnxBridge._();

  static void setProgressListener(void Function(VieNeuOnnxProgress) onProgress) =>
      impl.setProgressListener(onProgress);

  static VieNeuOnnxProgress getStatus() => impl.getStatus();

  static void unlockAudio() => impl.unlockAudio();

  static Future<bool> installAndLoadOnnx() => impl.installAndLoadOnnx();

  static Future<String> synthesizeBase64Wav({
    required String text,
    required String voiceKey,
    required double speed,
  }) =>
      impl.synthesizeBase64Wav(text: text, voiceKey: voiceKey, speed: speed);

  static Future<bool> playBase64Wav(String base64Wav) =>
      impl.playBase64Wav(base64Wav);

  static Future<void> preloadBase64Wav(String base64Wav) =>
      impl.preloadBase64Wav(base64Wav);

  static void stopPlayback() => impl.stopPlayback();

  static void setMediaActionListener(void Function(String action) onAction) =>
      impl.setMediaActionListener(onAction);

  static void updateMediaSession(String jsonMetadata) =>
      impl.updateMediaSession(jsonMetadata);

  static Future<PickedBookFile?> pickBookFile() => impl.pickBookFile();

  static Future<String> readLargeString(String key) =>
      impl.readLargeString(key);

  static Future<bool> writeLargeString(String key, String value) =>
      impl.writeLargeString(key, value);

  static Future<bool> deleteLargeString(String key) =>
      impl.deleteLargeString(key);

  static Future<String?> saveOfflineBookFile({
    required String bookId,
    required String fileName,
    required Uint8List bytes,
  }) =>
      impl.saveOfflineBookFile(
        bookId: bookId,
        fileName: fileName,
        bytes: bytes,
      );

  static Future<void> deleteOfflineBookFile(String? localPath) =>
      impl.deleteOfflineBookFile(localPath);

  static Future<String?> exportTextFile({
    required String fileName,
    required String content,
  }) =>
      impl.exportTextFile(fileName: fileName, content: content);

  static Future<String?> pickJsonBackupFile() => impl.pickJsonBackupFile();
}
