import 'package:church_reading_app/core/constants/app_constants.dart';
import 'package:church_reading_app/core/theme/app_theme.dart';
import 'package:church_reading_app/models/book.dart';
import 'package:church_reading_app/services/book_parser_service.dart';
import 'package:church_reading_app/services/lazibook_audio_controller.dart';
import 'package:church_reading_app/services/library_repository.dart';
import 'package:church_reading_app/services/vieneu_onnx_bridge.dart';
import 'package:church_reading_app/ui/library/book_cover_widget.dart';
import 'package:church_reading_app/ui/widgets/app_brand_logo.dart';
import 'package:material_ui/material_ui.dart';

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({
    super.key,
    required this.library,
    required this.audio,
    required this.palette,
    required this.onOpenBook,
    required this.onOpenBookAt,
    required this.onListenBook,
    required this.onOpenQuotesNotebook,
    required this.onOpenSettings,
  });

  final LibraryRepository library;
  final LaziBookAudioController audio;
  final ReadingPalette palette;
  final void Function(Book book) onOpenBook;
  final void Function(Book book, int chapterIndex, int blockIndex) onOpenBookAt;
  final void Function(Book book) onListenBook;
  final VoidCallback onOpenQuotesNotebook;
  final VoidCallback onOpenSettings;

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  String _searchQuery = '';
  bool _isImporting = false;
  int _dailyQuoteOffset = 0;
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _handleImportBook() async {
    // Gọi trình chọn tệp ngay trong thao tác chạm (quan trọng với Safari trên iPad/iOS)
    try {
      final picked = await VieNeuOnnxBridge.pickBookFile();
      if (picked == null) return;
      if (!mounted) return;
      setState(() => _isImporting = true);

      if (picked.bytes.isEmpty) {
        _showSnack('Tệp đã chọn bị trống. Vui lòng chọn tệp khác.');
        return;
      }

      final imported = await widget.library.importBookBytes(
        bytes: picked.bytes,
        fileName: picked.name,
        savedLocalPath: picked.path,
      );
      if (!mounted) return;
      _showSnack('Đã thêm "${imported.title}" vào thư viện ngoại tuyến.');
      widget.onOpenBook(imported);
    } on BookImportException catch (e) {
      if (mounted) _showSnack(e.message);
    } catch (e) {
      if (mounted) {
        _showSnack('Không thể nhập tệp: $e');
      }
    } finally {
      if (mounted) setState(() => _isImporting = false);
    }
  }

  Future<void> _confirmDeleteBook(Book book) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: widget.palette.elevatedSurface,
        title: Text(
          'Gỡ bỏ sách này?',
          style: TextStyle(color: widget.palette.textPrimary),
        ),
        content: Text(
          'Cuốn "${book.title}" và tiến độ đọc của tệp nhập vào sẽ bị xóa khỏi thiết bị. Sách mẫu Hội Thánh luôn được bảo vệ.',
          style: TextStyle(color: widget.palette.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: Colors.red.shade700),
            child: const Text('Gỡ bỏ'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await widget.library.deleteUserBook(book.id);
      if (mounted) _showSnack('Đã gỡ bỏ "${book.title}".');
    }
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = widget.palette;
    final books = widget.library.books;
    final currentBook = widget.library.currentBook;
    final currentProgress = widget.library.progressMap[currentBook.id];
    final stats = widget.library.readingStats;

    final filtered = books.where((b) {
      if (_searchQuery.trim().isEmpty) return true;
      final q = _searchQuery.toLowerCase();
      return b.title.toLowerCase().contains(q) ||
          b.author.toLowerCase().contains(q) ||
          b.category.toLowerCase().contains(q);
    }).toList();

    return Scaffold(
      backgroundColor: palette.background,
      appBar: AppBar(
        toolbarHeight: 74,
        titleSpacing: 16,
        title: Row(
          children: [
            AppBrandLogo(palette: palette, size: 50),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Thư viện',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: palette.textPrimary,
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.3,
                      height: 1.15,
                    ),
                  ),
                  Text(
                    AppConstants.appName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: palette.textSecondary,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w500,
                      height: 1.2,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Cá nhân & Cài đặt',
            onPressed: widget.onOpenSettings,
            icon: const Icon(Icons.account_circle_outlined, size: 28),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: FilledButton.icon(
              onPressed: _isImporting ? null : _handleImportBook,
              icon: _isImporting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2.2),
                    )
                  : const Icon(Icons.add_rounded, size: 22),
              label: const Text(
                'Nhập sách',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
              ),
              style: FilledButton.styleFrom(
                minimumSize: const Size(48, 44),
                padding: const EdgeInsets.symmetric(horizontal: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(22),
                ),
              ),
            ),
          ),
        ],
      ),
      body: CustomScrollView(
        slivers: [
          // 1. Apple Books "Đang đọc" (Reading Now) Hero Card
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: _buildReadingNowCard(
                context,
                currentBook,
                currentProgress,
              ),
            ),
          ),

          // 1b. Daily Resurface — Nhắc lại 1 câu hay mỗi ngày & Sổ tay trích dẫn
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              child: _buildDailyResurfaceCard(palette, books),
            ),
          ),

          // 2. Daily Reading & Listening Goal Ring (Apple Books + LaziBook Stats)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
              child: _buildDailyGoalBanner(palette, stats.totalTodayMinutes,
                  stats.dailyGoalMinutes, stats.goalProgress, stats.streakDays),
            ),
          ),

          // 3. Search Bar
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
              child: TextField(
                controller: _searchController,
                onChanged: (v) => setState(() => _searchQuery = v),
                style: TextStyle(color: palette.textPrimary, fontSize: 16.5),
                decoration: InputDecoration(
                  hintText: 'Tìm tên sách, tác giả hoặc chủ đề...',
                  hintStyle:
                      TextStyle(color: palette.textSecondary, fontSize: 16),
                  prefixIcon: Icon(
                    Icons.search_rounded,
                    size: 24,
                    color: palette.textSecondary,
                  ),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.close_rounded, size: 22),
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _searchQuery = '');
                          },
                        )
                      : null,
                  filled: true,
                  fillColor: palette.surface,
                  contentPadding: const EdgeInsets.symmetric(vertical: 14),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: palette.divider),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: palette.divider),
                  ),
                ),
              ),
            ),
          ),

          // 4. Shelf Header
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Kệ sách của bạn (${filtered.length})',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  Text(
                    'EPUB • PDF • DOCX • TXT',
                    style: TextStyle(
                      fontSize: 13.5,
                      color: palette.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // 5. Book Shelf Grid (BoxFit.contain covers, info cleanly separated below)
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 120),
            sliver: SliverLayoutBuilder(
              builder: (context, constraints) {
                final width = constraints.crossAxisExtent;
                final crossAxisCount = width >= 900
                    ? 4
                    : width >= 600
                        ? 3
                        : 2;
                return SliverGrid(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final book = filtered[index];
                      final progress = widget.library.progressMap[book.id];
                      return _buildShelfBookCard(book, progress);
                    },
                    childCount: filtered.length,
                  ),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: crossAxisCount,
                    mainAxisSpacing: 22,
                    crossAxisSpacing: 16,
                    childAspectRatio: 0.51,
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReadingNowCard(
    BuildContext context,
    Book book,
    ReadingProgress? progress,
  ) {
    final palette = widget.palette;
    final pct = ((progress?.overallProgress ?? 0.0) * 100).round();
    final chapterTitle = book.chapters.isNotEmpty
        ? book.chapters[(progress?.chapterIndex ?? 0)
                .clamp(0, book.chapters.length - 1)]
            .title
        : '';

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: palette.elevatedSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: palette.divider),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 112,
            height: 164,
            child: BookCoverWidget(book: book, palette: palette),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: palette.accentSoft,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    'Đang đọc',
                    style: TextStyle(
                      color: palette.accent,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  book.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontSize: 20,
                        height: 1.25,
                      ),
                ),
                const SizedBox(height: 4),
                Text(
                  book.author,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: palette.textSecondary, fontSize: 15),
                ),
                if (chapterTitle.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    chapterTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: palette.textSecondary,
                      fontSize: 14,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: (progress?.overallProgress ?? 0.05).clamp(0.02, 1.0),
                    minHeight: 6,
                    backgroundColor: palette.divider,
                    color: palette.accent,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  'Đã đọc $pct%',
                  style: TextStyle(
                    fontSize: 14,
                    color: palette.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  children: [
                    FilledButton.icon(
                      onPressed: () => widget.onOpenBook(book),
                      icon: const Icon(Icons.menu_book_rounded, size: 20),
                      label: const Text('Đọc tiếp'),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(48, 46),
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => widget.onListenBook(book),
                      icon: const Icon(Icons.headphones_rounded, size: 20),
                      label: const Text('Nghe sách'),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(48, 46),
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        side: BorderSide(color: palette.accent),
                        foregroundColor: palette.accent,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDailyGoalBanner(
    ReadingPalette palette,
    int doneMinutes,
    int goalMinutes,
    double progress,
    int streakDays,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: palette.divider),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 56,
            height: 56,
            child: Stack(
              fit: StackFit.expand,
              children: [
                CircularProgressIndicator(
                  value: progress.clamp(0.04, 1.0),
                  strokeWidth: 5.5,
                  backgroundColor: palette.divider,
                  color: palette.accent,
                ),
                Center(
                  child: Text(
                    '${(progress * 100).round()}%',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: palette.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Mục tiêu đọc & nghe hôm nay',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: palette.textPrimary,
                    fontSize: 16.5,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '$doneMinutes / $goalMinutes phút • Chuỗi $streakDays ngày liên tiếp',
                  style: TextStyle(
                    color: palette.textSecondary,
                    fontSize: 14.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildShelfBookCard(Book book, ReadingProgress? progress) {
    final palette = widget.palette;
    final pct = ((progress?.overallProgress ?? 0.0) * 100).round();
    final isCurrent = widget.library.currentBook.id == book.id;

    return InkWell(
      onTap: () => widget.onOpenBook(book),
      borderRadius: BorderRadius.circular(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: BookCoverWidget(book: book, palette: palette),
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  book.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                    height: 1.25,
                    color: palette.textPrimary,
                  ),
                ),
              ),
              if (!book.isSample)
                IconButton(
                  tooltip: 'Gỡ bỏ sách đã nhập',
                  onPressed: () => _confirmDeleteBook(book),
                  icon: Icon(
                    Icons.delete_outline_rounded,
                    size: 21,
                    color: palette.textSecondary,
                  ),
                  visualDensity: VisualDensity.compact,
                ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            book.author,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 14, color: palette.textSecondary),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Flexible(
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: isCurrent ? palette.accentSoft : palette.surface,
                    borderRadius: BorderRadius.circular(7),
                  ),
                  child: Text(
                    isCurrent
                        ? 'Đang đọc • $pct%'
                        : '${book.sourceFormat} • $pct%',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: isCurrent ? palette.accent : palette.textSecondary,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              InkWell(
                onTap: () => widget.onListenBook(book),
                borderRadius: BorderRadius.circular(20),
                child: Padding(
                  padding: const EdgeInsets.all(6),
                  child: Icon(
                    Icons.headphones_rounded,
                    size: 22,
                    color: palette.accent,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Thẻ "Suy ngẫm hôm nay" (Daily Resurface):
  /// - Ưu tiên gợi lại 1 câu bạn đã tô sáng trong Sổ tay trích dẫn (theo hạt giống ngày hôm nay)
  /// - Nếu chưa tô sáng câu nào, chọn 1 câu trích dẫn / Kinh Thánh tinh tuyển ngay từ kệ sách của bạn
  Widget _buildDailyResurfaceCard(ReadingPalette palette, List<Book> books) {
    final highlights = widget.library.highlights;
    final now = DateTime.now();
    final daySeed = now.year * 1000 + now.month * 37 + now.day;

    String quoteText = '';
    String sourceLabel = '';
    String? noteText;
    Book? targetBook;
    int targetChapter = 0;
    int targetBlock = 0;
    bool fromPersonalHighlights = false;

    if (highlights.isNotEmpty) {
      final pick = highlights[(daySeed + _dailyQuoteOffset) % highlights.length];
      quoteText = pick.selectedText;
      noteText = pick.note;
      fromPersonalHighlights = true;
      for (final b in books) {
        if (b.id == pick.bookId) {
          targetBook = b;
          break;
        }
      }
      targetChapter = pick.chapterIndex;
      targetBlock = pick.blockIndex;
      sourceLabel = targetBook != null
          ? '${targetBook.title} • Chương ${targetChapter + 1}'
          : 'Sổ tay trích dẫn của bạn';
    } else {
      // Tinh tuyển tự động các câu Kinh Thánh / trích dẫn hay từ sách trên kệ
      final curated = <(String, String, Book, int, int)>[];
      for (final b in books) {
        for (var cIdx = 0; cIdx < b.chapters.length; cIdx++) {
          final ch = b.chapters[cIdx];
          for (var bIdx = 0; bIdx < ch.blocks.length; bIdx++) {
            final blk = ch.blocks[bIdx];
            if ((blk.type == ContentBlockType.scriptureBox ||
                    blk.type == ContentBlockType.blockquote) &&
                blk.text.trim().length >= 24) {
              final ref = (blk.reference != null && blk.reference!.isNotEmpty)
                  ? '${blk.reference} • ${b.title}'
                  : '${b.title} • ${ch.title}';
              curated.add((blk.text.trim(), ref, b, cIdx, bIdx));
            }
          }
        }
      }
      if (curated.isEmpty) return const SizedBox.shrink();
      final pick = curated[(daySeed + _dailyQuoteOffset) % curated.length];
      quoteText = pick.$1;
      sourceLabel = pick.$2;
      targetBook = pick.$3;
      targetChapter = pick.$4;
      targetBlock = pick.$5;
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 16, 14),
      decoration: BoxDecoration(
        color: palette.scriptureBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: palette.scriptureBorder, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                fromPersonalHighlights
                    ? Icons.auto_awesome_rounded
                    : Icons.wb_sunny_outlined,
                size: 20,
                color: palette.accent,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  fromPersonalHighlights
                      ? 'Nhắc lại từ Sổ tay của bạn'
                      : 'Suy ngẫm hôm nay',
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: palette.accent,
                  ),
                ),
              ),
              InkWell(
                onTap: () => setState(() => _dailyQuoteOffset++),
                borderRadius: BorderRadius.circular(12),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.refresh_rounded,
                        size: 17,
                        color: palette.textSecondary,
                      ),
                      const SizedBox(width: 3),
                      Text(
                        'Câu khác',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: palette.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: targetBook == null
                ? null
                : () => widget.onOpenBookAt(
                      targetBook!,
                      targetChapter,
                      targetBlock,
                    ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '“$quoteText”',
                  maxLines: 4,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Lora',
                    fontFamilyFallback: const ['Literata', 'serif'],
                    fontSize: 16.5,
                    height: 1.52,
                    fontStyle: FontStyle.italic,
                    color: palette.textPrimary,
                  ),
                ),
                if (noteText != null && noteText.trim().isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    'Ghi chú: $noteText',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13.5,
                      color: palette.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text(
                  '— $sourceLabel',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: palette.textSecondary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                onPressed: widget.onOpenQuotesNotebook,
                icon: const Icon(Icons.bookmarks_outlined, size: 18),
                label: Text(
                  highlights.isEmpty
                      ? 'Sổ tay'
                      : 'Sổ tay (${highlights.length})',
                ),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(48, 38),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  side: BorderSide(color: palette.accent.withValues(alpha: 0.55)),
                  foregroundColor: palette.accent,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
