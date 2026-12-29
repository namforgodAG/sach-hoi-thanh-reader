import 'package:church_reading_app/core/theme/app_theme.dart';
import 'package:church_reading_app/services/lazibook_audio_controller.dart';
import 'package:church_reading_app/ui/library/book_cover_widget.dart';
import 'package:material_ui/material_ui.dart';

/// Thanh phát thu nhỏ (Global Mini-Player) hiện xuyên suốt khi rời tab Đọc sách,
/// cho phép vừa duyệt Thư viện/Cộng đồng vừa nghe sách như LaziBook.
class GlobalMiniPlayer extends StatelessWidget {
  const GlobalMiniPlayer({
    super.key,
    required this.audio,
    required this.palette,
    required this.onTapOpenReader,
  });

  final LaziBookAudioController audio;
  final ReadingPalette palette;
  final VoidCallback onTapOpenReader;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: audio,
      builder: (context, _) {
        final book = audio.activeBook;
        // Ẩn hoàn toàn thanh taskbar nghe nói khi không đang nghe đọc ở trang Thư viện
        if (!audio.isPlaying || !audio.hasActiveSession || book == null) {
          return const SizedBox.shrink();
        }
        final chapterTitle = book.chapters[audio.activeChapterIndex].title;

        return Material(
          color: Colors.transparent,
          child: Container(
            margin: const EdgeInsets.fromLTRB(12, 0, 12, 8),
            decoration: BoxDecoration(
              color: palette.elevatedSurface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: palette.divider),
              boxShadow: [
                BoxShadow(
                  color: palette.spineShadow,
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: InkWell(
              onTap: onTapOpenReader,
              borderRadius: BorderRadius.circular(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 10, 10, 8),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 42,
                          height: 54,
                          child: BookCoverWidget(
                            book: book,
                            palette: palette,
                            borderRadius: 7,
                            elevation: false,
                          ),
                        ),
                        const SizedBox(width: 12),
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
                                  fontSize: 15.5,
                                  color: palette.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '$chapterTitle • ${audio.currentSpeakingVoice.name}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 13.5,
                                  color: palette.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: audio.isPlaying ? 'Tạm dừng' : 'Phát tiếp',
                          onPressed: () => audio.togglePlayPause(),
                          icon: Icon(
                            audio.isPlaying
                                ? Icons.pause_circle_filled_rounded
                                : Icons.play_circle_filled_rounded,
                            color: palette.accent,
                            size: 38,
                          ),
                        ),
                        IconButton(
                          tooltip: 'Đóng trình phát',
                          onPressed: audio.stop,
                          icon: Icon(
                            Icons.close_rounded,
                            size: 24,
                            color: palette.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  ClipRRect(
                    borderRadius: const BorderRadius.vertical(
                      bottom: Radius.circular(16),
                    ),
                    child: LinearProgressIndicator(
                      value: audio.chapterAudioProgress,
                      minHeight: 2.5,
                      backgroundColor: palette.divider,
                      color: palette.accent,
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
