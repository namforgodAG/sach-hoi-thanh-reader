import 'package:church_reading_app/core/constants/app_constants.dart';
import 'package:church_reading_app/core/theme/app_theme.dart';
import 'package:church_reading_app/models/reader_settings.dart';
import 'package:material_ui/material_ui.dart';

/// Bảng cài đặt giao diện "Aa" y hệt Apple Books:
/// - 5 bộ chủ đề nền (Sáng, Giấy ấm, Sepia, Tĩnh lặng, Tối)
/// - Tăng/giảm cỡ chữ nhanh (A- / A+)
/// - Chọn Font chữ tiếng Việt (Serif / Sans / Georgia / Rõ nét)
/// - Giãn dòng 1.35 – 2.0 (mặc định 1.52)
/// - Căn đều / Căn trái
/// - Kiểu chuyển trang: Lật trang kiểu sách / Trượt ngang / Cuộn dọc + 2 trang ngang iPad
class AppleAaSheet extends StatelessWidget {
  const AppleAaSheet({
    super.key,
    required this.settings,
    required this.palette,
    required this.onChanged,
  });

  final ReaderSettings settings;
  final ReadingPalette palette;
  final ValueChanged<ReaderSettings> onChanged;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: palette.elevatedSurface,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        side: BorderSide(color: palette.divider),
      ),
      clipBehavior: Clip.antiAlias,
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: palette.divider,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Text(
                    'Chủ đề & Cài đặt chữ (Aa)',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: palette.textPrimary,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    tooltip: 'Đóng Aa',
                    onPressed: () => Navigator.pop(context),
                    icon: Icon(
                      Icons.close_rounded,
                      size: 26,
                      color: palette.textSecondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // 1. Apple Books Theme Preset Cards
              SizedBox(
                height: 98,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: ReadingThemePreset.values.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 10),
                  itemBuilder: (context, index) {
                    final preset = ReadingThemePreset.values[index];
                    final p = ReadingPalette.fromPreset(preset);
                    final selected = settings.themePreset == preset;
                    return InkWell(
                      onTap: () => onChanged(settings.copyWith(themePreset: preset)),
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        width: 98,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: p.background,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: selected ? palette.accent : p.divider,
                            width: selected ? 2.4 : 1,
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Aa',
                              style: TextStyle(
                                color: p.textPrimary,
                                fontSize: 22,
                                fontWeight: FontWeight.w700,
                                height: 1.1,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              preset.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: p.textSecondary,
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 20),

              // 2. Font Size A- / A+
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: settings.fontSize > AppConstants.minFontSize
                          ? () => onChanged(
                                settings.copyWith(
                                  fontSize: (settings.fontSize - 1).clamp(
                                    AppConstants.minFontSize,
                                    AppConstants.maxFontSize,
                                  ),
                                ),
                              )
                          : null,
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(48, 50),
                        side: BorderSide(color: palette.divider),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        'A−',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: palette.textPrimary,
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Text(
                      '${settings.fontSize.round()} pt',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 17,
                        color: palette.textPrimary,
                      ),
                    ),
                  ),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: settings.fontSize < AppConstants.maxFontSize
                          ? () => onChanged(
                                settings.copyWith(
                                  fontSize: (settings.fontSize + 1).clamp(
                                    AppConstants.minFontSize,
                                    AppConstants.maxFontSize,
                                  ),
                                ),
                              )
                          : null,
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(48, 50),
                        side: BorderSide(color: palette.divider),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        'A+',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          color: palette.textPrimary,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),

              // 3. Font Family Selector
              Text(
                'Phông chữ tiếng Việt',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: palette.textSecondary,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: ReaderFontFamily.values.map((f) {
                  final selected = settings.fontFamily == f;
                  return ChoiceChip(
                    label: Text(f.label),
                    selected: selected,
                    onSelected: (_) => onChanged(settings.copyWith(fontFamily: f)),
                    selectedColor: palette.accentSoft,
                    labelStyle: TextStyle(
                      fontSize: 14.5,
                      color: selected ? palette.accent : palette.textPrimary,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 18),

              // 4. Line Height & Text Alignment
              Row(
                children: [
                  Text(
                    'Giãn dòng (${settings.lineHeight.toStringAsFixed(2)})',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: palette.textSecondary,
                    ),
                  ),
                  const Spacer(),
                  SegmentedButton<ReaderTextAlignMode>(
                    segments: const [
                      ButtonSegment(
                        value: ReaderTextAlignMode.justify,
                        icon: Icon(Icons.format_align_justify_rounded, size: 18),
                        label: Text('Đều'),
                      ),
                      ButtonSegment(
                        value: ReaderTextAlignMode.left,
                        icon: Icon(Icons.format_align_left_rounded, size: 18),
                        label: Text('Trái'),
                      ),
                    ],
                    selected: {settings.textAlign},
                    onSelectionChanged: (sel) =>
                        onChanged(settings.copyWith(textAlign: sel.first)),
                  ),
                ],
              ),
              Slider(
                value: settings.lineHeight,
                min: AppConstants.minLineHeight,
                max: AppConstants.maxLineHeight,
                divisions: 13,
                activeColor: palette.accent,
                onChanged: (v) => onChanged(settings.copyWith(lineHeight: v)),
              ),
              const SizedBox(height: 10),

              // 5. Page Turn Mode (Apple Books Curl / Slide / Vertical Scroll)
              Text(
                'Kiểu chuyển trang',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: palette.textSecondary,
                ),
              ),
              const SizedBox(height: 8),
              SegmentedButton<PageTurnStyle>(
                segments: PageTurnStyle.values
                    .map(
                      (m) => ButtonSegment(
                        value: m,
                        label: Text(m.shortLabel),
                      ),
                    )
                    .toList(),
                selected: {settings.pageTurnStyle},
                onSelectionChanged: (sel) =>
                    onChanged(settings.copyWith(pageTurnStyle: sel.first)),
              ),
              const SizedBox(height: 12),

              // 6. 2-Page Spread on Landscape iPad/Tablet
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  '2 trang song song khi xoay ngang (iPad)',
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w600,
                    color: palette.textPrimary,
                  ),
                ),
                subtitle: Text(
                  'Tự mở 2 trang có rãnh gáy sách khi màn hình rộng ≥ 768dp',
                  style: TextStyle(fontSize: 13.5, color: palette.textSecondary),
                ),
                value: settings.twoPageSpreadOnWide,
                activeThumbColor: palette.accent,
                onChanged: (v) =>
                    onChanged(settings.copyWith(twoPageSpreadOnWide: v)),
              ),

              // 7. Distraction-free Quiet Reading Mode
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  'Chế độ Tĩnh lặng tuyệt đối',
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w600,
                    color: palette.textPrimary,
                  ),
                ),
                subtitle: Text(
                  'Ẩn thanh tiêu đề và số trang để trang sách thuần khiết như giấy in',
                  style: TextStyle(fontSize: 13.5, color: palette.textSecondary),
                ),
                value: settings.quietReadingMode,
                activeThumbColor: palette.accent,
                onChanged: (v) =>
                    onChanged(settings.copyWith(quietReadingMode: v)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
