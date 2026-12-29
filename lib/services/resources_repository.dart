import 'dart:convert';

import 'package:church_reading_app/models/resource_models.dart';
import 'package:church_reading_app/services/local_storage_service.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

abstract class ResourcesRepository extends ChangeNotifier {
  List<VideoResource> get videos;
  Future<void> init();
  Future<void> addVideo(VideoResource video);
  Future<void> removeVideo(String id);
  Future<String?> fetchWikipediaSummary(String topic);
}

class OfflineResourcesRepository extends ResourcesRepository {
  OfflineResourcesRepository({
    required LocalStorageService storage,
    this.onDataChanged,
  }) : _storage = storage;

  final LocalStorageService _storage;
  final VoidCallback? onDataChanged;

  List<VideoResource> _videos = [];

  @override
  List<VideoResource> get videos => List.unmodifiable(_videos);

  @override
  Future<void> init() async {
    _videos = await _storage.loadVideos() ??
        const [
          VideoResource(
            id: 'vid_1',
            title: 'Bình An Trong Sự Tĩnh Lặng — Suy ngẫm Thi-thiên 46',
            speaker: 'Mục sư Nguyễn Minh Khải',
            url: 'https://www.youtube.com/watch?v=dQw4w9WgXcQ',
            durationLabel: '32:15',
            category: 'Bài giảng Chủ Nhật',
            notes: 'Gợi ý nghe kết hợp khi đọc Chương 1 sách Ân Điển Trong Tĩnh Lặng.',
          ),
          VideoResource(
            id: 'vid_2',
            title: 'Phương Pháp Học Kinh Thánh Quy Nạp Cho Nhóm Nhỏ',
            speaker: 'Ban Nghiên Cứu Kinh Thánh',
            url: 'https://www.youtube.com/watch?v=aqz-KE-bpKQ',
            durationLabel: '24:40',
            category: 'Học Kinh Thánh',
            notes: 'Ba bước Quan sát – Giải nghĩa – Áp dụng kèm ví dụ thực tế.',
          ),
          VideoResource(
            id: 'vid_3',
            title: 'Thờ Phượng Tĩnh Nguyện Buổi Sáng (Acoustic)',
            speaker: 'Ban Thờ Phượng Lời Sống',
            url: 'https://www.youtube.com/watch?v=jfKfPfyJRdk',
            durationLabel: '45:00',
            category: 'Thờ phượng',
            notes: 'Nhạc nhẹ phù hợp cho giờ đọc sách và cầu nguyện cá nhân.',
          ),
        ];
    notifyListeners();
  }

  @override
  Future<void> addVideo(VideoResource video) async {
    _videos.insert(0, video);
    await _storage.saveVideos(_videos);
    onDataChanged?.call();
    notifyListeners();
  }

  @override
  Future<void> removeVideo(String id) async {
    _videos.removeWhere((v) => v.id == id);
    await _storage.saveVideos(_videos);
    onDataChanged?.call();
    notifyListeners();
  }

  @override
  Future<String?> fetchWikipediaSummary(String topic) async {
    final cleaned = topic.trim();
    if (cleaned.isEmpty) return null;
    try {
      final encoded = Uri.encodeComponent(cleaned.replaceAll(' ', '_'));
      final uri = Uri.parse(
        'https://vi.wikipedia.org/api/rest_v1/page/summary/$encoded',
      );
      final resp = await http.get(uri).timeout(const Duration(seconds: 5));
      if (resp.statusCode == 200) {
        final data = jsonDecode(resp.body) as Map<String, dynamic>;
        final extract = data['extract'] as String?;
        if (extract != null && extract.trim().isNotEmpty) {
          return extract.trim();
        }
      }
    } catch (_) {
      return null;
    }
    return null;
  }
}
