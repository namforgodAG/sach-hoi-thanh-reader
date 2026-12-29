import 'package:church_reading_app/core/theme/app_theme.dart';
import 'package:church_reading_app/models/audio_models.dart';
import 'package:church_reading_app/models/book.dart';
import 'package:church_reading_app/services/lazibook_audio_controller.dart';
import 'package:material_ui/material_ui.dart';

/// Thanh phát Audio nổi kiểu LaziBook ngay trong màn hình đọc sách:
/// - Nút Phát / Tạm dừng lớn, Lùi / Tới từng câu
/// - Hiển thị giọng đang đọc (báo rõ khi đang đổi sang giọng Lời thoại)
/// - Phím nhanh Tốc độ, Âm nền, Hẹn giờ ngủ & Mở Phòng Audio đầy đủ
class LaziBookPlayerBar extends StatelessWidget {
  const LaziBookPlayerBar({
    super.key,
    required this.audio,
    required this.book,
    required this.chapterIndex,
    required this.palette,
    required this.onExpandSheet,
  });

  final LaziBookAudioController audio;
  final Book book;
  final int chapterIndex;
  final ReadingPalette palette;
  final VoidCallback onExpandSheet;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: audio,
      builder: (context, _) {
        final sentence = audio.currentSentence;
        final isDialogueActive = sentence != null &&
            sentence.isDialogue &&
            audio.settings.enableDialogueVoice;

        return Container(
          margin: const EdgeInsets.fromLTRB(14, 0, 14, 10),
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
          decoration: BoxDecoration(
            color: palette.elevatedSurface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: palette.divider, width: 1),
            boxShadow: [
              BoxShadow(
                color: palette.spineShadow,
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Progress line for current chapter sentences
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: audio.chapterAudioProgress,
                  minHeight: 3,
                  backgroundColor: palette.divider,
                  color: palette.accent,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: onExpandSheet,
                      borderRadius: BorderRadius.circular(10),
                      child: Row(
                        children: [
                          Icon(
                            isDialogueActive
                                ? Icons.record_voice_over_rounded
                                : Icons.headphones_rounded,
                            size: 21,
                            color: palette.accent,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              isDialogueActive
                                  ? 'Lời thoại • ${audio.currentSpeakingVoice.name}'
                                  : audio.currentSpeakingVoice.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: palette.textPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (audio.settings.ambientSound != AmbientSoundType.none)
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: Chip(
                        visualDensity: VisualDensity.compact,
                        label: Text(
                          audio.settings.ambientSound.label,
                          style: TextStyle(
                            fontSize: 13,
                            color: palette.accent,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        backgroundColor: palette.accentSoft,
                        side: BorderSide.none,
                      ),
                    ),
                  if (audio.sleepTimerMode != SleepTimerMode.off)
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: Text(
                        '⏱ ${audio.sleepTimerBadgeLabel}',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: palette.accent,
                        ),
                      ),
                    ),
                  InkWell(
                    onTap: () {
                      final next = audio.currentSpeed >= 1.75
                          ? 0.8
                          : double.parse(
                              (audio.currentSpeed + 0.2).toStringAsFixed(1),
                            );
                      audio.setSpeedForActiveBook(next);
                    },
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: palette.surface,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: palette.divider),
                      ),
                      child: Text(
                        '${audio.currentSpeed.toStringAsFixed(1)}x',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: palette.textPrimary,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    tooltip: 'Tùy chỉnh giọng & âm nền',
                    onPressed: onExpandSheet,
                    icon: Icon(Icons.tune_rounded, color: palette.textSecondary),
                  ),
                  IconButton(
                    tooltip: 'Câu trước',
                    onPressed: audio.previousSentence,
                    icon: Icon(
                      Icons.replay_10_rounded,
                      color: palette.textPrimary,
                    ),
                  ),
                  FilledButton(
                    onPressed: () => audio.togglePlayPause(
                      fallbackBook: book,
                      fallbackChapter: chapterIndex,
                    ),
                    style: FilledButton.styleFrom(
                      shape: const CircleBorder(),
                      minimumSize: const Size(52, 52),
                      padding: EdgeInsets.zero,
                    ),
                    child: audio.isSynthesizing
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.4,
                              color: Colors.white,
                            ),
                          )
                        : Icon(
                            audio.isPlaying
                                ? Icons.pause_rounded
                                : Icons.play_arrow_rounded,
                            size: 30,
                          ),
                  ),
                  IconButton(
                    tooltip: 'Câu tiếp theo',
                    onPressed: audio.nextSentence,
                    icon: Icon(
                      Icons.forward_10_rounded,
                      color: palette.textPrimary,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Dừng nghe',
                    onPressed: audio.stop,
                    icon: Icon(Icons.close_rounded, color: palette.textSecondary),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
