import 'package:church_reading_app/core/theme/app_theme.dart';
import 'package:church_reading_app/models/annotation.dart';
import 'package:church_reading_app/models/book.dart';
import 'package:material_ui/material_ui.dart';

/// Ngăn Mục lục đa cấp + Đánh dấu trang + Tô sáng & Ghi chú theo bố cục Apple Books.
class TocDrawerSheet extends StatelessWidget {
  const TocDrawerSheet({
    super.key,
    required this.book,
    required this.currentChapterIndex,
    required this.palette,
    required this.bookmarks,
    required this.highlights,
    required this.onJumpTo,
    required this.onDeleteHighlight,
  });

  final Book book;
  final int currentChapterIndex;
  final ReadingPalette palette;
  final List<BookBookmark> bookmarks;
  final List<TextHighlight> highlights;
  final void Function(int chapterIndex, int blockIndex) onJumpTo;
  final ValueChanged<String> onDeleteHighlight;

  @override
  Widget build(BuildContext context) {
    final bookBookmarks = bookmarks.where((b) => b.bookId == book.id).toList();
    final bookHighlights =
        highlights.where((h) => h.bookId == book.id).toList();

    return DefaultTabController(
      length: 3,
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.82,
        child: Material(
          color: palette.elevatedSurface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          clipBehavior: Clip.antiAlias,
          child: SafeArea(
          top: false,
          child: Column(
            children: [
              const SizedBox(height: 10),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: palette.divider,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 12, 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            book.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 19,
                              color: palette.textPrimary,
                            ),
                          ),
                          Text(
                            book.author,
                            style: TextStyle(
                              fontSize: 14.5,
                              color: palette.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: Icon(
                        Icons.close_rounded,
                        size: 26,
                        color: palette.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              TabBar(
                labelColor: palette.accent,
                unselectedLabelColor: palette.textSecondary,
                indicatorColor: palette.accent,
                tabs: [
                  const Tab(text: 'Mục lục'),
                  Tab(text: 'Đánh dấu (${bookBookmarks.length})'),
                  Tab(text: 'Tô sáng (${bookHighlights.length})'),
                ],
              ),
              Expanded(
                child: TabBarView(
                  children: [
                    // 1. Multi-level TOC
                    ListView(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      children: _buildTocNodes(context, book.toc),
                    ),
                    // 2. Bookmarks
                    bookBookmarks.isEmpty
                        ? _emptyState('Chưa có dấu trang nào trong cuốn này.')
                        : ListView.separated(
                            padding: const EdgeInsets.all(16),
                            itemCount: bookBookmarks.length,
                            separatorBuilder: (_, _) =>
                                Divider(color: palette.divider),
                            itemBuilder: (ctx, i) {
                              final bm = bookBookmarks[i];
                              return ListTile(
                                leading: Icon(
                                  Icons.bookmark_rounded,
                                  color: palette.accent,
                                ),
                                title: Text(
                                  bm.chapterTitle,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    color: palette.textPrimary,
                                  ),
                                ),
                                subtitle: Text(
                                  bm.excerpt,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(color: palette.textSecondary),
                                ),
                                onTap: () {
                                  Navigator.pop(ctx);
                                  onJumpTo(bm.chapterIndex, bm.blockIndex);
                                },
                              );
                            },
                          ),
                    // 3. Highlights & Notes
                    bookHighlights.isEmpty
                        ? _emptyState(
                            'Nhấn giữ vào đoạn văn khi đọc để tô sáng hoặc viết ghi chú.',
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.all(16),
                            itemCount: bookHighlights.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 12),
                            itemBuilder: (ctx, i) {
                              final hl = bookHighlights[i];
                              return InkWell(
                                onTap: () {
                                  Navigator.pop(ctx);
                                  onJumpTo(hl.chapterIndex, hl.blockIndex);
                                },
                                borderRadius: BorderRadius.circular(14),
                                child: Container(
                                  padding: const EdgeInsets.all(14),
                                  decoration: BoxDecoration(
                                    color: palette.surface,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border(
                                      left: BorderSide(
                                        color: hl.color.solidDotColor(),
                                        width: 4,
                                      ),
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              '“${hl.selectedText}”',
                                              maxLines: 3,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                color: palette.textPrimary,
                                                fontStyle: FontStyle.italic,
                                              ),
                                            ),
                                          ),
                                          IconButton(
                                            onPressed: () =>
                                                onDeleteHighlight(hl.id),
                                            icon: Icon(
                                              Icons.delete_outline_rounded,
                                              size: 18,
                                              color: palette.textSecondary,
                                            ),
                                          ),
                                        ],
                                      ),
                                      if (hl.note != null &&
                                          hl.note!.trim().isNotEmpty) ...[
                                        const SizedBox(height: 6),
                                        Text(
                                          'Ghi chú: ${hl.note!}',
                                          style: TextStyle(
                                            color: palette.accent,
                                            fontSize: 13,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                  ],
                ),
              ),
            ],
          ),
        ),
        ),
      ),
    );
  }

  List<Widget> _buildTocNodes(BuildContext context, List<TocEntry> entries) {
    final widgets = <Widget>[];
    for (final entry in entries) {
      final isCurrent = entry.chapterIndex == currentChapterIndex &&
          entry.level <= 1;
      widgets.add(
        ListTile(
          contentPadding: EdgeInsets.only(
            left: 20.0 + entry.level * 20.0,
            right: 20,
          ),
          title: Text(
            entry.title,
            style: TextStyle(
              color: isCurrent ? palette.accent : palette.textPrimary,
              fontWeight: entry.level == 0 || isCurrent
                  ? FontWeight.w700
                  : FontWeight.w500,
              fontSize: entry.level == 0 ? 15 : 14,
            ),
          ),
          trailing: isCurrent
              ? Icon(Icons.play_arrow_rounded, color: palette.accent, size: 20)
              : null,
          onTap: () {
            Navigator.pop(context);
            onJumpTo(entry.chapterIndex, entry.blockIndex);
          },
        ),
      );
      if (entry.children.isNotEmpty) {
        widgets.addAll(_buildTocNodes(context, entry.children));
      }
    }
    return widgets;
  }

  Widget _emptyState(String msg) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Text(
          msg,
          textAlign: TextAlign.center,
          style: TextStyle(color: palette.textSecondary),
        ),
      ),
    );
  }
}
