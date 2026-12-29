import 'dart:math' as math;

import 'package:church_reading_app/core/theme/app_theme.dart';
import 'package:church_reading_app/models/book.dart';
import 'package:church_reading_app/models/reader_settings.dart';
import 'package:material_ui/material_ui.dart';

/// Một đoạn (hoặc lát cắt của đoạn văn dài) nằm gọn trong đúng 1 trang màn hình.
class PageBlockFragment {
  const PageBlockFragment({
    required this.blockIndex,
    this.startChar = 0,
    this.endChar,
    this.isContinuation = false,
  });

  final int blockIndex;
  final int startChar;
  final int? endChar;
  final bool isContinuation;
}

class ReaderPageSlice {
  const ReaderPageSlice({
    required this.pageIndex,
    required this.fragments,
  });

  final int pageIndex;
  final List<PageBlockFragment> fragments;

  List<int> get blockIndices => [
        for (final f in fragments) f.blockIndex,
      ];
}

/// Bộ phân trang chính xác từng pixel kiểu Apple Books (dùng TextPainter thực tế):
/// - Đo đúng chiều cao từng dòng chữ theo kích thước màn hình, cỡ chữ, giãn dòng và tỉ lệ chữ hệ thống
/// - Chia gọn vừa khít 1 trang màn hình duy nhất (không bao giờ cuộn dọc tràn trang hay cắt nửa dòng)
/// - Tự động tách mượt đoạn văn dài qua trang kế tiếp theo đúng ranh giới dòng/từ
/// - Giữ nguyên đúng đoạn văn (`blockIndex`) khi xoay màn hình, đổi cỡ chữ hoặc giãn dòng
class BookPaginator {
  BookPaginator._();

  static List<ReaderPageSlice> paginateChapter({
    required BookChapter chapter,
    required double pageWidth,
    required double pageHeight,
    required ReaderSettings settings,
    TextScaler textScaler = TextScaler.noScaling,
  }) {
    if (chapter.blocks.isEmpty) {
      return const [ReaderPageSlice(pageIndex: 0, fragments: [])];
    }

    // Khớp chính xác padding của _buildSinglePage:
    // ConstrainedBox(maxWidth: 680) + Padding(horizontal: 22*2 = 44, top: 10, bottom: 8) + Footer(26)
    final columnWidth = math.min(pageWidth, 680.0);
    final usableWidth = (columnWidth - 44.0).clamp(180.0, 636.0);
    final usableHeight = (pageHeight - 54.0).clamp(180.0, 2200.0);

    final pages = <ReaderPageSlice>[];
    var currentFragments = <PageBlockFragment>[];
    var usedHeight = 0.0;

    void commitPage() {
      if (currentFragments.isEmpty) return;
      pages.add(
        ReaderPageSlice(
          pageIndex: pages.length,
          fragments: List.unmodifiable(currentFragments),
        ),
      );
      currentFragments = <PageBlockFragment>[];
      usedHeight = 0.0;
    }

    for (var i = 0; i < chapter.blocks.length; i++) {
      final block = chapter.blocks[i];

      if (block.type == ContentBlockType.divider) {
        const h = 38.0;
        if (currentFragments.isNotEmpty && usedHeight + h > usableHeight) {
          commitPage();
        }
        currentFragments.add(PageBlockFragment(blockIndex: i));
        usedHeight += h;
        continue;
      }

      if (block.type == ContentBlockType.image) {
        final h = math.min(usableHeight * 0.56, 260.0) + 28.0;
        if (currentFragments.isNotEmpty && usedHeight + h > usableHeight) {
          commitPage();
        }
        currentFragments.add(PageBlockFragment(blockIndex: i));
        usedHeight += h;
        continue;
      }

      // Đo chính xác chiều cao khối chữ bằng TextPainter
      final fullMetrics = _measureBlock(
        block: block,
        text: block.text,
        usableWidth: usableWidth,
        settings: settings,
        textScaler: textScaler,
        isContinuation: false,
      );

      // Tránh để tiêu đề nằm lẻ loi cuối trang không còn chỗ cho 2 dòng văn bản bên dưới
      final isHeading = block.type == ContentBlockType.heading1 ||
          block.type == ContentBlockType.heading2 ||
          block.type == ContentBlockType.heading3;
      final minTrailSpace =
          isHeading ? (settings.fontSize * settings.lineHeight * 2.2) : 0.0;

      if (usedHeight + fullMetrics.totalHeight + minTrailSpace <= usableHeight) {
        currentFragments.add(PageBlockFragment(blockIndex: i));
        usedHeight += fullMetrics.totalHeight;
        continue;
      }

      // Khối ngắn không chia nhỏ (heading, bibliography, hoặc khối vừa gọn trên trang mới)
      final canSplit = block.type == ContentBlockType.paragraph ||
          block.type == ContentBlockType.blockquote ||
          block.type == ContentBlockType.scriptureBox ||
          block.type == ContentBlockType.poetry;

      if (!canSplit) {
        if (currentFragments.isNotEmpty) {
          commitPage();
        }
        currentFragments.add(PageBlockFragment(blockIndex: i));
        usedHeight += fullMetrics.totalHeight;
        continue;
      }

      // Với đoạn văn/trích dẫn dài hơn khoảng trống còn lại:
      // - Nếu là blockquote/scriptureBox/poetry vừa trọn trong 1 trang mới -> đưa nguyên khối sang trang mới cho đẹp.
      // - Nếu là paragraph hoặc khối lớn hơn cả 1 trang -> tách mượt theo từng dòng vừa khít màn hình!
      if (block.type != ContentBlockType.paragraph &&
          fullMetrics.totalHeight <= usableHeight) {
        if (currentFragments.isNotEmpty) {
          commitPage();
        }
        currentFragments.add(PageBlockFragment(blockIndex: i));
        usedHeight += fullMetrics.totalHeight;
        continue;
      }

      var cursor = 0;
      var continuation = false;
      final fullText = block.text;
      var guard = 0;

      while (cursor < fullText.length && guard < 40) {
        guard++;
        final remainingHeight = usableHeight - usedHeight;
        final spec = _blockLayoutSpec(block, settings, continuation);
        final linePx = (spec.style.fontSize ?? settings.fontSize) *
            (spec.style.height ?? settings.lineHeight) *
            textScaler.scale(1.0);
        final minNeeded = spec.verticalChrome + linePx * 1.6;

        if (currentFragments.isNotEmpty && remainingHeight < minNeeded) {
          commitPage();
          continue;
        }

        final budgetForText =
            math.max(linePx * 1.2, (usableHeight - usedHeight) - spec.verticalChrome);
        final subText = fullText.substring(cursor);
        final indentPrefix = spec.indent ? '\u2003\u2003' : '';
        final displayText = '$indentPrefix$subText';

        final tp = TextPainter(
          text: TextSpan(text: displayText, style: spec.style),
          textDirection: TextDirection.ltr,
          textScaler: textScaler,
        )..layout(maxWidth: math.max(120.0, usableWidth - spec.horizontalChrome));

        if (tp.height <= budgetForText) {
          currentFragments.add(
            PageBlockFragment(
              blockIndex: i,
              startChar: cursor,
              endChar: continuation ? fullText.length : null,
              isContinuation: continuation,
            ),
          );
          usedHeight += tp.height + spec.verticalChrome;
          break;
        }

        // Tìm đúng dòng cuối cùng nằm trọn trong budgetForText (không bao giờ cắt nửa dòng)
        final lines = tp.computeLineMetrics();
        var fitHeight = 0.0;
        var fitLines = 0;
        for (final lm in lines) {
          if (fitHeight + lm.height <= budgetForText + 0.5) {
            fitHeight += lm.height;
            fitLines++;
          } else {
            break;
          }
        }

        if (fitLines <= 0) {
          if (currentFragments.isNotEmpty) {
            commitPage();
            continue;
          }
          fitLines = 1;
          fitHeight = lines.isNotEmpty ? lines.first.height : linePx;
        }

        // Lấy vị trí ký tự cuối cùng của dòng vừa khít
        final probeY = math.max(1.0, fitHeight - (linePx * 0.35));
        final pos = tp.getPositionForOffset(
          Offset(math.max(120.0, usableWidth - spec.horizontalChrome), probeY),
        );
        var takeRaw = pos.offset - indentPrefix.length;
        if (takeRaw <= 0) {
          takeRaw = math.min(subText.length, 32);
        }
        if (takeRaw > subText.length) {
          takeRaw = subText.length;
        }

        // Lùi nhẹ về khoảng trắng gần nhất để không bao giờ cắt đôi một từ tiếng Việt
        var cutOffset = cursor + takeRaw;
        if (cutOffset < fullText.length) {
          final lastSpace = fullText.lastIndexOf(' ', cutOffset);
          if (lastSpace > cursor + 8) {
            cutOffset = lastSpace;
          }
        }

        if (cutOffset <= cursor) {
          cutOffset = math.min(fullText.length, cursor + math.max(1, takeRaw));
        }

        currentFragments.add(
          PageBlockFragment(
            blockIndex: i,
            startChar: cursor,
            endChar: cutOffset,
            isContinuation: continuation,
          ),
        );
        commitPage();

        // Bỏ khoảng trắng thừa đầu trang kế tiếp
        cursor = cutOffset;
        while (cursor < fullText.length && fullText[cursor] == ' ') {
          cursor++;
        }
        continuation = true;
      }
    }

    commitPage();
    if (pages.isEmpty) {
      return const [ReaderPageSlice(pageIndex: 0, fragments: [])];
    }
    return pages;
  }

  static _BlockLayoutSpec _blockLayoutSpec(
    ContentBlock block,
    ReaderSettings settings,
    bool isContinuation,
  ) {
    TextStyle base({
      double sizeDelta = 0,
      FontWeight weight = FontWeight.w400,
      FontStyle fontStyle = FontStyle.normal,
      double? heightOverride,
    }) {
      return TextStyle(
        fontFamily: settings.fontFamily.fontFamilyName,
        fontFamilyFallback: settings.fontFamily.fallbackFonts,
        fontSize: (settings.fontSize + sizeDelta).clamp(13.0, 36.0),
        height: heightOverride ?? settings.lineHeight,
        fontWeight: weight,
        fontStyle: fontStyle,
      );
    }

    switch (block.type) {
      case ContentBlockType.heading1:
        return _BlockLayoutSpec(
          style: base(sizeDelta: 5, weight: FontWeight.w700, heightOverride: 1.3),
          horizontalChrome: 0,
          verticalChrome: 30,
          indent: false,
        );
      case ContentBlockType.heading2:
        return _BlockLayoutSpec(
          style: base(sizeDelta: 2.5, weight: FontWeight.w700, heightOverride: 1.35),
          horizontalChrome: 0,
          verticalChrome: 30,
          indent: false,
        );
      case ContentBlockType.heading3:
        return _BlockLayoutSpec(
          style: base(sizeDelta: 1, weight: FontWeight.w600),
          horizontalChrome: 0,
          verticalChrome: 24,
          indent: false,
        );
      case ContentBlockType.scriptureBox:
        final hasRef = block.reference != null && block.reference!.isNotEmpty;
        return _BlockLayoutSpec(
          style: base(sizeDelta: -0.5, fontStyle: FontStyle.italic),
          horizontalChrome: 38,
          verticalChrome: 58 + (hasRef ? 32 : 0),
          indent: false,
        );
      case ContentBlockType.blockquote:
        return _BlockLayoutSpec(
          style: base(sizeDelta: -0.5, fontStyle: FontStyle.italic),
          horizontalChrome: 34,
          verticalChrome: 46,
          indent: false,
        );
      case ContentBlockType.poetry:
        return _BlockLayoutSpec(
          style: base(sizeDelta: -0.5, fontStyle: FontStyle.italic),
          horizontalChrome: 32,
          verticalChrome: 26,
          indent: false,
        );
      case ContentBlockType.bibliography:
        return _BlockLayoutSpec(
          style: base(sizeDelta: -2),
          horizontalChrome: 20,
          verticalChrome: 14,
          indent: false,
        );
      case ContentBlockType.paragraph:
      case ContentBlockType.divider:
      case ContentBlockType.image:
        return _BlockLayoutSpec(
          style: base(),
          horizontalChrome: 0,
          verticalChrome: 14,
          indent: block.indentFirstLine && !block.centered && !isContinuation,
        );
    }
  }

  static _MeasuredBlock _measureBlock({
    required ContentBlock block,
    required String text,
    required double usableWidth,
    required ReaderSettings settings,
    required TextScaler textScaler,
    required bool isContinuation,
  }) {
    final spec = _blockLayoutSpec(block, settings, isContinuation);
    final indentPrefix = spec.indent ? '\u2003\u2003' : '';
    final tp = TextPainter(
      text: TextSpan(text: '$indentPrefix$text', style: spec.style),
      textDirection: TextDirection.ltr,
      textScaler: textScaler,
    )..layout(maxWidth: math.max(120.0, usableWidth - spec.horizontalChrome));
    return _MeasuredBlock(
      textHeight: tp.height,
      totalHeight: tp.height + spec.verticalChrome + 2.0,
    );
  }

  static int findPageIndexForBlock(
    List<ReaderPageSlice> pages,
    int blockIndex,
  ) {
    for (var i = 0; i < pages.length; i++) {
      if (pages[i].fragments.any((f) => f.blockIndex == blockIndex)) {
        return i;
      }
    }
    return 0;
  }
}

class _BlockLayoutSpec {
  const _BlockLayoutSpec({
    required this.style,
    required this.horizontalChrome,
    required this.verticalChrome,
    required this.indent,
  });

  final TextStyle style;
  final double horizontalChrome;
  final double verticalChrome;
  final bool indent;
}

class _MeasuredBlock {
  const _MeasuredBlock({
    required this.textHeight,
    required this.totalHeight,
  });

  final double textHeight;
  final double totalHeight;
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
