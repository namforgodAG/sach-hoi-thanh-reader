import 'package:church_reading_app/models/annotation.dart';
import 'package:church_reading_app/models/audio_models.dart';
import 'package:church_reading_app/models/book.dart';
import 'package:church_reading_app/models/reader_settings.dart';
import 'package:church_reading_app/models/resource_models.dart';
import 'package:church_reading_app/services/book_parser_service.dart';
import 'package:church_reading_app/services/local_storage_service.dart';
import 'package:church_reading_app/services/sample_books_data.dart';
import 'package:flutter/foundation.dart';

/// Interface kho thư viện giúp dễ thay thế bằng Supabase / Firebase về sau.
abstract class LibraryRepository extends ChangeNotifier {
  List<Book> get books;
  Book get currentBook;
  ReaderSettings get readerSettings;
  ReadingStats get readingStats;
  Map<String, ReadingProgress> get progressMap;
  List<TextHighlight> get highlights;
  List<BookBookmark> get bookmarks;

  Future<void> init();
  void selectBook(String bookId);
  Future<Book> importBookBytes({
    required Uint8List bytes,
    required String fileName,
    String? savedLocalPath,
  });
  Future<bool> deleteUserBook(String bookId);
  Future<void> updateReaderSettings(ReaderSettings settings);
  Future<void> saveReadingProgress(ReadingProgress progress);
  Future<void> addHighlight(TextHighlight highlight);
  Future<void> updateHighlightNote(String id, String? note);
  Future<void> removeHighlight(String id);
  Future<void> toggleBookmark({
    required String bookId,
    required int chapterIndex,
    required int blockIndex,
    required String chapterTitle,
    required String excerpt,
  });
  Future<void> addReadingSeconds({int readSeconds = 0, int listenSeconds = 0});
  Future<void> updateDailyGoalMinutes(int minutes);
  List<CrossReferenceItem> searchAcrossLibrary(String query);
}

class OfflineLibraryRepository extends LibraryRepository {
  OfflineLibraryRepository({
    required LocalStorageService storage,
    BookParserService parser = const BookParserService(),
    this.onDataChanged,
  })  : _storage = storage,
        _parser = parser;

  final LocalStorageService _storage;
  final BookParserService _parser;
  final VoidCallback? onDataChanged;

  final List<Book> _books = [];
  String _currentBookId = '';
  ReaderSettings _readerSettings = const ReaderSettings();
  ReadingStats _readingStats = const ReadingStats();
  Map<String, ReadingProgress> _progressMap = {};
  List<TextHighlight> _highlights = [];
  List<BookBookmark> _bookmarks = [];

  @override
  List<Book> get books => List.unmodifiable(_books);

  @override
  Book get currentBook => _books.firstWhere(
        (b) => b.id == _currentBookId,
        orElse: () => _books.first,
      );

  @override
  ReaderSettings get readerSettings => _readerSettings;

  @override
  ReadingStats get readingStats => _readingStats;

  @override
  Map<String, ReadingProgress> get progressMap =>
      Map.unmodifiable(_progressMap);

  @override
  List<TextHighlight> get highlights => List.unmodifiable(_highlights);

  @override
  List<BookBookmark> get bookmarks => List.unmodifiable(_bookmarks);

  @override
  Future<void> init() async {
    final samples = SampleBooksData.buildSampleBooks();
    final userBooks = await _storage.loadUserBooks();
    _books
      ..clear()
      ..addAll(samples)
      ..addAll(userBooks);

    _readerSettings = await _storage.loadReaderSettings();
    _progressMap = await _storage.loadProgressMap();
    _highlights = await _storage.loadHighlights();
    _bookmarks = await _storage.loadBookmarks();
    _readingStats = await _storage.loadStats();

    final lastId = await _storage.loadLastBookId();
    _currentBookId =
        (lastId != null && _books.any((b) => b.id == lastId))
            ? lastId
            : _books.first.id;

    // Seed initial reading progress for the first sample book so "Đang đọc" feels alive
    if (!_progressMap.containsKey(samples.first.id)) {
      _progressMap[samples.first.id] = ReadingProgress(
        bookId: samples.first.id,
        chapterIndex: 0,
        blockIndex: 2,
        overallProgress: 0.18,
        updatedAtIso: DateTime.now().toIso8601String(),
      );
    }

    notifyListeners();
  }

  @override
  void selectBook(String bookId) {
    if (_books.any((b) => b.id == bookId)) {
      _currentBookId = bookId;
      _storage.saveLastBookId(bookId);
      notifyListeners();
    }
  }

  @override
  Future<Book> importBookBytes({
    required Uint8List bytes,
    required String fileName,
    String? savedLocalPath,
  }) async {
    final parsed = await _parser.parseBytes(
      bytes: bytes,
      fileName: fileName,
      savedLocalPath: savedLocalPath,
    );
    _books.add(parsed);
    await _persistUserBooks();
    _currentBookId = parsed.id;
    await _storage.saveLastBookId(parsed.id);
    onDataChanged?.call();
    notifyListeners();
    return parsed;
  }

  @override
  Future<bool> deleteUserBook(String bookId) async {
    final idx = _books.indexWhere((b) => b.id == bookId);
    if (idx < 0 || _books[idx].isSample) return false;
    _books.removeAt(idx);
    _progressMap.remove(bookId);
    _highlights.removeWhere((h) => h.bookId == bookId);
    _bookmarks.removeWhere((b) => b.bookId == bookId);
    if (_currentBookId == bookId && _books.isNotEmpty) {
      _currentBookId = _books.first.id;
    }
    await _persistUserBooks();
    await _storage.saveProgressMap(_progressMap);
    await _storage.saveHighlights(_highlights);
    await _storage.saveBookmarks(_bookmarks);
    onDataChanged?.call();
    notifyListeners();
    return true;
  }

  Future<void> _persistUserBooks() async {
    final userOnly = _books.where((b) => !b.isSample).toList();
    await _storage.saveUserBooks(userOnly);
  }

  @override
  Future<void> updateReaderSettings(ReaderSettings settings) async {
    _readerSettings = settings;
    await _storage.saveReaderSettings(settings);
    onDataChanged?.call();
    notifyListeners();
  }

  @override
  Future<void> saveReadingProgress(ReadingProgress progress) async {
    _progressMap[progress.bookId] = progress;
    await _storage.saveProgressMap(_progressMap);
    onDataChanged?.call();
    notifyListeners();
  }

  @override
  Future<void> addHighlight(TextHighlight highlight) async {
    _highlights.insert(0, highlight);
    await _storage.saveHighlights(_highlights);
    onDataChanged?.call();
    notifyListeners();
  }

  @override
  Future<void> updateHighlightNote(String id, String? note) async {
    final idx = _highlights.indexWhere((h) => h.id == id);
    if (idx < 0) return;
    _highlights[idx] = _highlights[idx].copyWith(note: note);
    await _storage.saveHighlights(_highlights);
    onDataChanged?.call();
    notifyListeners();
  }

  @override
  Future<void> removeHighlight(String id) async {
    _highlights.removeWhere((h) => h.id == id);
    await _storage.saveHighlights(_highlights);
    onDataChanged?.call();
    notifyListeners();
  }

  @override
  Future<void> toggleBookmark({
    required String bookId,
    required int chapterIndex,
    required int blockIndex,
    required String chapterTitle,
    required String excerpt,
  }) async {
    final existingIndex = _bookmarks.indexWhere(
      (b) =>
          b.bookId == bookId &&
          b.chapterIndex == chapterIndex &&
          (b.blockIndex - blockIndex).abs() <= 1,
    );
    if (existingIndex >= 0) {
      _bookmarks.removeAt(existingIndex);
    } else {
      _bookmarks.insert(
        0,
        BookBookmark(
          id: 'bm_${DateTime.now().millisecondsSinceEpoch}',
          bookId: bookId,
          chapterIndex: chapterIndex,
          blockIndex: blockIndex,
          chapterTitle: chapterTitle,
          excerpt: excerpt.length > 90 ? '${excerpt.substring(0, 90)}…' : excerpt,
          createdAtIso: DateTime.now().toIso8601String(),
        ),
      );
    }
    await _storage.saveBookmarks(_bookmarks);
    onDataChanged?.call();
    notifyListeners();
  }

  bool isBookmarked(String bookId, int chapterIndex, int blockIndex) {
    return _bookmarks.any(
      (b) =>
          b.bookId == bookId &&
          b.chapterIndex == chapterIndex &&
          (b.blockIndex - blockIndex).abs() <= 1,
    );
  }

  @override
  Future<void> addReadingSeconds({
    int readSeconds = 0,
    int listenSeconds = 0,
  }) async {
    final today = DateTime.now().toIso8601String().substring(0, 10);
    _readingStats = _readingStats.copyWith(
      todayReadSeconds: _readingStats.todayReadSeconds + readSeconds,
      todayListenSeconds: _readingStats.todayListenSeconds + listenSeconds,
      lastActiveDate: today,
    );
    await _storage.saveStats(_readingStats);
    notifyListeners();
  }

  @override
  Future<void> updateDailyGoalMinutes(int minutes) async {
    _readingStats = _readingStats.copyWith(dailyGoalMinutes: minutes);
    await _storage.saveStats(_readingStats);
    notifyListeners();
  }

  @override
  List<CrossReferenceItem> searchAcrossLibrary(String query) {
    final q = query.trim().toLowerCase();
    if (q.length < 2) return const [];
    final results = <CrossReferenceItem>[];
    for (final book in _books) {
      for (var cIdx = 0; cIdx < book.chapters.length; cIdx++) {
        final chapter = book.chapters[cIdx];
        for (var bIdx = 0; bIdx < chapter.blocks.length; bIdx++) {
          final block = chapter.blocks[bIdx];
          final lower = block.text.toLowerCase();
          final pos = lower.indexOf(q);
          if (pos >= 0) {
            final start = (pos - 36).clamp(0, block.text.length);
            final end = (pos + q.length + 74).clamp(0, block.text.length);
            final snippet =
                '${start > 0 ? '…' : ''}${block.text.substring(start, end)}${end < block.text.length ? '…' : ''}';
            results.add(
              CrossReferenceItem(
                keyword: query.trim(),
                bookId: book.id,
                bookTitle: book.title,
                chapterIndex: cIdx,
                blockIndex: bIdx,
                chapterTitle: chapter.title,
                snippet: snippet,
                wikipediaTitle: query.trim(),
              ),
            );
          }
        }
      }
    }
    return results;
  }
}
