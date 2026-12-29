import 'dart:math' as math;

import 'package:church_reading_app/core/theme/app_theme.dart';
import 'package:church_reading_app/models/book.dart';
import 'package:church_reading_app/models/reader_settings.dart';
import 'package:material_ui/material_ui.dart';

class ReaderPageSlice {
  const ReaderPageSlice({
    required this.pageIndex,
    required this.blockIndices,
  });

  final int pageIndex;
  final List<int> blockIndices;
}

/// Bộ phân trang thông minh kiểu Apple Books:
/// - Chia các khối văn bản vừa khít khung đọc, không cắt nửa khối
/// - Giữ nguyên đúng đoạn văn (`blockIndex`) khi xoay màn hình, đổi cỡ chữ hoặc giãn dòng
class BookPaginator {
  BookPaginator._();

  static List<ReaderPageSlice> paginateChapter({
    required BookChapter chapter,
    required double pageWidth,
    required double pageHeight,
    required ReaderSettings settings,
  }) {
    if (chapter.blocks.isEmpty) {
      return const [ReaderPageSlice(pageIndex: 0, blockIndices: [])];
    }

    final usableWidth = (pageWidth - 44).clamp(200.0, 680.0);
    final usableHeight = (pageHeight - 88).clamp(240.0, 1400.0);
    final charsPerLine =
        (usableWidth / (settings.fontSize * 0.52)).floor().clamp(24, 95);
    final linePixelHeight = settings.fontSize * settings.lineHeight;

    final pages = <ReaderPageSlice>[];
    var currentBlocks = <int>[];
    var usedHeight = 0.0;

    for (var i = 0; i < chapter.blocks.length; i++) {
      final block = chapter.blocks[i];
      final estimatedHeight = _estimateBlockHeight(
        block: block,
        charsPerLine: charsPerLine,
        linePixelHeight: linePixelHeight,
        fontSize: settings.fontSize,
      );

      if (currentBlocks.isNotEmpty &&
          usedHeight + estimatedHeight > usableHeight) {
        pages.add(
          ReaderPageSlice(
            pageIndex: pages.length,
            blockIndices: List.unmodifiable(currentBlocks),
          ),
        );
        currentBlocks = [i];
        usedHeight = estimatedHeight;
      } else {
        currentBlocks.add(i);
        usedHeight += estimatedHeight;
      }
    }

    if (currentBlocks.isNotEmpty) {
      pages.add(
        ReaderPageSlice(
          pageIndex: pages.length,
          blockIndices: List.unmodifiable(currentBlocks),
        ),
      );
    }
    return pages;
  }

  static double _estimateBlockHeight({
    required ContentBlock block,
    required int charsPerLine,
    required double linePixelHeight,
    required double fontSize,
  }) {
    switch (block.type) {
      case ContentBlockType.divider:
        return 38;
      case ContentBlockType.image:
        return 220;
      case ContentBlockType.heading1:
        final lines = (block.text.length / (charsPerLine * 0.72)).ceil().clamp(1, 5);
        return lines * (fontSize + 5) * 1.3 + 32;
      case ContentBlockType.heading2:
      case ContentBlockType.heading3:
        final lines = (block.text.length / (charsPerLine * 0.85)).ceil().clamp(1, 4);
        return lines * (fontSize + 2) * 1.35 + 28;
      case ContentBlockType.poetry:
        final lines = block.text.split('\n').length;
        return lines * linePixelHeight + 28;
      case ContentBlockType.scriptureBox:
      case ContentBlockType.blockquote:
        final lines = (block.text.length / (charsPerLine * 0.88)).ceil().clamp(1, 20);
        return lines * linePixelHeight + 56;
      case ContentBlockType.bibliography:
      case ContentBlockType.paragraph:
        final lines = ((block.text.length + 6) / charsPerLine).ceil().clamp(1, 35);
        return lines * linePixelHeight + 16;
    }
  }

  static int findPageIndexForBlock(
    List<ReaderPageSlice> pages,
    int blockIndex,
  ) {
    for (var i = 0; i < pages.length; i++) {
      if (pages[i].blockIndices.contains(blockIndex)) {
        return i;
      }
    }
    return 0;
  }
}

/// Hiệu ứng chuyển trang mượt mà kiểu Apple Books (Page Curl 3D nhẹ kèm bóng gáy giấy
/// hoặc Trượt ngang), hỗ trợ tự động 2 trang song song khi xoay ngang iPad/màn hình rộng.
class AppleBooksPagedView extends StatefulWidget {
  const AppleBooksPagedView({
    super.key,
    required this.pageController,
    required this.pageCount,
    required this.turnStyle,
    required this.palette,
    required this.isTwoPageSpread,
    required this.pageBuilder,
    required this.onPageChanged,
    required this.onTapCenter,
    required this.onRequestPrev,
    required this.onRequestNext,
  });

  final PageController pageController;
  final int pageCount;
  final PageTurnStyle turnStyle;
  final ReadingPalette palette;
  final bool isTwoPageSpread;
  final Widget Function(BuildContext context, int logicalPageIndex) pageBuilder;
  final ValueChanged<int> onPageChanged;
  final VoidCallback onTapCenter;
  final VoidCallback onRequestPrev;
  final VoidCallback onRequestNext;

  @override
  State<AppleBooksPagedView> createState() => _AppleBooksPagedViewState();
}

class _AppleBooksPagedViewState extends State<AppleBooksPagedView> {
  double _currentPageValue = 0.0;

  @override
  void initState() {
    super.initState();
    _currentPageValue = widget.pageController.initialPage.toDouble();
    widget.pageController.addListener(_onScroll);
  }

  @override
  void didUpdateWidget(covariant AppleBooksPagedView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.pageController != widget.pageController) {
      oldWidget.pageController.removeListener(_onScroll);
      widget.pageController.addListener(_onScroll);
    }
  }

  void _onScroll() {
    if (widget.pageController.hasClients) {
      setState(() {
        _currentPageValue = widget.pageController.page ?? _currentPageValue;
      });
    }
  }

  @override
  void dispose() {
    widget.pageController.removeListener(_onScroll);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final spreadCount = widget.isTwoPageSpread
        ? (widget.pageCount / 2).ceil().clamp(1, 9999)
        : widget.pageCount.clamp(1, 9999);

    return LayoutBuilder(
      builder: (context, constraints) {
        return GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTapUp: (details) {
            final x = details.localPosition.dx;
            final w = constraints.maxWidth;
            if (x < w * 0.22) {
              widget.onRequestPrev();
            } else if (x > w * 0.78) {
              widget.onRequestNext();
            } else {
              widget.onTapCenter();
            }
          },
          child: PageView.builder(
            controller: widget.pageController,
            physics: const BouncingScrollPhysics(),
            itemCount: spreadCount,
            onPageChanged: (idx) {
              final logical = widget.isTwoPageSpread ? idx * 2 : idx;
              widget.onPageChanged(logical);
            },
            itemBuilder: (context, spreadIdx) {
              final child = widget.isTwoPageSpread
                  ? _buildTwoPageSpread(context, spreadIdx)
                  : widget.pageBuilder(context, spreadIdx);

              if (widget.turnStyle != PageTurnStyle.curl) {
                return child;
              }

              // Apple Books Page Curl 3D transform + page-edge shadow
              final delta = spreadIdx - _currentPageValue;
              if (delta.abs() > 1.2) return child;

              final angle = (delta.clamp(-1.0, 1.0)) * (math.pi / 7.5);
              final shadowOpacity = (delta.abs() * 0.28).clamp(0.0, 0.28);

              return Transform(
                alignment: delta >= 0 ? Alignment.centerLeft : Alignment.centerRight,
                transform: Matrix4.identity()
                  ..setEntry(3, 2, 0.00085)
                  ..rotateY(angle),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    child,
                    if (shadowOpacity > 0.01)
                      IgnorePointer(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: delta >= 0
                                  ? Alignment.centerLeft
                                  : Alignment.centerRight,
                              end: delta >= 0
                                  ? Alignment.centerRight
                                  : Alignment.centerLeft,
                              colors: [
                                Colors.black.withValues(alpha: shadowOpacity),
                                Colors.transparent,
                              ],
                              stops: const [0.0, 0.35],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildTwoPageSpread(BuildContext context, int spreadIdx) {
    final leftIdx = spreadIdx * 2;
    final rightIdx = leftIdx + 1;
    final palette = widget.palette;

    return Row(
      children: [
        Expanded(
          child: widget.pageBuilder(context, leftIdx),
        ),
        // Rãnh gáy sách tinh tế ở giữa (Apple Books iPad 2-page spread)
        Container(
          width: 24,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Colors.transparent,
                palette.spineShadow,
                palette.divider.withValues(alpha: 0.7),
                palette.spineShadow,
                Colors.transparent,
              ],
              stops: const [0.0, 0.38, 0.5, 0.62, 1.0],
            ),
          ),
        ),
        Expanded(
          child: rightIdx < widget.pageCount
              ? widget.pageBuilder(context, rightIdx)
              : Container(color: palette.background),
        ),
      ],
    );
  }
}
