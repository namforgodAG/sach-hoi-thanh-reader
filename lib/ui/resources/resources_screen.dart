import 'package:church_reading_app/core/theme/app_theme.dart';
import 'package:church_reading_app/models/resource_models.dart';
import 'package:church_reading_app/services/resources_repository.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

/// Màn hình Tư liệu / Cổng Video (nhận URL video bài giảng, thờ phượng, học Kinh Thánh)
/// kèm nút "Quay lại trang sách" theo MVP_SPEC.md.
class ResourcesScreen extends StatelessWidget {
  const ResourcesScreen({
    super.key,
    required this.resources,
    required this.palette,
    required this.onReturnToReader,
  });

  final ResourcesRepository resources;
  final ReadingPalette palette;
  final VoidCallback onReturnToReader;

  Future<void> _openUrl(BuildContext context, VideoResource video) async {
    final uri = Uri.tryParse(video.url);
    if (uri == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Đường dẫn video chưa hợp lệ.')),
      );
      return;
    }

    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.inAppBrowserView,
      );
      if (!launched && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Không thể mở video khi đang ngoại tuyến. Vui lòng kiểm tra kết nối Internet.',
            ),
          ),
        );
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Cần kết nối mạng để phát video trực tuyến.'),
          ),
        );
      }
    }
  }

  Future<void> _showAddVideoDialog(BuildContext context) async {
    final titleCtrl = TextEditingController();
    final speakerCtrl = TextEditingController();
    final urlCtrl = TextEditingController();
    final notesCtrl = TextEditingController();

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: palette.elevatedSurface,
        title: const Text('Thêm liên kết Video / Tư liệu'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleCtrl,
                decoration: const InputDecoration(labelText: 'Tiêu đề video'),
              ),
              TextField(
                controller: speakerCtrl,
                decoration: const InputDecoration(labelText: 'Diễn giả / Kênh'),
              ),
              TextField(
                controller: urlCtrl,
                decoration: const InputDecoration(
                  labelText: 'Đường dẫn URL (YouTube / Vimeo / Web)',
                ),
              ),
              TextField(
                controller: notesCtrl,
                decoration: const InputDecoration(labelText: 'Ghi chú ngắn'),
                maxLines: 2,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Lưu'),
          ),
        ],
      ),
    );

    if (ok == true &&
        titleCtrl.text.trim().isNotEmpty &&
        urlCtrl.text.trim().isNotEmpty) {
      await resources.addVideo(
        VideoResource(
          id: 'vid_${DateTime.now().millisecondsSinceEpoch}',
          title: titleCtrl.text.trim(),
          speaker: speakerCtrl.text.trim().isEmpty
              ? 'Tư liệu Hội Thánh'
              : speakerCtrl.text.trim(),
          url: urlCtrl.text.trim(),
          durationLabel: 'Video',
          category: 'Tự thêm',
          notes: notesCtrl.text.trim(),
        ),
      );
    }

    titleCtrl.dispose();
    speakerCtrl.dispose();
    urlCtrl.dispose();
    notesCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final videos = resources.videos;
    return Scaffold(
      backgroundColor: palette.background,
      appBar: AppBar(
        title: const Text('Tư liệu & Video'),
        actions: [
          TextButton.icon(
            onPressed: onReturnToReader,
            icon: const Icon(Icons.menu_book_rounded, size: 18),
            label: const Text('Quay lại trang sách'),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddVideoDialog(context),
        icon: const Icon(Icons.add_link_rounded),
        label: const Text('Thêm URL'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 120),
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            margin: const EdgeInsets.only(bottom: 14),
            decoration: BoxDecoration(
              color: palette.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: palette.divider),
            ),
            child: Row(
              children: [
                Icon(Icons.ondemand_video_rounded, color: palette.accent),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Danh mục lưu sẵn ngoại tuyến. Khi bấm xem video trực tuyến sẽ mở trong trình xem tích hợp.',
                    style: TextStyle(
                      fontSize: 15,
                      color: palette.textSecondary,
                      height: 1.45,
                    ),
                  ),
                ),
              ],
            ),
          ),
          ...videos.map((v) => Card(
                margin: const EdgeInsets.only(bottom: 14),
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: palette.accentSoft,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              '${v.category} • ${v.durationLabel}',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: palette.accent,
                              ),
                            ),
                          ),
                          const Spacer(),
                          IconButton(
                            tooltip: 'Xóa liên kết',
                            onPressed: () => resources.removeVideo(v.id),
                            icon: Icon(
                              Icons.delete_outline_rounded,
                              size: 22,
                              color: palette.textSecondary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        v.title,
                        style: TextStyle(
                          fontSize: 18.5,
                          fontWeight: FontWeight.w700,
                          color: palette.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        v.speaker,
                        style: TextStyle(
                          fontSize: 15,
                          color: palette.textSecondary,
                        ),
                      ),
                      if (v.notes.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          v.notes,
                          style: TextStyle(
                            fontSize: 15,
                            color: palette.textPrimary,
                            height: 1.45,
                          ),
                        ),
                      ],
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          FilledButton.icon(
                            onPressed: () => _openUrl(context, v),
                            icon: const Icon(Icons.play_arrow_rounded),
                            label: const Text('Mở Video'),
                          ),
                          const SizedBox(width: 10),
                          OutlinedButton(
                            onPressed: onReturnToReader,
                            child: const Text('Quay lại trang sách'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              )),
        ],
      ),
    );
  }
}
