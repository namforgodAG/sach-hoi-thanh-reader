import 'package:church_reading_app/core/constants/app_constants.dart';
import 'package:church_reading_app/core/theme/app_theme.dart';
import 'package:church_reading_app/models/audio_models.dart';
import 'package:church_reading_app/models/resource_models.dart';
import 'package:church_reading_app/services/community_repository.dart';
import 'package:church_reading_app/services/lazibook_audio_controller.dart';
import 'package:church_reading_app/services/library_repository.dart';
import 'package:church_reading_app/services/local_storage_service.dart';
import 'package:church_reading_app/services/onnx_voice_pack_provider.dart';
import 'package:church_reading_app/services/resources_repository.dart';
import 'package:church_reading_app/services/sync_service.dart';
import 'package:church_reading_app/services/vieneu_onnx_bridge.dart';
import 'package:church_reading_app/ui/widgets/app_brand_logo.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

/// Màn hình phụ Cá nhân, Cài đặt & Đồng bộ theo AGENTS.md:
/// - Hồ sơ thành viên & vai trò Hội Thánh
/// - Trạng thái đồng bộ đa thiết bị + nút "Đồng bộ ngay"
/// - Mục tiêu đọc & nghe mỗi ngày
/// - Cấu hình VieNeu-TTS (.onnx & Server LAN) + Quản lý bộ đệm âm thanh chương offline
/// - Xuất / Nhập sao lưu cá nhân 1 tệp (.json) & sao chép nhanh
class SettingsProfileScreen extends StatefulWidget {
  const SettingsProfileScreen({
    super.key,
    required this.library,
    required this.audio,
    required this.syncService,
    required this.storage,
    required this.palette,
    this.community,
    this.resources,
  });

  final LibraryRepository library;
  final LaziBookAudioController audio;
  final SyncService syncService;
  final LocalStorageService storage;
  final ReadingPalette palette;
  final CommunityRepository? community;
  final ResourcesRepository? resources;

  @override
  State<SettingsProfileScreen> createState() => _SettingsProfileScreenState();
}

class _SettingsProfileScreenState extends State<SettingsProfileScreen> {
  late final TextEditingController _serverUrlCtrl;
  late final TextEditingController _nameCtrl;
  late final TextEditingController _churchCtrl;
  String? _serverStatusMessage;
  bool _checkingServer = false;

  @override
  void initState() {
    super.initState();
    _serverUrlCtrl =
        TextEditingController(text: widget.audio.settings.vieNeuServerUrl);
    _nameCtrl = TextEditingController(text: widget.syncService.profile.displayName);
    _churchCtrl =
        TextEditingController(text: widget.syncService.profile.churchName);
  }

  @override
  void dispose() {
    _serverUrlCtrl.dispose();
    _nameCtrl.dispose();
    _churchCtrl.dispose();
    super.dispose();
  }

  Future<void> _testVieNeuServer() async {
    setState(() {
      _checkingServer = true;
      _serverStatusMessage = null;
    });
    await widget.audio.updateSettings(
      widget.audio.settings.copyWith(vieNeuServerUrl: _serverUrlCtrl.text.trim()),
    );
    final res = await widget.audio.checkVieNeuServer();
    if (mounted) {
      setState(() {
        _checkingServer = false;
        _serverStatusMessage = res.message;
      });
    }
  }

  Future<void> _reloadAllAfterRestore() async {
    await Future.wait([
      widget.library.init(),
      widget.audio.init(),
      widget.syncService.init(),
      if (widget.community != null) widget.community!.init(),
      if (widget.resources != null) widget.resources!.init(),
    ]);
    _nameCtrl.text = widget.syncService.profile.displayName;
    _churchCtrl.text = widget.syncService.profile.churchName;
    _serverUrlCtrl.text = widget.audio.settings.vieNeuServerUrl;
  }

  Future<void> _exportBackupToFile() async {
    final json = await widget.storage.exportPersonalBackupJson();
    final now = DateTime.now();
    final stamp =
        '${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}_${now.hour.toString().padLeft(2, '0')}${now.minute.toString().padLeft(2, '0')}';
    final fileName = 'ThienThu_SaoLuu_$stamp.json';
    final savedLocation = await VieNeuOnnxBridge.exportTextFile(
      fileName: fileName,
      content: json,
    );
    await Clipboard.setData(ClipboardData(text: json));
    if (!mounted) return;
    final msg = savedLocation != null
        ? 'Đã lưu tệp sao lưu $savedLocation (và sao chép dự phòng vào bộ nhớ tạm).'
        : 'Đã sao chép bản sao lưu JSON đầy đủ vào bộ nhớ tạm.';
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        duration: const Duration(seconds: 4),
      ),
    );
  }

  Future<void> _importBackupFromFile() async {
    try {
      final raw = await VieNeuOnnxBridge.pickJsonBackupFile();
      if (raw == null || raw.trim().isEmpty) return;
      await widget.storage.importPersonalBackupJson(raw.trim());
      await _reloadAllAfterRestore();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Đã khôi phục trọn vẹn Sổ tay, tiến độ đọc, cài đặt và cộng đồng từ tệp sao lưu!',
            ),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Tệp đã chọn không phải bản sao lưu JSON hợp lệ của Thiên Thư.',
            ),
          ),
        );
      }
    }
  }

  Future<void> _exportBackup() async {
    final json = await widget.storage.exportPersonalBackupJson();
    await Clipboard.setData(ClipboardData(text: json));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Đã sao chép bản sao lưu JSON đầy đủ (tiến độ, sổ tay, dấu trang, cầu thay, cài đặt) vào bộ nhớ tạm.',
        ),
      ),
    );
  }

  Future<void> _importBackup() async {
    final ctrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: widget.palette.elevatedSurface,
        title: const Text('Khôi phục bản sao lưu JSON'),
        content: TextField(
          controller: ctrl,
          maxLines: 6,
          decoration: const InputDecoration(
            hintText: 'Dán nội dung sao lưu JSON vào đây...',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Khôi phục'),
          ),
        ],
      ),
    );
    if (ok == true && ctrl.text.trim().isNotEmpty) {
      try {
        await widget.storage.importPersonalBackupJson(ctrl.text.trim());
        await _reloadAllAfterRestore();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Đã khôi phục dữ liệu cá nhân thành công.')),
          );
        }
      } catch (_) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Chuỗi JSON sao lưu không hợp lệ.')),
          );
        }
      }
    }
    ctrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = widget.palette;
    const onnxStatus = OnnxVoicePackProvider();
    final syncInfo = widget.syncService.status;
    final stats = widget.library.readingStats;
    final totalOfflineBooks = widget.library.books.length;
    final userOfflineBooks =
        widget.library.books.where((b) => !b.isSample).length;

    return Scaffold(
      backgroundColor: palette.background,
      appBar: AppBar(title: const Text('Cá nhân & Cài đặt')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
        children: [
          // 0. Brand & Offline Ready Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Row(
                children: [
                  AppBrandLogo(palette: palette, size: 66),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          AppConstants.appName,
                          style: TextStyle(
                            fontSize: 21,
                            fontWeight: FontWeight.w700,
                            color: palette.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Đã lưu ngoại tuyến $totalOfflineBooks cuốn ($userOfflineBooks sách tự thêm) • Mở đọc không cần Internet.',
                          style: TextStyle(
                            fontSize: 14.5,
                            color: palette.textSecondary,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // 1. User Profile
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Thông tin thành viên',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: palette.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _nameCtrl,
                    style: TextStyle(fontSize: 16, color: palette.textPrimary),
                    decoration: const InputDecoration(labelText: 'Tên hiển thị'),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _churchCtrl,
                    style: TextStyle(fontSize: 16, color: palette.textPrimary),
                    decoration: const InputDecoration(labelText: 'Tên Hội Thánh'),
                  ),
                  const SizedBox(height: 12),
                  Align(
                    alignment: Alignment.centerRight,
                    child: FilledButton(
                      onPressed: () async {
                        await widget.syncService.updateProfile(
                          widget.syncService.profile.copyWith(
                            displayName: _nameCtrl.text.trim(),
                            churchName: _churchCtrl.text.trim(),
                          ),
                        );
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Đã lưu hồ sơ cá nhân.')),
                          );
                        }
                      },
                      child: const Text('Lưu thông tin'),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // 2. Sync Status & Manual Sync
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        syncInfo.status == SyncStateStatus.synced
                            ? Icons.cloud_done_outlined
                            : Icons.cloud_sync_outlined,
                        color: palette.accent,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Đồng bộ đa thiết bị (Offline-first)',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: palette.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    syncInfo.message,
                    style: TextStyle(color: palette.textSecondary),
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: syncInfo.status == SyncStateStatus.syncing
                        ? null
                        : widget.syncService.syncNow,
                    icon: const Icon(Icons.sync_rounded),
                    label: const Text('Đồng bộ ngay'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // 3. Daily Reading & Listening Goal
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Mục tiêu đọc & nghe mỗi ngày: ${stats.dailyGoalMinutes} phút',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: palette.textPrimary,
                    ),
                  ),
                  Slider(
                    value: stats.dailyGoalMinutes.toDouble().clamp(5, 90),
                    min: 5,
                    max: 90,
                    divisions: 17,
                    activeColor: palette.accent,
                    onChanged: (v) =>
                        widget.library.updateDailyGoalMinutes(v.round()),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // 4. VieNeu-TTS ONNX (.onnx) 100% trên ứng dụng — KHÔNG lệ thuộc thiết bị
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        widget.audio.onnxProgress.isReady
                            ? Icons.verified_rounded
                            : Icons.memory_rounded,
                        color: palette.accent,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'VieNeu-TTS ONNX (.onnx) — Miền Nam Nam & Nữ',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: palette.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Chạy trực tiếp 4 mô hình .onnx (Ái Hân Nữ Miền Nam, Adam Nam Miền Nam, Mỹ Duyên, Đức Trí) ngay trong ứng dụng, không phụ thuộc giọng của iPad hay điện thoại Android.',
                    style: TextStyle(fontSize: 13, color: palette.textSecondary),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    widget.audio.onnxProgress.message,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: palette.accent,
                    ),
                  ),
                  if (widget.audio.onnxProgress.status == 'downloading' ||
                      widget.audio.onnxProgress.status == 'loading') ...[
                    const SizedBox(height: 8),
                    LinearProgressIndicator(
                      value: widget.audio.onnxProgress.progress > 0
                          ? widget.audio.onnxProgress.progress
                          : null,
                      minHeight: 5,
                      color: palette.accent,
                    ),
                  ] else ...[
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 10,
                      runSpacing: 8,
                      children: [
                        FilledButton.icon(
                          onPressed: widget.audio.installOnnxModels,
                          icon: const Icon(Icons.download_for_offline_rounded),
                          label: Text(
                            widget.audio.onnxProgress.isReady
                                ? 'Đã cài sẵn .onnx'
                                : 'Cài gói VieNeu .onnx (157 MB)',
                          ),
                        ),
                        OutlinedButton.icon(
                          onPressed: () => widget.audio
                              .previewVoice(VoiceProfile.byId('vieneu_onnx_ai_han')),
                          icon: const Icon(Icons.volume_up_rounded),
                          label: const Text('Thử Nữ Miền Nam'),
                        ),
                        OutlinedButton.icon(
                          onPressed: () => widget.audio
                              .previewVoice(VoiceProfile.byId('vieneu_onnx_adam')),
                          icon: const Icon(Icons.record_voice_over_rounded),
                          label: const Text('Thử Nam Miền Nam'),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // 5. VieNeu-TTS Server (tùy chọn nâng cao 48kHz qua LAN)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'VieNeu-TTS Server 48kHz (Tùy chọn qua LAN)',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: palette.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Tùy chọn kết nối máy tính chạy server 48kHz (Minh Triết, Thái Sơn, Thục Đoan).',
                    style: TextStyle(fontSize: 13, color: palette.textSecondary),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _serverUrlCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Địa chỉ VieNeu-TTS Server',
                      hintText: 'http://127.0.0.1:8123',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    children: [
                      FilledButton.icon(
                        onPressed: _checkingServer ? null : _testVieNeuServer,
                        icon: _checkingServer
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.wifi_tethering_rounded),
                        label: const Text('Kiểm tra'),
                      ),
                      OutlinedButton.icon(
                        onPressed: () =>
                            widget.audio.previewVoice(VoiceProfile.catalog.first),
                        icon: const Icon(Icons.volume_up_rounded),
                        label: const Text('Nghe thử'),
                      ),
                    ],
                  ),
                  if (_serverStatusMessage != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      _serverStatusMessage!,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: palette.accent,
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  Divider(color: palette.divider),
                  const SizedBox(height: 6),
                  Text(
                    onnxStatus.getStatus().summary,
                    style: TextStyle(fontSize: 12, color: palette.textSecondary),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // 6. Personal Backup Export / Import (1 tệp .json hoàn chỉnh)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.shield_outlined, color: palette.accent, size: 22),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Sao lưu & Khôi phục 1 tệp (.json)',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: palette.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Đóng gói trọn bộ Sổ tay trích dẫn, tô sáng, ghi chú, dấu trang, tiến độ đọc, lời cầu thay, nhóm nhỏ và cài đặt thành duy nhất 1 tệp .json để giữ mãi hoặc chuyển sang máy khác.',
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.45,
                      color: palette.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: _exportBackupToFile,
                          icon: const Icon(Icons.save_alt_rounded, size: 20),
                          label: const Text('Lưu tệp .json'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton.tonalIcon(
                          onPressed: _importBackupFromFile,
                          icon: const Icon(Icons.folder_open_rounded, size: 20),
                          label: const Text('Mở tệp .json'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextButton.icon(
                          onPressed: _exportBackup,
                          icon: const Icon(Icons.copy_rounded, size: 17),
                          label: const Text('Sao chép JSON'),
                        ),
                      ),
                      Expanded(
                        child: TextButton.icon(
                          onPressed: _importBackup,
                          icon: const Icon(Icons.paste_rounded, size: 17),
                          label: const Text('Dán mã JSON'),
                        ),
                      ),
                    ],
                  ),
                  if (widget.audio.cachedOfflineChapterCount > 0) ...[
                    Divider(color: palette.divider, height: 22),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Bộ đệm âm thanh chương offline: ${widget.audio.cachedOfflineChapterCount} chương đã lưu',
                            style: TextStyle(
                              fontSize: 13.5,
                              color: palette.textSecondary,
                            ),
                          ),
                        ),
                        TextButton.icon(
                          onPressed: () async {
                            await widget.audio.clearAllOfflineChapterAudio();
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Đã dọn sạch bộ đệm âm thanh chương offline.',
                                  ),
                                ),
                              );
                            }
                          },
                          icon: const Icon(Icons.cleaning_services_outlined, size: 17),
                          label: const Text('Dọn bộ đệm'),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
