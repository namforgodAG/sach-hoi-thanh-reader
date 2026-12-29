/// Giao diện mở rộng cho gói giọng ONNX Nam/Nữ miền Nam ngoại tuyến
/// (tuân thủ AGENTS.md — đã dọn sạch các file .onnx cũ, ưu tiên VieNeu-TTS và giọng thiết bị).
class OnnxVoicePackStatus {
  const OnnxVoicePackStatus({
    required this.isInstalled,
    required this.summary,
  });

  final bool isInstalled;
  final String summary;
}

class OnnxVoicePackProvider {
  const OnnxVoicePackProvider();

  OnnxVoicePackStatus getStatus() {
    return const OnnxVoicePackStatus(
      isInstalled: false,
      summary:
          'Đang dùng chế độ tinh gọn (không nhúng file .onnx nặng): ưu tiên VieNeu-TTS miền Nam và giọng đọc ngoại tuyến trên máy.',
    );
  }
}
