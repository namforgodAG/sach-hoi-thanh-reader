import 'package:church_reading_app/core/theme/app_theme.dart';
import 'package:church_reading_app/models/book.dart';
import 'package:material_ui/material_ui.dart';

/// Hiển thị trọn vẹn trang bìa theo nguyên tắc BoxFit.contain trong AGENTS.md:
/// tuyệt đối không cắt xén ảnh, không chèn chữ đè lên trang bìa, nền đệm đồng bộ Sáng/Sepia/Tối.
class BookCoverWidget extends StatelessWidget {
  const BookCoverWidget({
    super.key,
    required this.book,
    required this.palette,
    this.borderRadius = 12,
    this.elevation = true,
  });

  final Book book;
  final ReadingPalette palette;
  final double borderRadius;
  final bool elevation;

  @override
  Widget build(BuildContext context) {
    final bytes = book.decodedCoverBytes;

    Widget artwork;
    if (bytes != null) {
      artwork = Image.memory(
        bytes,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.medium,
        errorBuilder: (_, _, _) => _fallbackArtwork(),
      );
    } else if (book.coverAssetPath != null) {
      artwork = Image.asset(
        book.coverAssetPath!,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.medium,
        errorBuilder: (_, _, _) => _fallbackArtwork(),
      );
    } else {
      artwork = _fallbackArtwork();
    }

    return Container(
      decoration: BoxDecoration(
        color: palette.coverMat,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(color: palette.divider, width: 0.7),
        boxShadow: elevation
            ? [
                BoxShadow(
                  color: palette.spineShadow,
                  blurRadius: 12,
                  offset: const Offset(0, 6),
                ),
              ]
            : null,
      ),
      clipBehavior: Clip.antiAlias,
      padding: const EdgeInsets.all(6),
      child: Center(child: artwork),
    );
  }

  Widget _fallbackArtwork() {
    return Container(
      width: double.infinity,
      height: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius - 4),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            palette.accent.withValues(alpha: 0.22),
            palette.accent.withValues(alpha: 0.08),
          ],
        ),
      ),
      child: Center(
        child: Icon(
          Icons.menu_book_rounded,
          size: 40,
          color: palette.accent,
        ),
      ),
    );
  }
}
