import 'package:church_reading_app/core/theme/app_theme.dart';
import 'package:church_reading_app/services/offline_bible_service.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Thẻ nổi tra cứu câu Kinh Thánh 100% ngoại tuyến ngay trên trang sách:
/// - Nền đặc 100% đồng bộ 5 chế độ Sáng / Giấy ấm / Sepia / Tĩnh lặng / Tối
/// - Hiển thị nội dung câu bằng đúng phông đọc sách đang chọn (Literata / Lora / Be Vietnam Pro)
/// - Cho phép Sao chép nhanh hoặc Lưu ngay vào Sổ tay trích dẫn mà không rời trang đọc
class ScriptureLookupPopup {
  ScriptureLookupPopup._();

  static Future<void> show(
    BuildContext context, {
    required OfflineBibleEntry entry,
    required ReadingPalette palette,
    required double baseFontSize,
    String? fontFamily,
    List<String>? fontFamilyFallback,
    VoidCallback? onSaveToNotebook,
  }) {
    return showDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierColor: Colors.black.withValues(alpha: 0.42),
      builder: (ctx) {
        final maxDialogHeight = MediaQuery.of(ctx).size.height * 0.70;
        return Dialog(
          backgroundColor: palette.footnoteCardBg,
          surfaceTintColor: Colors.transparent,
          elevation: 16,
          insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
            side: BorderSide(color: palette.scriptureBorder, width: 1.2),
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: 480,
              maxHeight: maxDialogHeight,
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(22, 14, 14, 18),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: palette.accentSoft,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.menu_book_rounded,
                              size: 18,
                              color: palette.accent,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              entry.reference,
                              style: TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w700,
                                color: palette.accent,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        tooltip: 'Đóng Kinh Thánh',
                        onPressed: () => Navigator.pop(ctx),
                        icon: Icon(
                          Icons.close_rounded,
                          color: palette.textSecondary,
                          size: 24,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Flexible(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.only(right: 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: palette.scriptureBg,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: palette.scriptureBorder,
                                width: 0.9,
                              ),
                            ),
                            child: Text(
                              entry.isExactOfflineMatch
                                  ? '“${entry.verseText}”'
                                  : entry.verseText,
                              style: TextStyle(
                                fontFamily: fontFamily,
                                fontFamilyFallback: fontFamilyFallback,
                                fontSize: baseFontSize.clamp(16.0, 22.0),
                                height: 1.56,
                                fontStyle: entry.isExactOfflineMatch
                                    ? FontStyle.italic
                                    : FontStyle.normal,
                                color: palette.textPrimary,
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            entry.bookSummary,
                            style: TextStyle(
                              fontSize: 13.5,
                              height: 1.42,
                              color: palette.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      alignment: WrapAlignment.end,
                      children: [
                        OutlinedButton.icon(
                          onPressed: () async {
                            final copyText = entry.isExactOfflineMatch
                                ? '“${entry.verseText}” — ${entry.reference}'
                                : entry.reference;
                            await Clipboard.setData(ClipboardData(text: copyText));
                            if (ctx.mounted) {
                              Navigator.pop(ctx);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Đã sao chép ${entry.reference}.'),
                                ),
                              );
                            }
                          },
                          icon: const Icon(Icons.copy_rounded, size: 18),
                          label: const Text('Sao chép'),
                        ),
                        if (onSaveToNotebook != null &&
                            entry.isExactOfflineMatch)
                          FilledButton.icon(
                            onPressed: () {
                              Navigator.pop(ctx);
                              onSaveToNotebook();
                            },
                            icon: const Icon(Icons.bookmark_add_outlined,
                                size: 18),
                            label: const Text('Lưu sổ tay'),
                          ),
                      ],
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
}
