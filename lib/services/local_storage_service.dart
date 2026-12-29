import 'dart:convert';

import 'package:church_reading_app/models/annotation.dart';
import 'package:church_reading_app/models/audio_models.dart';
import 'package:church_reading_app/models/book.dart';
import 'package:church_reading_app/models/community_models.dart';
import 'package:church_reading_app/models/reader_settings.dart';
import 'package:church_reading_app/models/resource_models.dart';
import 'package:church_reading_app/services/vieneu_onnx_bridge.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Lưu trữ ngoại tuyến hoàn toàn trên thiết bị (SharedPreferences + IndexedDB/File cho sách dung lượng lớn).
class LocalStorageService {
  static const _kUserBooks = 'v1_user_books';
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

  Future<List<Book>> loadUserBooks() async {
    try {
      final largeRaw = await VieNeuOnnxBridge.readLargeString(_kUserBooks);
      if (largeRaw.isNotEmpty) {
        final decoded = jsonDecode(largeRaw) as List<dynamic>;
        return decoded
            .map((e) => Book.fromJson(e as Map<String, dynamic>))
            .toList();
      }
    } catch (_) {}

    final prefs = await _ensurePrefs();
    final raw = prefs.getString(_kUserBooks);
    if (raw == null || raw.isEmpty) return [];
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded.map((e) => Book.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<void> saveUserBooks(List<Book> books) async {
    final encoded = jsonEncode(books.map((e) => e.toJson()).toList());
    final savedLarge =
        await VieNeuOnnxBridge.writeLargeString(_kUserBooks, encoded);
    if (!savedLarge) {
      try {
        final prefs = await _ensurePrefs();
        await prefs.setString(_kUserBooks, encoded);
      } catch (_) {
        // Bỏ qua lỗi vượt hạn mức localStorage — sách vẫn hiển thị ngay trong phiên hiện tại
      }
    }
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

  /// Xuất toàn bộ dữ liệu cá nhân (tiến độ, tô sáng, bookmark, cầu thay, cài đặt) thành chuỗi JSON.
  Future<String> exportPersonalBackupJson() async {
    final payload = {
      'exportedAt': DateTime.now().toIso8601String(),
      'readerSettings': (await loadReaderSettings()).toJson(),
      'audioSettings': (await loadAudioSettings()).toJson(),
      'progress': (await loadProgressMap()).map((k, v) => MapEntry(k, v.toJson())),
      'highlights': (await loadHighlights()).map((e) => e.toJson()).toList(),
      'bookmarks': (await loadBookmarks()).map((e) => e.toJson()).toList(),
      'prayers': (await loadPrayers() ?? []).map((e) => e.toJson()).toList(),
      'profile': (await loadProfile()).toJson(),
    };
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  /// Khôi phục dữ liệu cá nhân từ chuỗi JSON sao lưu.
  Future<void> importPersonalBackupJson(String rawJson) async {
    final data = jsonDecode(rawJson) as Map<String, dynamic>;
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
    if (data['profile'] is Map<String, dynamic>) {
      await saveProfile(
        UserProfile.fromJson(data['profile'] as Map<String, dynamic>),
      );
    }
  }
}
