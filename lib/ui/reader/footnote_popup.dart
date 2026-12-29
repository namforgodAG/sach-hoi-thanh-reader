import 'package:church_reading_app/core/theme/app_theme.dart';
import 'package:church_reading_app/models/book.dart';
import 'package:material_ui/material_ui.dart';

/// Popup chú thích chuẩn AGENTS.md / MVP_SPEC.md:
/// - Thẻ nổi nền đặc 100% theo Sáng / Sepia / Tối (không trong suốt)
/// - Bỏ hẳn tiêu đề "Chú thích" / "Ghi chú" ở phía trên
/// - Giữ nguyên chữ in nghiêng trong nội dung
/// - Đóng bằng chạm ra ngoài hoặc nút X
class FootnotePopup {
  FootnotePopup._();

  static Future<void> show(
    BuildContext context, {
    required BookFootnote footnote,
    required ReadingPalette palette,
    required double baseFontSize,
    String? fontFamily,
    List<String>? fontFamilyFallback,
  }) {
    final displayText = footnote.plainText.trim().isNotEmpty
        ? footnote.plainText.trim()
        : 'Không có nội dung chi tiết cho mục tham chiếu ${footnote.numberLabel}.';

    return showDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierColor: Colors.black.withValues(alpha: 0.38),
      builder: (ctx) {
        final maxDialogHeight = MediaQuery.of(ctx).size.height * 0.65;
        return Dialog(
          backgroundColor: palette.footnoteCardBg,
          surfaceTintColor: Colors.transparent,
          elevation: 14,
          insetPadding: const EdgeInsets.symmetric(horizontal: 22, vertical: 28),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(color: palette.divider, width: 1),
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: 460,
              maxHeight: maxDialogHeight,
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 10, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Align(
                    alignment: Alignment.topRight,
                    child: IconButton(
                      tooltip: 'Đóng',
                      onPressed: () => Navigator.pop(ctx),
                      icon: Icon(
                        Icons.close_rounded,
                        color: palette.textSecondary,
                        size: 22,
                      ),
                      constraints: const BoxConstraints(
                        minWidth: 44,
                        minHeight: 44,
                      ),
                    ),
                  ),
                  Flexible(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.only(right: 10),
                      child: Text.rich(
                        TextSpan(
                          style: TextStyle(
                            fontFamily: fontFamily,
                            fontFamilyFallback: fontFamilyFallback,
                            color: palette.textPrimary,
                            fontSize: (baseFontSize - 1.5).clamp(14.5, 20.5),
                            height: 1.54,
                          ),
                          children: _buildFormattedSpans(
                            displayText,
                            footnote.italicParts,
                            palette,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  static List<InlineSpan> _buildFormattedSpans(
    String text,
    List<String> italicParts,
    ReadingPalette palette,
  ) {
    if (italicParts.isEmpty) {
      return [TextSpan(text: text)];
    }

    final spans = <InlineSpan>[];
    var cursor = 0;

    while (cursor < text.length) {
      var earliestPos = -1;
      String? matchedPart;

      for (final part in italicParts) {
        if (part.isEmpty) continue;
        final pos = text.indexOf(part, cursor);
        if (pos >= 0 && (earliestPos == -1 || pos < earliestPos)) {
          earliestPos = pos;
          matchedPart = part;
        }
      }

      if (earliestPos == -1 || matchedPart == null) {
        spans.add(TextSpan(text: text.substring(cursor)));
        break;
      }

      if (earliestPos > cursor) {
        spans.add(TextSpan(text: text.substring(cursor, earliestPos)));
      }
      spans.add(
        TextSpan(
          text: matchedPart,
          style: const TextStyle(fontStyle: FontStyle.italic),
        ),
      );
      cursor = earliestPos + matchedPart.length;
    }

    return spans;
  }
}
