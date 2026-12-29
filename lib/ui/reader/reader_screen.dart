import 'dart:async';

import 'package:church_reading_app/core/theme/app_theme.dart';
import 'package:church_reading_app/models/annotation.dart';
import 'package:church_reading_app/models/book.dart';
import 'package:church_reading_app/models/community_models.dart';
import 'package:church_reading_app/models/reader_settings.dart';
import 'package:church_reading_app/services/community_repository.dart';
import 'package:church_reading_app/services/lazibook_audio_controller.dart';
import 'package:church_reading_app/services/library_repository.dart';
import 'package:church_reading_app/services/offline_bible_service.dart';
import 'package:church_reading_app/services/resources_repository.dart';
import 'package:church_reading_app/ui/audio/lazibook_audio_sheet.dart';
import 'package:church_reading_app/ui/audio/lazibook_player_bar.dart';
import 'package:church_reading_app/ui/reader/apple_aa_sheet.dart';
import 'package:church_reading_app/ui/reader/content_block_widget.dart';
import 'package:church_reading_app/ui/reader/cross_ref_sheet.dart';
import 'package:church_reading_app/ui/reader/footnote_popup.dart';
import 'package:church_reading_app/ui/reader/page_curl_renderer.dart';
import 'package:church_reading_app/ui/reader/quote_card_sheet.dart';
import 'package:church_reading_app/ui/reader/scripture_lookup_popup.dart';
import 'package:church_reading_app/ui/reader/toc_drawer_sheet.dart';
import 'package:material_ui/material_ui.dart';

/// Màn hình Đọc sách kết hợp 100% trải nghiệm Apple Books + LaziBook Audio:
/// - Lật trang 3D kiểu Apple Books / Trượt ngang / Cuộn dọc
/// - Tự động 2 trang song song có rãnh gáy sách khi xoay ngang iPad (`width > height && width >= 768`)
/// - Giữ nguyên đúng đoạn văn đang đọc khi đổi cỡ chữ, giãn dòng hoặc xoay màn hình
/// - Đồng bộ Đọc ↔ Nghe 2 chiều + Chạm địa chỉ Kinh Thánh xem ngay offline + Chế độ Tĩnh lặng tuyệt đối
class ReaderScreen extends StatefulWidget {
  const ReaderScreen({
    super.key,
    required this.library,
    required this.audio,
    required this.community,
    required this.resources,
    required this.palette,
    required this.onBackToLibrary,
    this.initialChapterIndex,
    this.initialBlockIndex,
  });

  final LibraryRepository library;
  final LaziBookAudioController audio;
  final CommunityRepository community;
  final ResourcesRepository resources;
  final ReadingPalette palette;
  final VoidCallback onBackToLibrary;
  final int? initialChapterIndex;
  final int? initialBlockIndex;

  @override
  State<ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends State<ReaderScreen> {
  String _loadedBookId = '';
  int _chapterIndex = 0;
  int _anchorBlockIndex = 0;
  int _logicalPageIndex = 0;
  bool _chromeVisible = true;
  bool _showAudioBar = false;
  bool _needsInitialPageSync = true;

  late PageController _pageController;
  final ScrollController _scrollController = ScrollController();
  Timer? _readingStatsTimer;
  List<ReaderPageSlice> _currentPages = const [];

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    _syncFromBook(
      widget.library.currentBook,
      overrideChapter: widget.initialChapterIndex,
      overrideBlock: widget.initialBlockIndex,
    );
    widget.audio.addListener(_onAudioTick);
    _readingStatsTimer = Timer.periodic(const Duration(seconds: 20), (_) {
      if (mounted && !widget.audio.isPlaying) {
        widget.library.addReadingSeconds(readSeconds: 20);
      }
    });
  }

  @override
  void didUpdateWidget(covariant ReaderScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.library.currentBook.id != _loadedBookId) {
      _syncFromBook(widget.library.currentBook);
    }
  }

  void _syncFromBook(
    Book book, {
    int? overrideChapter,
    int? overrideBlock,
  }) {
    _loadedBookId = book.id;
    final audioSentence = widget.audio.activeBook?.id == book.id
        ? widget.audio.currentSentence
        : null;
    final saved = widget.library.progressMap[book.id];
    final targetChapter = overrideChapter ??
        audioSentence?.chapterIndex ??
        saved?.chapterIndex ??
        0;
    final targetBlock = overrideBlock ??
        audioSentence?.blockIndex ??
        saved?.blockIndex ??
        0;

    _chapterIndex = targetChapter.clamp(0, book.chapters.length - 1);
    _anchorBlockIndex = targetBlock;
    _logicalPageIndex = 0;
    _showAudioBar = false;
    _needsInitialPageSync = true;
  }

  void _onAudioTick() {
    if (!mounted) return;
    final audio = widget.audio;
    final book = widget.library.currentBook;
    if (audio.activeBook?.id != book.id || !audio.isPlaying) return;

    // Khi đang nghe sách, luôn giữ thanh taskbar âm thanh ẩn để trang đọc thoáng sạch
    if (_showAudioBar) {
      setState(() => _showAudioBar = false);
    }

    if (!audio.settings.autoTurnPage) return;

    final sentence = audio.currentSentence;
    if (sentence == null) return;

    if (sentence.chapterIndex != _chapterIndex) {
      setState(() {
        _chapterIndex = sentence.chapterIndex.clamp(0, book.chapters.length - 1);
        _anchorBlockIndex = sentence.blockIndex;
      });
      _persistProgress();
      return;
    }

    if (_currentPages.isNotEmpty) {
      final targetPage =
          BookPaginator.findPageIndexForBlock(_currentPages, sentence.blockIndex);
      if (targetPage != _logicalPageIndex) {
        _jumpToLogicalPage(targetPage);
      }
    }
  }

  void _jumpToLogicalPage(int targetLogicalPage) {
    if (!mounted) return;
    final isWide = _isWideTwoPage(MediaQuery.of(context).size);
    final spreadTarget = isWide ? targetLogicalPage ~/ 2 : targetLogicalPage;
    setState(() {
      _logicalPageIndex = targetLogicalPage;
      if (targetLogicalPage < _currentPages.length &&
          _currentPages[targetLogicalPage].blockIndices.isNotEmpty) {
        _anchorBlockIndex = _currentPages[targetLogicalPage].blockIndices.first;
      }
    });
    if (_pageController.hasClients) {
      _pageController.animateToPage(
        spreadTarget,
        duration: const Duration(milliseconds: 340),
        curve: Curves.easeOutCubic,
      );
    }
    _persistProgress();
  }

  void _jumpToChapterAndBlock(int chapterIndex, int blockIndex) {
    final book = widget.library.currentBook;
    final safeCh = chapterIndex.clamp(0, book.chapters.length - 1);
    setState(() {
      _chapterIndex = safeCh;
      _anchorBlockIndex = blockIndex;
      _logicalPageIndex = 0;
    });
    if (_pageController.hasClients) {
      _pageController.jumpToPage(0);
    }
    if (_scrollController.hasClients) {
      _scrollController.jumpTo(0);
    }
    _persistProgress();
  }

  void _persistProgress() {
    final book = widget.library.currentBook;
    if (book.chapters.isEmpty) return;
    var blocksBefore = 0;
    for (var i = 0; i < _chapterIndex; i++) {
      blocksBefore += book.chapters[i].blocks.length;
    }
    final total = book.totalBlocks.clamp(1, 999999);
    final ratio = ((blocksBefore + _anchorBlockIndex + 1) / total).clamp(0.0, 1.0);

    widget.library.saveReadingProgress(
      ReadingProgress(
        bookId: book.id,
        chapterIndex: _chapterIndex,
        blockIndex: _anchorBlockIndex,
        overallProgress: ratio,
        updatedAtIso: DateTime.now().toIso8601String(),
      ),
    );
  }

  bool _isWideTwoPage(Size size) {
    return widget.library.readerSettings.twoPageSpreadOnWide &&
        widget.library.readerSettings.pageTurnStyle !=
            PageTurnStyle.verticalScroll &&
        size.width > size.height &&
        size.width >= 768;
  }

  void _turnPagePrevious(bool isTwoPage) {
    final step = isTwoPage ? 2 : 1;
    if (_logicalPageIndex - step >= 0) {
      _jumpToLogicalPage(_logicalPageIndex - step);
    } else if (_chapterIndex > 0) {
      _jumpToChapterAndBlock(_chapterIndex - 1, 0);
    }
  }

  void _turnPageNext(bool isTwoPage) {
    final step = isTwoPage ? 2 : 1;
    if (_logicalPageIndex + step < _currentPages.length) {
      _jumpToLogicalPage(_logicalPageIndex + step);
    } else if (_chapterIndex + 1 < widget.library.currentBook.chapters.length) {
      _jumpToChapterAndBlock(_chapterIndex + 1, 0);
    }
  }

  void _openAaSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AnimatedBuilder(
        animation: widget.library,
        builder: (ctx, _) => AppleAaSheet(
          settings: widget.library.readerSettings,
          palette: ReadingPalette.fromPreset(
            widget.library.readerSettings.themePreset,
          ),
          onChanged: widget.library.updateReaderSettings,
        ),
      ),
    );
  }

  void _openTocSheet() {
    final book = widget.library.currentBook;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => TocDrawerSheet(
        book: book,
        currentChapterIndex: _chapterIndex,
        palette: widget.palette,
        bookmarks: widget.library.bookmarks,
        highlights: widget.library.highlights,
        onJumpTo: _jumpToChapterAndBlock,
        onDeleteHighlight: widget.library.removeHighlight,
      ),
    );
  }

  void _openAudioSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => LaziBookAudioSheet(
        audio: widget.audio,
        palette: widget.palette,
        currentBook: widget.library.currentBook,
        currentChapterIndex: _chapterIndex,
      ),
    );
  }

  void _openSearchSheet([String initialQuery = '']) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => CrossRefAndSearchSheet(
        initialQuery: initialQuery,
        library: widget.library,
        resources: widget.resources,
        palette: widget.palette,
        onJumpToResult: (bookId, chIdx, bIdx) {
          widget.library.selectBook(bookId);
          _jumpToChapterAndBlock(chIdx, bIdx);
        },
      ),
    );
  }

  /// Menu tương tác chuẩn Apple Books + LaziBook khi nhấn giữ vào bất kỳ đoạn văn nào.
  void _showBlockActionMenu(ContentBlock block, int blockIndex) {
    final book = widget.library.currentBook;
    final chapter = book.chapters[_chapterIndex];
    final palette = widget.palette;

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: palette.elevatedSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: palette.divider,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                block.text,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  fontStyle: FontStyle.italic,
                  color: palette.textSecondary,
                ),
              ),
              const SizedBox(height: 14),
              // 5 màu Highlight Apple Books
              Row(
                children: [
                  Text(
                    'Tô sáng:',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: palette.textPrimary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  ...HighlightColor.values.map(
                    (c) => Padding(
                      padding: const EdgeInsets.only(right: 10),
                      child: InkWell(
                        onTap: () {
                          Navigator.pop(ctx);
                          widget.library.addHighlight(
                            TextHighlight(
                              id: 'hl_${DateTime.now().millisecondsSinceEpoch}',
                              bookId: book.id,
                              chapterIndex: _chapterIndex,
                              blockIndex: blockIndex,
                              selectedText: block.text,
                              color: c,
                              createdAtIso: DateTime.now().toIso8601String(),
                            ),
                          );
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Đã tô sáng màu ${c.label}.')),
                          );
                        },
                        customBorder: const CircleBorder(),
                        child: Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: c.solidDotColor(),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: palette.divider,
                              width: 1.5,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton.icon(
                    onPressed: () {
                      Navigator.pop(ctx);
                      setState(() => _showAudioBar = false);
                      widget.audio.playFromPosition(
                        book: book,
                        chapterIndex: _chapterIndex,
                        blockIndex: blockIndex,
                      );
                    },
                    icon: const Icon(Icons.headphones_rounded, size: 18),
                    label: const Text('Nghe từ đây'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pop(ctx);
                      _showAddNoteDialog(block, blockIndex);
                    },
                    icon: const Icon(Icons.edit_note_rounded, size: 18),
                    label: const Text('Ghi chú'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pop(ctx);
                      showModalBottomSheet<void>(
                        context: context,
                        isScrollControlled: true,
                        backgroundColor: Colors.transparent,
                        builder: (_) => QuoteCardSheet(
                          quoteText: block.text,
                          book: book,
                          chapterTitle: chapter.title,
                          palette: palette,
                          onShareToDiscussion: () {
                            widget.community.addDiscussion(
                              DiscussionPost(
                                id: 'disc_${DateTime.now().millisecondsSinceEpoch}',
                                authorName: 'Thành viên Hội Thánh',
                                bookReference: '${book.title} • ${chapter.title}',
                                title: 'Trích dẫn suy ngẫm từ ${book.title}',
                                content: '“${block.text}”',
                                createdAtIso: DateTime.now().toIso8601String(),
                              ),
                            );
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Đã chia sẻ thẻ trích dẫn sang mục Thảo luận Cộng đồng.',
                                ),
                              ),
                            );
                          },
                        ),
                      );
                    },
                    icon: const Icon(Icons.format_quote_rounded, size: 18),
                    label: const Text('Thẻ trích dẫn'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pop(ctx);
                      final firstWords = block.text
                          .split(RegExp(r'\s+'))
                          .take(3)
                          .join(' ');
                      _openSearchSheet(firstWords);
                    },
                    icon: const Icon(Icons.link_rounded, size: 18),
                    label: const Text('Tra chéo / Wiki'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showAddNoteDialog(ContentBlock block, int blockIndex) async {
    final controller = TextEditingController();
    final book = widget.library.currentBook;
    final note = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: widget.palette.elevatedSurface,
        title: Text(
          'Thêm ghi chú cá nhân',
          style: TextStyle(color: widget.palette.textPrimary),
        ),
        content: TextField(
          controller: controller,
          maxLines: 4,
          autofocus: true,
          style: TextStyle(color: widget.palette.textPrimary),
          decoration: const InputDecoration(
            hintText: 'Viết cảm nhận hoặc lời cầu nguyện của bạn...',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: const Text('Lưu ghi chú'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (note != null && note.isNotEmpty) {
      await widget.library.addHighlight(
        TextHighlight(
          id: 'hl_${DateTime.now().millisecondsSinceEpoch}',
          bookId: book.id,
          chapterIndex: _chapterIndex,
          blockIndex: blockIndex,
          selectedText: block.text,
          color: HighlightColor.yellow,
          note: note,
          createdAtIso: DateTime.now().toIso8601String(),
        ),
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Đã lưu ghi chú vào mục Tô sáng & Ghi chú.')),
        );
      }
    }
  }

  @override
  void dispose() {
    widget.audio.removeListener(_onAudioTick);
    _readingStatsTimer?.cancel();
    _pageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final book = widget.library.currentBook;
    final settings = widget.library.readerSettings;
    final palette = widget.palette;
    final chapter = book.chapters[_chapterIndex.clamp(0, book.chapters.length - 1)];
    final isBookmarked = widget.library.bookmarks.any(
      (b) =>
          b.bookId == book.id &&
          b.chapterIndex == _chapterIndex &&
          (b.blockIndex - _anchorBlockIndex).abs() <= 1,
    );

    return Scaffold(
      backgroundColor: palette.background,
      body: SafeArea(
        child: AnimatedBuilder(
          animation: widget.audio,
          builder: (context, _) {
            final activeSentence =
                widget.audio.activeBook?.id == book.id &&
                        (widget.audio.isPlaying || widget.audio.isPaused)
                    ? widget.audio.currentSentence
                    : null;

            return Column(
              children: [
                // Top Apple Books Header (hides smoothly when immersed in reading)
                AnimatedSize(
                  duration: const Duration(milliseconds: 220),
                  child: _chromeVisible
                      ? _buildTopBar(book, chapter, isBookmarked)
                      : _buildMinimalRunningHeader(book, chapter),
                ),

                // Slim live progress banner when VieNeu ONNX (.onnx) is downloading/loading
                if (widget.audio.onnxProgress.status == 'downloading' ||
                    widget.audio.onnxProgress.status == 'loading')
                  Container(
                    width: double.infinity,
                    color: palette.accentSoft,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 5,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.audio.onnxProgress.message,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: palette.accent,
                          ),
                        ),
                        const SizedBox(height: 3),
                        LinearProgressIndicator(
                          value: widget.audio.onnxProgress.progress > 0
                              ? widget.audio.onnxProgress.progress
                              : null,
                          minHeight: 3,
                          backgroundColor: palette.divider,
                          color: palette.accent,
                        ),
                      ],
                    ),
                  ),

                // Main Reading Surface (Paged Curl/Slide or Vertical Scroll)
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final screenSize = MediaQuery.of(context).size;
                      final isTwoPage = _isWideTwoPage(screenSize);

                      if (settings.pageTurnStyle ==
                          PageTurnStyle.verticalScroll) {
                        return _buildVerticalScrollReader(
                          book: book,
                          chapter: chapter,
                          activeSentence: activeSentence,
                        );
                      }

                      final singlePageWidth = isTwoPage
                          ? (constraints.maxWidth - 24) / 2
                          : constraints.maxWidth;
                      final pages = BookPaginator.paginateChapter(
                        chapter: chapter,
                        pageWidth: singlePageWidth,
                        pageHeight: constraints.maxHeight,
                        settings: settings,
                        textScaler: MediaQuery.textScalerOf(context),
                      );
                      _currentPages = pages;

                      // Preserve exact active paragraph when repaginated
                      final preservedLogicalPage =
                          BookPaginator.findPageIndexForBlock(
                        pages,
                        _anchorBlockIndex,
                      );
                      final targetSpread = isTwoPage
                          ? preservedLogicalPage ~/ 2
                          : preservedLogicalPage;

                      final maxSpreads = isTwoPage
                          ? (pages.length / 2).ceil()
                          : pages.length;

                      if (_needsInitialPageSync) {
                        _needsInitialPageSync = false;
                        _logicalPageIndex = preservedLogicalPage;
                        if (targetSpread > 0) {
                          WidgetsBinding.instance.addPostFrameCallback((_) {
                            if (mounted && _pageController.hasClients) {
                              _pageController.jumpToPage(targetSpread);
                            }
                          });
                        }
                      } else if (_pageController.hasClients) {
                        final currentSpread =
                            (_pageController.page ?? 0).round();
                        if (currentSpread >= maxSpreads) {
                          WidgetsBinding.instance.addPostFrameCallback((_) {
                            if (mounted && _pageController.hasClients) {
                              _pageController.jumpToPage(targetSpread);
                            }
                          });
                        }
                      }

                      return AppleBooksPagedView(
                        pageController: _pageController,
                        pageCount: pages.length,
                        turnStyle: settings.pageTurnStyle,
                        palette: palette,
                        isTwoPageSpread: isTwoPage,
                        onTapCenter: () =>
                            setState(() => _chromeVisible = !_chromeVisible),
                        onRequestPrev: () => _turnPagePrevious(isTwoPage),
                        onRequestNext: () => _turnPageNext(isTwoPage),
                        onPageChanged: (logicalIdx) {
                          setState(() {
                            _logicalPageIndex = logicalIdx;
                            if (logicalIdx < pages.length &&
                                pages[logicalIdx].blockIndices.isNotEmpty) {
                              _anchorBlockIndex =
                                  pages[logicalIdx].blockIndices.first;
                            }
                          });
                          _persistProgress();
                        },
                        pageBuilder: (ctx, logicalPageIdx) {
                          final slice = pages[
                              logicalPageIdx.clamp(0, pages.length - 1)];
                          return _buildSinglePage(
                            book: book,
                            chapter: chapter,
                            slice: slice,
                            totalPages: pages.length,
                            pageHeight: constraints.maxHeight,
                            activeSentence: activeSentence,
                          );
                        },
                      );
                    },
                  ),
                ),

                // Thanh Audio chỉ hiện khi người dùng chủ động mở (tự ẩn ngay khi bấm Nghe sách!)
                if (_showAudioBar && !widget.audio.isPlaying)
                  LaziBookPlayerBar(
                    audio: widget.audio,
                    book: book,
                    chapterIndex: _chapterIndex,
                    palette: palette,
                    onExpandSheet: _openAudioSheet,
                  ),

                // Thanh taskbar đọc sách thu gọn (tự ẩn khi chạm giữa trang)
                AnimatedSize(
                  duration: const Duration(milliseconds: 220),
                  child: _chromeVisible
                      ? _buildBottomActionPill(book, chapter)
                      : const SizedBox.shrink(),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildTopBar(Book book, BookChapter chapter, bool isBookmarked) {
    final palette = widget.palette;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: palette.background,
        border: Border(bottom: BorderSide(color: palette.divider, width: 0.6)),
      ),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Về Thư viện',
            onPressed: widget.onBackToLibrary,
            icon: Icon(Icons.chevron_left_rounded,
                size: 26, color: palette.textPrimary),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  book.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: palette.textPrimary,
                  ),
                ),
                Text(
                  chapter.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13.5,
                    color: palette.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          // Khi đang nghe sách & thanh audio đã ẩn -> nút gọn rõ trên thanh trên để tạm dừng nhanh
          if (widget.audio.isPlaying)
            InkWell(
              onTap: () => widget.audio.pause(),
              borderRadius: BorderRadius.circular(18),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: palette.accentSoft,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.pause_rounded, size: 18, color: palette.accent),
                    const SizedBox(width: 3),
                    Text(
                      'Tạm dừng',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: palette.accent,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          IconButton(
            tooltip: 'Tìm trong sách & Tham chiếu chéo',
            onPressed: () => _openSearchSheet(),
            icon:
                Icon(Icons.search_rounded, size: 24, color: palette.textPrimary),
          ),
          IconButton(
            tooltip: isBookmarked ? 'Bỏ đánh dấu trang' : 'Đánh dấu trang',
            onPressed: () {
              final excerpt = chapter.blocks.isNotEmpty
                  ? chapter.blocks[_anchorBlockIndex.clamp(
                          0, chapter.blocks.length - 1)]
                      .text
                  : chapter.title;
              widget.library.toggleBookmark(
                bookId: book.id,
                chapterIndex: _chapterIndex,
                blockIndex: _anchorBlockIndex,
                chapterTitle: chapter.title,
                excerpt: excerpt,
              );
            },
            icon: Icon(
              isBookmarked
                  ? Icons.bookmark_rounded
                  : Icons.bookmark_border_rounded,
              size: 24,
              color: isBookmarked ? palette.accent : palette.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  void _openScriptureLookup(BibleReferenceMatch ref) {
    final entry = OfflineBibleService.lookup(ref);
    final readerSettings = widget.library.readerSettings;
    final book = widget.library.currentBook;
    ScriptureLookupPopup.show(
      context,
      entry: entry,
      palette: widget.palette,
      baseFontSize: readerSettings.fontSize,
      fontFamily: readerSettings.fontFamily.fontFamilyName,
      fontFamilyFallback: readerSettings.fontFamily.fallbackFonts,
      onSaveToNotebook: () async {
        await widget.library.addHighlight(
          TextHighlight(
            id: 'hl_${DateTime.now().millisecondsSinceEpoch}',
            bookId: book.id,
            chapterIndex: _chapterIndex,
            blockIndex: _anchorBlockIndex,
            selectedText: '${entry.verseText} (${entry.reference})',
            color: HighlightColor.yellow,
            note: 'Trích từ ${entry.reference} khi đọc "${book.title}"',
            createdAtIso: DateTime.now().toIso8601String(),
          ),
        );
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Đã lưu ${entry.reference} vào Sổ tay trích dẫn.'),
            ),
          );
        }
      },
    );
  }

  Widget _buildMinimalRunningHeader(Book book, BookChapter chapter) {
    if (widget.library.readerSettings.quietReadingMode) {
      return const SizedBox(height: 6);
    }
    final palette = widget.palette;
    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 8, 22, 2),
      child: Row(
        children: [
          Expanded(
            child: Text(
              chapter.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13,
                color: palette.textSecondary.withValues(alpha: 0.82),
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Text(
            book.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13,
              color: palette.textSecondary.withValues(alpha: 0.72),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSinglePage({
    required Book book,
    required BookChapter chapter,
    required ReaderPageSlice slice,
    required int totalPages,
    required double pageHeight,
    required dynamic activeSentence,
  }) {
    final palette = widget.palette;
    final readerSettings = widget.library.readerSettings;
    final usableHeight = (pageHeight - 58.0).clamp(180.0, 2200.0);
    final imgCap = (usableHeight * 0.56).clamp(120.0, 260.0);

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 680),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 10, 22, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Chế độ lật trang chỉ hiển thị đúng nội dung vừa khít 1 màn hình của thiết bị (không cuộn dọc)
              Expanded(
                child: ClipRect(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final frag in slice.fragments)
                        ContentBlockWidget(
                          block: chapter.blocks[frag.blockIndex],
                          blockIndex: frag.blockIndex,
                          chapterIndex: _chapterIndex,
                          palette: palette,
                          settings: readerSettings,
                          footnotes: book.footnotes,
                          highlights: widget.library.highlights
                              .where((h) => h.bookId == book.id)
                              .toList(),
                          activeSentence: activeSentence,
                          activeWordStart: widget.audio.activeWordStart,
                          activeWordEnd: widget.audio.activeWordEnd,
                          startChar: frag.startChar,
                          endChar: frag.endChar,
                          isContinuation: frag.isContinuation,
                          maxImageHeight: imgCap,
                          onScriptureTap: _openScriptureLookup,
                          onFootnoteTap: (fn) => FootnotePopup.show(
                            context,
                            footnote: fn,
                            palette: palette,
                            baseFontSize: readerSettings.fontSize,
                            fontFamily: readerSettings.fontFamily.fontFamilyName,
                            fontFamilyFallback:
                                readerSettings.fontFamily.fallbackFonts,
                          ),
                          onBlockActionTap: _showBlockActionMenu,
                          onListenFromBlock: (bIndex, sIndex) {
                            setState(() => _showAudioBar = false);
                            widget.audio.playFromPosition(
                              book: book,
                              chapterIndex: _chapterIndex,
                              blockIndex: bIndex,
                              sentenceIndexInBlock: sIndex,
                            );
                          },
                        ),
                    ],
                  ),
                ),
              ),
              // Subtle Apple Books page footer (ẩn hoàn toàn khi bật Chế độ Tĩnh lặng tuyệt đối)
              if (!readerSettings.quietReadingMode)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Chương ${_chapterIndex + 1}/${book.chapters.length}',
                        style: TextStyle(
                          fontSize: 13,
                          color: palette.textSecondary,
                        ),
                      ),
                      Text(
                        'Trang ${slice.pageIndex + 1} / $totalPages',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: palette.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildVerticalScrollReader({
    required Book book,
    required BookChapter chapter,
    required dynamic activeSentence,
  }) {
    final palette = widget.palette;
    final readerSettings = widget.library.readerSettings;
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: () => setState(() => _chromeVisible = !_chromeVisible),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 700),
          child: ListView.builder(
            controller: _scrollController,
            padding: const EdgeInsets.fromLTRB(22, 16, 22, 48),
            itemCount: chapter.blocks.length + 1,
            itemBuilder: (ctx, index) {
              if (index == chapter.blocks.length) {
                return Padding(
                  padding: const EdgeInsets.only(top: 24),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      if (_chapterIndex > 0)
                        OutlinedButton.icon(
                          onPressed: () =>
                              _jumpToChapterAndBlock(_chapterIndex - 1, 0),
                          icon: const Icon(Icons.arrow_back_rounded),
                          label: const Text('Chương trước'),
                        )
                      else
                        const SizedBox.shrink(),
                      if (_chapterIndex + 1 < book.chapters.length)
                        FilledButton.icon(
                          onPressed: () =>
                              _jumpToChapterAndBlock(_chapterIndex + 1, 0),
                          icon: const Icon(Icons.arrow_forward_rounded),
                          label: const Text('Chương tiếp'),
                        ),
                    ],
                  ),
                );
              }

              return ContentBlockWidget(
                block: chapter.blocks[index],
                blockIndex: index,
                chapterIndex: _chapterIndex,
                palette: palette,
                settings: readerSettings,
                footnotes: book.footnotes,
                highlights: widget.library.highlights
                    .where((h) => h.bookId == book.id)
                    .toList(),
                activeSentence: activeSentence,
                activeWordStart: widget.audio.activeWordStart,
                activeWordEnd: widget.audio.activeWordEnd,
                onScriptureTap: _openScriptureLookup,
                onFootnoteTap: (fn) => FootnotePopup.show(
                  context,
                  footnote: fn,
                  palette: palette,
                  baseFontSize: readerSettings.fontSize,
                  fontFamily: readerSettings.fontFamily.fontFamilyName,
                  fontFamilyFallback: readerSettings.fontFamily.fallbackFonts,
                ),
                onBlockActionTap: _showBlockActionMenu,
                onListenFromBlock: (bIndex, sIndex) {
                  setState(() => _showAudioBar = false);
                  widget.audio.playFromPosition(
                    book: book,
                    chapterIndex: _chapterIndex,
                    blockIndex: bIndex,
                    sentenceIndexInBlock: sIndex,
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildBottomActionPill(Book book, BookChapter chapter) {
    final palette = widget.palette;
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
      decoration: BoxDecoration(
        color: palette.surface,
        border: Border(top: BorderSide(color: palette.divider, width: 0.6)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _pillButton(
            icon: Icons.format_list_bulleted_rounded,
            label: 'Mục lục',
            onTap: _openTocSheet,
          ),
          _pillButton(
            icon: Icons.text_fields_rounded,
            label: 'Aa',
            onTap: _openAaSheet,
          ),
          _pillButton(
            icon: widget.audio.isPlaying
                ? Icons.pause_circle_outline_rounded
                : Icons.headphones_rounded,
            label: widget.audio.isPlaying ? 'Tạm dừng' : 'Nghe sách',
            highlighted: widget.audio.isPlaying,
            onTap: () {
              if (widget.audio.isPlaying) {
                widget.audio.pause();
                setState(() => _showAudioBar = true);
              } else {
                // Khi bấm Nghe sách -> phát ngay và ẩn thanh taskbar âm thanh
                setState(() => _showAudioBar = false);
                widget.audio.playFromPosition(
                  book: book,
                  chapterIndex: _chapterIndex,
                  blockIndex: _anchorBlockIndex,
                );
              }
            },
          ),
          _pillButton(
            icon: Icons.tune_rounded,
            label: 'Âm thanh',
            onTap: _openAudioSheet,
          ),
          _pillButton(
            icon: Icons.skip_next_rounded,
            label: 'Chương kế',
            onTap: _chapterIndex + 1 < book.chapters.length
                ? () => _jumpToChapterAndBlock(_chapterIndex + 1, 0)
                : null,
          ),
        ],
      ),
    );
  }

  Widget _pillButton({
    required IconData icon,
    required String label,
    VoidCallback? onTap,
    bool highlighted = false,
  }) {
    final palette = widget.palette;
    final color = onTap == null
        ? palette.divider
        : highlighted
            ? palette.accent
            : palette.textPrimary;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        constraints: const BoxConstraints(minWidth: 56, minHeight: 50),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 23, color: color),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: highlighted ? FontWeight.w700 : FontWeight.w600,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
