import 'package:church_reading_app/core/theme/app_theme.dart';
import 'package:church_reading_app/models/annotation.dart';
import 'package:church_reading_app/models/book.dart';
import 'package:church_reading_app/models/community_models.dart';
import 'package:church_reading_app/services/community_repository.dart';
import 'package:church_reading_app/services/library_repository.dart';
import 'package:church_reading_app/ui/reader/quote_card_sheet.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Sổ tay trích dẫn chung toàn thư viện — kho báu suy ngẫm cá nhân (100% Offline):
/// - Tổng hợp mọi câu tô sáng & ghi chú từ tất cả các cuốn sách và câu Kinh Thánh đã lưu
/// - Tìm kiếm tức thì, lọc theo màu tô sáng hoặc lọc theo từng cuốn sách
/// - Chạm để mở thẳng đúng trang sách gốc, sửa ghi chú hoặc tạo thẻ trích dẫn chia sẻ vào Cộng đồng
class QuotesNotebookScreen extends StatefulWidget {
  const QuotesNotebookScreen({
    super.key,
    required this.library,
    required this.community,
    required this.palette,
    required this.onJumpToBookPosition,
  });

  final LibraryRepository library;
  final CommunityRepository community;
  final ReadingPalette palette;
  final void Function(Book book, int chapterIndex, int blockIndex)
      onJumpToBookPosition;

  @override
  State<QuotesNotebookScreen> createState() => _QuotesNotebookScreenState();
}

class _QuotesNotebookScreenState extends State<QuotesNotebookScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';
  HighlightColor? _selectedColor;
  String? _selectedBookId;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Book? _findBook(String bookId) {
    for (final b in widget.library.books) {
      if (b.id == bookId) return b;
    }
    return null;
  }

  Future<void> _editNote(TextHighlight item) async {
    final ctrl = TextEditingController(text: item.note ?? '');
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: widget.palette.elevatedSurface,
        title: const Text('Ghi chú suy ngẫm'),
        content: TextField(
          controller: ctrl,
          maxLines: 4,
          autofocus: true,
          style: TextStyle(fontSize: 16, color: widget.palette.textPrimary),
          decoration: const InputDecoration(
            hintText: 'Viết điều Chúa nhắc nhở hoặc điều bạn tâm đắc...',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Lưu ghi chú'),
          ),
        ],
      ),
    );
    if (saved == true) {
      final text = ctrl.text.trim();
      await widget.library.updateHighlightNote(item.id, text.isEmpty ? null : text);
    }
    ctrl.dispose();
  }

  void _openQuoteCard(TextHighlight item, Book book, String chapterTitle) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => QuoteCardSheet(
        quoteText: item.selectedText,
        book: book,
        chapterTitle: chapterTitle,
        palette: widget.palette,
        onShareToDiscussion: () async {
          await widget.community.addDiscussion(
            DiscussionPost(
              id: 'disc_${DateTime.now().millisecondsSinceEpoch}',
              authorName: 'Thành viên Thiên Thư',
              bookReference: '${book.title} • $chapterTitle',
              title: 'Trích dẫn tâm đắc từ ${book.title}',
              content:
                  '“${item.selectedText}”${item.note != null && item.note!.isNotEmpty ? '\n\nSuy ngẫm: ${item.note}' : ''}',
              createdAtIso: DateTime.now().toIso8601String(),
            ),
          );
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Đã chia sẻ trích dẫn vào mục Thảo luận Cộng đồng.'),
              ),
            );
          }
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = widget.palette;
    final allHighlights = widget.library.highlights;
    final booksWithHighlights = <Book>[];
    final seenBookIds = <String>{};
    for (final h in allHighlights) {
      if (seenBookIds.add(h.bookId)) {
        final b = _findBook(h.bookId);
        if (b != null) booksWithHighlights.add(b);
      }
    }

    final filtered = allHighlights.where((h) {
      if (_selectedColor != null && h.color != _selectedColor) return false;
      if (_selectedBookId != null && h.bookId != _selectedBookId) return false;
      if (_query.trim().isNotEmpty) {
        final q = _query.trim().toLowerCase();
        final bookTitle = _findBook(h.bookId)?.title.toLowerCase() ?? '';
        final hitText = h.selectedText.toLowerCase().contains(q);
        final hitNote = (h.note ?? '').toLowerCase().contains(q);
        final hitBook = bookTitle.contains(q);
        if (!hitText && !hitNote && !hitBook) return false;
      }
      return true;
    }).toList();

    return Scaffold(
      backgroundColor: palette.background,
      appBar: AppBar(
        title: Text('Sổ tay trích dẫn (${allHighlights.length})'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
            child: TextField(
              controller: _searchCtrl,
              onChanged: (v) => setState(() => _query = v),
              style: TextStyle(color: palette.textPrimary, fontSize: 16),
              decoration: InputDecoration(
                hintText: 'Tìm trong trích dẫn, ghi chú hoặc tên sách...',
                prefixIcon:
                    Icon(Icons.search_rounded, color: palette.textSecondary),
                suffixIcon: _query.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() => _query = '');
                        },
                      )
                    : null,
                filled: true,
                fillColor: palette.surface,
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

          // Bộ lọc màu tô sáng
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                ChoiceChip(
                  label: const Text('Tất cả màu'),
                  selected: _selectedColor == null,
                  selectedColor: palette.accentSoft,
                  onSelected: (_) => setState(() => _selectedColor = null),
                ),
                const SizedBox(width: 8),
                ...HighlightColor.values.map(
                  (c) => Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      avatar: CircleAvatar(
                        radius: 6,
                        backgroundColor: c.solidDotColor(),
                      ),
                      label: Text(c.label),
                      selected: _selectedColor == c,
                      selectedColor: palette.accentSoft,
                      onSelected: (_) => setState(
                        () => _selectedColor = _selectedColor == c ? null : c,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Bộ lọc theo cuốn sách (khi có từ 2 cuốn có trích dẫn trở lên)
          if (booksWithHighlights.length > 1)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: SizedBox(
                height: 42,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: [
                    ChoiceChip(
                      label: const Text('Mọi cuốn sách'),
                      selected: _selectedBookId == null,
                      selectedColor: palette.accentSoft,
                      onSelected: (_) => setState(() => _selectedBookId = null),
                    ),
                    const SizedBox(width: 8),
                    ...booksWithHighlights.map(
                      (b) => Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(b.title),
                          selected: _selectedBookId == b.id,
                          selectedColor: palette.accentSoft,
                          onSelected: (_) => setState(
                            () => _selectedBookId =
                                _selectedBookId == b.id ? null : b.id,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

          const SizedBox(height: 10),

          Expanded(
            child: filtered.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.auto_awesome_outlined,
                            size: 46,
                            color: palette.accent.withValues(alpha: 0.7),
                          ),
                          const SizedBox(height: 14),
                          Text(
                            allHighlights.isEmpty
                                ? 'Sổ tay trích dẫn đang chờ câu đầu tiên'
                                : 'Không tìm thấy trích dẫn phù hợp',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: palette.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            allHighlights.isEmpty
                                ? 'Khi đang đọc sách, hãy nhấn giữ vào đoạn văn hay để tô sáng, viết ghi chú hoặc chạm vào câu Kinh Thánh rồi bấm "Lưu sổ tay".'
                                : 'Hãy thử từ khóa khác hoặc bỏ bộ lọc màu/sách ở phía trên.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 15,
                              height: 1.5,
                              color: palette.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 36),
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (ctx, idx) {
                      final item = filtered[idx];
                      final book = _findBook(item.bookId);
                      final chapterTitle = (book != null &&
                              item.chapterIndex >= 0 &&
                              item.chapterIndex < book.chapters.length)
                          ? book.chapters[item.chapterIndex].title
                          : 'Chương ${item.chapterIndex + 1}';

                      return Card(
                        child: Container(
                          decoration: BoxDecoration(
                            border: Border(
                              left: BorderSide(
                                color: item.color.solidDotColor(),
                                width: 4.5,
                              ),
                            ),
                            borderRadius: BorderRadius.circular(18),
                          ),
                          padding: const EdgeInsets.fromLTRB(16, 14, 14, 10),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      book != null
                                          ? '${book.title} • $chapterTitle'
                                          : chapterTitle,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w700,
                                        color: palette.accent,
                                      ),
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'Xóa trích dẫn',
                                    onPressed: () =>
                                        widget.library.removeHighlight(item.id),
                                    icon: Icon(
                                      Icons.delete_outline_rounded,
                                      size: 20,
                                      color: palette.textSecondary,
                                    ),
                                    visualDensity: VisualDensity.compact,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              InkWell(
                                borderRadius: BorderRadius.circular(10),
                                onTap: book == null
                                    ? null
                                    : () {
                                        Navigator.pop(context);
                                        widget.onJumpToBookPosition(
                                          book,
                                          item.chapterIndex,
                                          item.blockIndex,
                                        );
                                      },
                                child: Text(
                                  '“${item.selectedText}”',
                                  style: TextStyle(
                                    fontFamily: 'Lora',
                                    fontFamilyFallback: const ['Literata', 'serif'],
                                    fontSize: 17,
                                    height: 1.55,
                                    fontStyle: FontStyle.italic,
                                    color: palette.textPrimary,
                                  ),
                                ),
                              ),
                              if (item.note != null &&
                                  item.note!.trim().isNotEmpty) ...[
                                const SizedBox(height: 10),
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(11),
                                  decoration: BoxDecoration(
                                    color: palette.surface,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    item.note!,
                                    style: TextStyle(
                                      fontSize: 14.5,
                                      height: 1.45,
                                      color: palette.textSecondary,
                                    ),
                                  ),
                                ),
                              ],
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 4,
                                runSpacing: 4,
                                children: [
                                  if (book != null)
                                    TextButton.icon(
                                      onPressed: () {
                                        Navigator.pop(context);
                                        widget.onJumpToBookPosition(
                                          book,
                                          item.chapterIndex,
                                          item.blockIndex,
                                        );
                                      },
                                      icon: const Icon(
                                          Icons.menu_book_rounded,
                                          size: 18),
                                      label: const Text('Mở trang'),
                                    ),
                                  TextButton.icon(
                                    onPressed: () => _editNote(item),
                                    icon: const Icon(Icons.edit_note_rounded,
                                        size: 19),
                                    label: const Text('Ghi chú'),
                                  ),
                                  if (book != null)
                                    TextButton.icon(
                                      onPressed: () => _openQuoteCard(
                                          item, book, chapterTitle),
                                      icon: const Icon(Icons.share_outlined,
                                          size: 18),
                                      label: const Text('Thẻ chia sẻ'),
                                    ),
                                  TextButton.icon(
                                    onPressed: () async {
                                      await Clipboard.setData(
                                        ClipboardData(
                                          text:
                                              '“${item.selectedText}” — ${book?.title ?? 'Thiên Thư'}',
                                        ),
                                      );
                                      if (context.mounted) {
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          const SnackBar(
                                            content: Text(
                                                'Đã sao chép trích dẫn.'),
                                          ),
                                        );
                                      }
                                    },
                                    icon: const Icon(Icons.copy_rounded,
                                        size: 17),
                                    label: const Text('Chép'),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
