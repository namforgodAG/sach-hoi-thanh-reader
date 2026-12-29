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
  }) {
    return showDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierColor: Colors.black.withValues(alpha: 0.35),
      builder: (ctx) => Dialog(
        backgroundColor: palette.footnoteCardBg,
        elevation: 14,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: palette.divider, width: 1),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 12, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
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
                Padding(
                  padding: const EdgeInsets.only(right: 10),
                  child: RichText(
                    text: TextSpan(
                      style: TextStyle(
                        color: palette.textPrimary,
                        fontSize: (baseFontSize - 2).clamp(14.0, 20.0),
                        height: 1.52,
                      ),
                      children: _buildFormattedSpans(
                        footnote.plainText,
                        footnote.italicParts,
                        palette,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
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
