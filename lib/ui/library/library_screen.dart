import 'package:church_reading_app/core/theme/app_theme.dart';
import 'package:church_reading_app/models/book.dart';
import 'package:church_reading_app/services/book_parser_service.dart';
import 'package:church_reading_app/services/lazibook_audio_controller.dart';
import 'package:church_reading_app/services/library_repository.dart';
import 'package:church_reading_app/ui/library/book_cover_widget.dart';
import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({
    super.key,
    required this.library,
    required this.audio,
    required this.palette,
    required this.onOpenBook,
    required this.onListenBook,
    required this.onOpenSettings,
  });

  final LibraryRepository library;
  final LaziBookAudioController audio;
  final ReadingPalette palette;
  final void Function(Book book) onOpenBook;
  final void Function(Book book) onListenBook;
  final VoidCallback onOpenSettings;

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  String _searchQuery = '';
  bool _isImporting = false;
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _handleImportBook() async {
    setState(() => _isImporting = true);
    try {
      final files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['epub', 'pdf', 'docx', 'md', 'txt'],
      );
      if (files.isEmpty) return;

      final picked = files.first;
      final bytes = await picked.readAsBytes();
      if (bytes.isEmpty) {
        if (mounted) {
          _showSnack('Không thể đọc dữ liệu tệp đã chọn. Vui lòng thử lại.');
        }
        return;
      }

      final imported = await widget.library.importBookBytes(
        bytes: bytes,
        fileName: picked.name,
        savedLocalPath: picked.path,
      );
      if (!mounted) return;
      _showSnack('Đã thêm "${imported.title}" vào thư viện ngoại tuyến.');
      widget.onOpenBook(imported);
    } on BookImportException catch (e) {
      if (mounted) _showSnack(e.message);
    } catch (_) {
      if (mounted) {
        _showSnack('Có lỗi khi nhập sách. Vui lòng kiểm tra lại định dạng tệp.');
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
        title: const Text('Thư viện'),
        actions: [
          IconButton(
            tooltip: 'Cá nhân & Cài đặt',
            onPressed: widget.onOpenSettings,
            icon: const Icon(Icons.account_circle_outlined),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: FilledButton.icon(
              onPressed: _isImporting ? null : _handleImportBook,
              icon: _isImporting
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.add_rounded, size: 20),
              label: const Text('Nhập sách'),
              style: FilledButton.styleFrom(
                minimumSize: const Size(48, 40),
                padding: const EdgeInsets.symmetric(horizontal: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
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
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              child: TextField(
                controller: _searchController,
                onChanged: (v) => setState(() => _searchQuery = v),
                style: TextStyle(color: palette.textPrimary),
                decoration: InputDecoration(
                  hintText: 'Tìm tên sách, tác giả hoặc chủ đề...',
                  hintStyle: TextStyle(color: palette.textSecondary),
                  prefixIcon: Icon(Icons.search_rounded, color: palette.textSecondary),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _searchQuery = '');
                          },
                        )
                      : null,
                  filled: true,
                  fillColor: palette.surface,
                  contentPadding: const EdgeInsets.symmetric(vertical: 12),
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
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
              child: Row(
                children: [
                  Text(
                    'Kệ sách của bạn (${filtered.length})',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const Spacer(),
                  Text(
                    'EPUB • PDF • DOCX • TXT',
                    style: TextStyle(
                      fontSize: 12,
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
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 110),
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
                    mainAxisSpacing: 20,
                    crossAxisSpacing: 16,
                    childAspectRatio: 0.56,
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
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: palette.elevatedSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: palette.divider),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 106,
            height: 154,
            child: BookCoverWidget(book: book, palette: palette),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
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
                      fontSize: 12,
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
                        fontSize: 18,
                        height: 1.25,
                      ),
                ),
                const SizedBox(height: 4),
                Text(
                  book.author,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: palette.textSecondary, fontSize: 13),
                ),
                if (chapterTitle.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    chapterTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: palette.textSecondary,
                      fontSize: 12,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: (progress?.overallProgress ?? 0.05).clamp(0.02, 1.0),
                    minHeight: 5,
                    backgroundColor: palette.divider,
                    color: palette.accent,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Đã đọc $pct%',
                  style: TextStyle(
                    fontSize: 12,
                    color: palette.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilledButton.icon(
                      onPressed: () => widget.onOpenBook(book),
                      icon: const Icon(Icons.menu_book_rounded, size: 18),
                      label: const Text('Đọc tiếp'),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(48, 42),
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => widget.onListenBook(book),
                      icon: const Icon(Icons.headphones_rounded, size: 18),
                      label: const Text('Nghe sách'),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(48, 42),
                        padding: const EdgeInsets.symmetric(horizontal: 14),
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
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: palette.divider),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 48,
            height: 48,
            child: Stack(
              fit: StackFit.expand,
              children: [
                CircularProgressIndicator(
                  value: progress.clamp(0.04, 1.0),
                  strokeWidth: 5,
                  backgroundColor: palette.divider,
                  color: palette.accent,
                ),
                Center(
                  child: Text(
                    '${(progress * 100).round()}%',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: palette.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Mục tiêu đọc & nghe hôm nay',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: palette.textPrimary,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '$doneMinutes / $goalMinutes phút • Chuỗi $streakDays ngày liên tiếp',
                  style: TextStyle(
                    color: palette.textSecondary,
                    fontSize: 13,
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
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  book.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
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
                    size: 18,
                    color: palette.textSecondary,
                  ),
                  visualDensity: VisualDensity.compact,
                ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            book.author,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 12, color: palette.textSecondary),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: isCurrent ? palette.accentSoft : palette.surface,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  isCurrent ? 'Đang đọc • $pct%' : '${book.sourceFormat} • $pct%',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: isCurrent ? palette.accent : palette.textSecondary,
                  ),
                ),
              ),
              const Spacer(),
              InkWell(
                onTap: () => widget.onListenBook(book),
                borderRadius: BorderRadius.circular(20),
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: Icon(
                    Icons.headphones_rounded,
                    size: 18,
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
}
