import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

class VieNeuHealthResult {
  const VieNeuHealthResult({
    required this.isOnline,
    required this.message,
    this.availableVoices = const [],
  });

  final bool isOnline;
  final String message;
  final List<String> availableVoices;
}

/// Máy khách kết nối server cục bộ VieNeu-TTS (`vieneu_tts_server/`) qua FastAPI
/// cho 4 giọng miền Nam (Sài Gòn): Minh Triết, Thái Sơn, Mỹ Duyên, Thục Đoan.
class VieNeuTtsClient {
  VieNeuTtsClient({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  Future<VieNeuHealthResult> checkHealth(String baseUrl) async {
    final normalized = _normalizeUrl(baseUrl);
    try {
      final uri = Uri.parse('$normalized/health');
      final response =
          await _client.get(uri).timeout(const Duration(seconds: 3));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final voices = (data['voices'] as List<dynamic>?)
                ?.map((e) => e.toString())
                .toList() ??
            const ['minh_triet', 'thai_son', 'my_duyen', 'thuc_doan'];
        return VieNeuHealthResult(
          isOnline: true,
          message: 'Đã kết nối VieNeu-TTS (${voices.length} giọng miền Nam sẵn sàng)',
          availableVoices: voices,
        );
      }
      return VieNeuHealthResult(
        isOnline: false,
        message: 'Server trả về mã lỗi ${response.statusCode}.',
      );
    } catch (_) {
      return const VieNeuHealthResult(
        isOnline: false,
        message:
            'Chưa kết nối được server VieNeu-TTS. Ứng dụng sẽ tự động đọc bằng giọng trên thiết bị.',
      );
    }
  }

  Future<Uint8List?> synthesize({
    required String baseUrl,
    required String text,
    required String voiceKey,
    required double speed,
  }) async {
    final normalized = _normalizeUrl(baseUrl);
    try {
      final uri = Uri.parse('$normalized/synthesize');
      final response = await _client
          .post(
            uri,
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode({
              'text': text,
              'voice': voiceKey,
              'speed': speed,
            }),
          )
          .timeout(const Duration(seconds: 10));
      if (response.statusCode == 200 && response.bodyBytes.isNotEmpty) {
        return response.bodyBytes;
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  String _normalizeUrl(String raw) {
    final trimmed = raw.trim();
    if (trimmed.endsWith('/')) {
      return trimmed.substring(0, trimmed.length - 1);
    }
    return trimmed;
  }
}
