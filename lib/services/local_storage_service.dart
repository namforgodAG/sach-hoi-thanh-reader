import 'dart:convert';

import 'package:church_reading_app/models/annotation.dart';
import 'package:church_reading_app/models/audio_models.dart';
import 'package:church_reading_app/models/book.dart';
import 'package:church_reading_app/models/community_models.dart';
import 'package:church_reading_app/models/reader_settings.dart';
import 'package:church_reading_app/models/resource_models.dart';
import 'package:church_reading_app/services/vieneu_onnx_bridge.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Lưu trữ ngoại tuyến hoàn toàn trên thiết bị:
/// - SharedPreferences cho cài đặt, tiến độ, ghi chú, tô sáng, mục lục nhỏ
/// - Tách riêng từng cuốn sách (`v2_book_<id>`) vào File ghi nguyên tử (Android/iOS) hoặc IndexedDB (Web)
///   để mở app siêu nhẹ, nhập/xóa từng cuốn không phải ghi lại toàn bộ thư viện.
class LocalStorageService {
  static const _kUserBooks = 'v1_user_books';
  static const _kUserBooksIndexV2 = 'v2_user_books_index';
  static const _kUserBookPrefixV2 = 'v2_book_';
  static const _kProgress = 'v1_reading_progress';
  static const _kReaderSettings = 'v1_reader_settings';
  static const _kAudioSettings = 'v1_audio_settings';
  static const _kHighlights = 'v1_highlights';
  static const _kBookmarks = 'v1_bookmarks';
  static const _kStats = 'v1_reading_stats';
  static const _kGroups = 'v1_small_groups';
  static const _kPrayers = 'v1_prayer_requests';
  static const _kDiscussions = 'v1_discussions';
  static const _kVideos = 'v1_video_resources';
  static const _kProfile = 'v1_user_profile';
  static const _kLastBookId = 'v1_last_book_id';

  SharedPreferences? _prefs;

  Future<SharedPreferences> _ensurePrefs() async =>
      _prefs ??= await SharedPreferences.getInstance();

  String _bookStorageKey(String bookId) => '$_kUserBookPrefixV2$bookId';

  Future<List<String>?> _loadUserBookIdsV2() async {
    final prefs = await _ensurePrefs();
    final raw = prefs.getString(_kUserBooksIndexV2);
    if (raw == null) return null;
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list.map((e) => e.toString()).toList();
    } catch (_) {
      return null;
    }
  }

  Future<void> _saveUserBookIdsV2(List<String> ids) async {
    final prefs = await _ensurePrefs();
    await prefs.setString(_kUserBooksIndexV2, jsonEncode(ids));
  }

  Future<Book?> _readBookPayload(String key) async {
    try {
      final largeRaw = await VieNeuOnnxBridge.readLargeString(key);
      if (largeRaw.isNotEmpty) {
        return Book.fromJson(jsonDecode(largeRaw) as Map<String, dynamic>);
      }
    } catch (_) {}
    try {
      final prefs = await _ensurePrefs();
      final raw = prefs.getString(key);
      if (raw != null && raw.isNotEmpty) {
        return Book.fromJson(jsonDecode(raw) as Map<String, dynamic>);
      }
    } catch (_) {}
    return null;
  }

  Future<void> _writeBookPayload(String key, Book book) async {
    final encoded = jsonEncode(book.toJson());
    final savedLarge = await VieNeuOnnxBridge.writeLargeString(key, encoded);
    if (!savedLarge) {
      try {
        final prefs = await _ensurePrefs();
        await prefs.setString(key, encoded);
      } catch (_) {
        // Bỏ qua lỗi vượt hạn mức localStorage — sách vẫn mở đọc ngay trong phiên hiện tại
      }
    }
  }

  Future<void> _deleteBookPayload(String key) async {
    await VieNeuOnnxBridge.deleteLargeString(key);
    try {
      final prefs = await _ensurePrefs();
      await prefs.remove(key);
    } catch (_) {}
  }

  Future<List<Book>> loadUserBooks() async {
    // 1. Ưu tiên cấu trúc tách từng cuốn v2 (nhanh, nhẹ, song song)
    final v2Ids = await _loadUserBookIdsV2();
    if (v2Ids != null) {
      if (v2Ids.isEmpty) return [];
      final loaded = await Future.wait(
        v2Ids.map((id) => _readBookPayload(_bookStorageKey(id))),
      );
      return loaded.whereType<Book>().toList();
    }

    // 2. Tự động đọc và chuyển đổi (migrate) dữ liệu cũ v1 nếu thiết bị đã có sách từ trước
    List<Book> legacyBooks = [];
    try {
      final largeRaw = await VieNeuOnnxBridge.readLargeString(_kUserBooks);
      if (largeRaw.isNotEmpty) {
        final decoded = jsonDecode(largeRaw) as List<dynamic>;
        legacyBooks = decoded
            .map((e) => Book.fromJson(e as Map<String, dynamic>))
            .toList();
      }
    } catch (_) {}

    if (legacyBooks.isEmpty) {
      final prefs = await _ensurePrefs();
      final raw = prefs.getString(_kUserBooks);
      if (raw != null && raw.isNotEmpty) {
        try {
          final decoded = jsonDecode(raw) as List<dynamic>;
          legacyBooks = decoded
              .map((e) => Book.fromJson(e as Map<String, dynamic>))
              .toList();
        } catch (_) {}
      }
    }

    if (legacyBooks.isNotEmpty) {
      await saveUserBooks(legacyBooks);
      await VieNeuOnnxBridge.deleteLargeString(_kUserBooks);
      try {
        final prefs = await _ensurePrefs();
        await prefs.remove(_kUserBooks);
      } catch (_) {}
    }
    return legacyBooks;
  }

  /// Lưu 1 cuốn sách mới/cập nhật trực tiếp mà không phải mã hóa lại các cuốn khác.
  Future<void> saveSingleUserBook(Book book) async {
    final ids = List<String>.from(await _loadUserBookIdsV2() ?? const []);
    await _writeBookPayload(_bookStorageKey(book.id), book);
    if (!ids.contains(book.id)) {
      ids.add(book.id);
    }
    await _saveUserBookIdsV2(ids);
  }

  /// Xóa dữ liệu ngoại tuyến của đúng 1 cuốn sách khi người dùng gỡ bỏ.
  Future<void> deleteSingleUserBook(String bookId) async {
    final ids = List<String>.from(await _loadUserBookIdsV2() ?? const []);
    ids.remove(bookId);
    await _saveUserBookIdsV2(ids);
    await _deleteBookPayload(_bookStorageKey(bookId));
  }

  Future<void> saveUserBooks(List<Book> books) async {
    final oldIds = await _loadUserBookIdsV2() ?? const [];
    final nextIds = books.map((b) => b.id).toList();
    final nextIdSet = nextIds.toSet();

    await Future.wait([
      for (final book in books) _writeBookPayload(_bookStorageKey(book.id), book),
      for (final staleId in oldIds)
        if (!nextIdSet.contains(staleId))
          _deleteBookPayload(_bookStorageKey(staleId)),
    ]);
    await _saveUserBookIdsV2(nextIds);
  }

  Future<Map<String, ReadingProgress>> loadProgressMap() async {
    final prefs = await _ensurePrefs();
    final raw = prefs.getString(_kProgress);
    if (raw == null || raw.isEmpty) return {};
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    return decoded.map(
      (k, v) => MapEntry(k, ReadingProgress.fromJson(v as Map<String, dynamic>)),
    );
  }

  Future<void> saveProgressMap(Map<String, ReadingProgress> map) async {
    final prefs = await _ensurePrefs();
    await prefs.setString(
      _kProgress,
      jsonEncode(map.map((k, v) => MapEntry(k, v.toJson()))),
    );
  }

  Future<String?> loadLastBookId() async {
    final prefs = await _ensurePrefs();
    return prefs.getString(_kLastBookId);
  }

  Future<void> saveLastBookId(String bookId) async {
    final prefs = await _ensurePrefs();
    await prefs.setString(_kLastBookId, bookId);
  }

  Future<ReaderSettings> loadReaderSettings() async {
    final prefs = await _ensurePrefs();
    final raw = prefs.getString(_kReaderSettings);
    if (raw == null || raw.isEmpty) return const ReaderSettings();
    return ReaderSettings.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  Future<void> saveReaderSettings(ReaderSettings settings) async {
    final prefs = await _ensurePrefs();
    await prefs.setString(_kReaderSettings, jsonEncode(settings.toJson()));
  }

  Future<AudioSettings> loadAudioSettings() async {
    final prefs = await _ensurePrefs();
    final raw = prefs.getString(_kAudioSettings);
    if (raw == null || raw.isEmpty) return const AudioSettings();
    return AudioSettings.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  Future<void> saveAudioSettings(AudioSettings settings) async {
    final prefs = await _ensurePrefs();
    await prefs.setString(_kAudioSettings, jsonEncode(settings.toJson()));
  }

  Future<List<TextHighlight>> loadHighlights() async {
    final prefs = await _ensurePrefs();
    final raw = prefs.getString(_kHighlights);
    if (raw == null || raw.isEmpty) return [];
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((e) => TextHighlight.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> saveHighlights(List<TextHighlight> items) async {
    final prefs = await _ensurePrefs();
    await prefs.setString(
      _kHighlights,
      jsonEncode(items.map((e) => e.toJson()).toList()),
    );
  }

  Future<List<BookBookmark>> loadBookmarks() async {
    final prefs = await _ensurePrefs();
    final raw = prefs.getString(_kBookmarks);
    if (raw == null || raw.isEmpty) return [];
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((e) => BookBookmark.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> saveBookmarks(List<BookBookmark> items) async {
    final prefs = await _ensurePrefs();
    await prefs.setString(
      _kBookmarks,
      jsonEncode(items.map((e) => e.toJson()).toList()),
    );
  }

  Future<ReadingStats> loadStats() async {
    final prefs = await _ensurePrefs();
    final raw = prefs.getString(_kStats);
    if (raw == null || raw.isEmpty) return const ReadingStats();
    return ReadingStats.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  Future<void> saveStats(ReadingStats stats) async {
    final prefs = await _ensurePrefs();
    await prefs.setString(_kStats, jsonEncode(stats.toJson()));
  }

  Future<List<SmallGroup>?> loadGroups() async {
    final prefs = await _ensurePrefs();
    final raw = prefs.getString(_kGroups);
    if (raw == null || raw.isEmpty) return null;
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((e) => SmallGroup.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> saveGroups(List<SmallGroup> groups) async {
    final prefs = await _ensurePrefs();
    await prefs.setString(
      _kGroups,
      jsonEncode(groups.map((e) => e.toJson()).toList()),
    );
  }

  Future<List<PrayerRequest>?> loadPrayers() async {
    final prefs = await _ensurePrefs();
    final raw = prefs.getString(_kPrayers);
    if (raw == null || raw.isEmpty) return null;
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((e) => PrayerRequest.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> savePrayers(List<PrayerRequest> prayers) async {
    final prefs = await _ensurePrefs();
    await prefs.setString(
      _kPrayers,
      jsonEncode(prayers.map((e) => e.toJson()).toList()),
    );
  }

  Future<List<DiscussionPost>?> loadDiscussions() async {
    final prefs = await _ensurePrefs();
    final raw = prefs.getString(_kDiscussions);
    if (raw == null || raw.isEmpty) return null;
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((e) => DiscussionPost.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> saveDiscussions(List<DiscussionPost> items) async {
    final prefs = await _ensurePrefs();
    await prefs.setString(
      _kDiscussions,
      jsonEncode(items.map((e) => e.toJson()).toList()),
    );
  }

  Future<List<VideoResource>?> loadVideos() async {
    final prefs = await _ensurePrefs();
    final raw = prefs.getString(_kVideos);
    if (raw == null || raw.isEmpty) return null;
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((e) => VideoResource.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> saveVideos(List<VideoResource> items) async {
    final prefs = await _ensurePrefs();
    await prefs.setString(
      _kVideos,
      jsonEncode(items.map((e) => e.toJson()).toList()),
    );
  }

  Future<UserProfile> loadProfile() async {
    final prefs = await _ensurePrefs();
    final raw = prefs.getString(_kProfile);
    if (raw == null || raw.isEmpty) return const UserProfile();
    return UserProfile.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  Future<void> saveProfile(UserProfile profile) async {
    final prefs = await _ensurePrefs();
    await prefs.setString(_kProfile, jsonEncode(profile.toJson()));
  }

  /// Xuất toàn bộ dữ liệu cá nhân (tiến độ, tô sáng, ghi chú, dấu trang, cầu thay, nhóm nhỏ, thảo luận, cài đặt) thành 1 tệp JSON hoàn chỉnh.
  Future<String> exportPersonalBackupJson() async {
    final payload = {
      'backupVersion': 2,
      'appName': 'Thiên Thư',
      'exportedAt': DateTime.now().toIso8601String(),
      'lastBookId': await loadLastBookId(),
      'readerSettings': (await loadReaderSettings()).toJson(),
      'audioSettings': (await loadAudioSettings()).toJson(),
      'stats': (await loadStats()).toJson(),
      'progress': (await loadProgressMap()).map((k, v) => MapEntry(k, v.toJson())),
      'highlights': (await loadHighlights()).map((e) => e.toJson()).toList(),
      'bookmarks': (await loadBookmarks()).map((e) => e.toJson()).toList(),
      'prayers': (await loadPrayers() ?? []).map((e) => e.toJson()).toList(),
      'groups': (await loadGroups() ?? []).map((e) => e.toJson()).toList(),
      'discussions':
          (await loadDiscussions() ?? []).map((e) => e.toJson()).toList(),
      'videos': (await loadVideos() ?? []).map((e) => e.toJson()).toList(),
      'profile': (await loadProfile()).toJson(),
    };
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  /// Khôi phục trọn vẹn dữ liệu cá nhân từ chuỗi JSON sao lưu.
  Future<void> importPersonalBackupJson(String rawJson) async {
    final decoded = jsonDecode(rawJson);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Định dạng tệp sao lưu không hợp lệ.');
    }
    final data = decoded;
    if (data['lastBookId'] is String && (data['lastBookId'] as String).isNotEmpty) {
      await saveLastBookId(data['lastBookId'] as String);
    }
    if (data['readerSettings'] is Map<String, dynamic>) {
      await saveReaderSettings(
        ReaderSettings.fromJson(data['readerSettings'] as Map<String, dynamic>),
      );
    }
    if (data['audioSettings'] is Map<String, dynamic>) {
      await saveAudioSettings(
        AudioSettings.fromJson(data['audioSettings'] as Map<String, dynamic>),
      );
    }
    if (data['stats'] is Map<String, dynamic>) {
      await saveStats(
        ReadingStats.fromJson(data['stats'] as Map<String, dynamic>),
      );
    }
    if (data['progress'] is Map<String, dynamic>) {
      final rawProgress = data['progress'] as Map<String, dynamic>;
      final restored = <String, ReadingProgress>{};
      for (final entry in rawProgress.entries) {
        if (entry.value is Map<String, dynamic>) {
          restored[entry.key] = ReadingProgress.fromJson(
            entry.value as Map<String, dynamic>,
          );
        }
      }
      await saveProgressMap(restored);
    }
    if (data['highlights'] is List<dynamic>) {
      await saveHighlights(
        (data['highlights'] as List<dynamic>)
            .map((e) => TextHighlight.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
    }
    if (data['bookmarks'] is List<dynamic>) {
      await saveBookmarks(
        (data['bookmarks'] as List<dynamic>)
            .map((e) => BookBookmark.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
    }
    if (data['prayers'] is List<dynamic>) {
      final list = (data['prayers'] as List<dynamic>)
          .map((e) => PrayerRequest.fromJson(e as Map<String, dynamic>))
          .toList();
      if (list.isNotEmpty) {
        await savePrayers(list);
      }
    }
    if (data['groups'] is List<dynamic>) {
      final list = (data['groups'] as List<dynamic>)
          .map((e) => SmallGroup.fromJson(e as Map<String, dynamic>))
          .toList();
      if (list.isNotEmpty) {
        await saveGroups(list);
      }
    }
    if (data['discussions'] is List<dynamic>) {
      final list = (data['discussions'] as List<dynamic>)
          .map((e) => DiscussionPost.fromJson(e as Map<String, dynamic>))
          .toList();
      if (list.isNotEmpty) {
        await saveDiscussions(list);
      }
    }
    if (data['videos'] is List<dynamic>) {
      final list = (data['videos'] as List<dynamic>)
          .map((e) => VideoResource.fromJson(e as Map<String, dynamic>))
          .toList();
      if (list.isNotEmpty) {
        await saveVideos(list);
      }
    }
    if (data['profile'] is Map<String, dynamic>) {
      await saveProfile(
        UserProfile.fromJson(data['profile'] as Map<String, dynamic>),
      );
    }
  }
}
