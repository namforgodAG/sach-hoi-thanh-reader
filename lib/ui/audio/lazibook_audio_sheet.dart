import 'package:church_reading_app/core/constants/app_constants.dart';
import 'package:church_reading_app/core/theme/app_theme.dart';
import 'package:church_reading_app/models/audio_models.dart';
import 'package:church_reading_app/services/lazibook_audio_controller.dart';
import 'package:material_ui/material_ui.dart';

/// Bảng điều khiển Audio đầy đủ chuẩn LaziBook tích hợp 100% VieNeu-TTS ONNX (.onnx):
/// - Nút tải & cài trọn gói mô hình .onnx VieNeu-TTS v3 Nano (Nam & Nữ miền Nam) chạy 100% độc lập thiết bị
/// - Chọn giọng đọc (Ái Hân Nữ Miền Nam, Adam Nam Miền Nam, Mỹ Duyên, Đức Trí) + nút Nghe thử
/// - Giọng riêng cho lời thoại trong ngoặc kép
/// - Kho âm thanh nền thư giãn (Mưa, Suối, Lửa trại, Đêm tĩnh, Nhạc thiền)
/// - Tốc độ 0.5x – 2.0x lưu riêng từng cuốn + Hẹn giờ tắt ngủ (5–60 phút / Hết chương)
class LaziBookAudioSheet extends StatelessWidget {
  const LaziBookAudioSheet({
    super.key,
    required this.audio,
    required this.palette,
  });

  final LaziBookAudioController audio;
  final ReadingPalette palette;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: audio,
      builder: (context, _) {
        final settings = audio.settings;
        final speed = audio.currentSpeed;
        final onnxProgress = audio.onnxProgress;

        final onnxVoices = VoiceProfile.catalog
            .where((v) => v.engine == VoiceEngineType.onnxOffline)
            .toList();
        final serverVoices = VoiceProfile.catalog
            .where((v) => v.engine == VoiceEngineType.vieNeuServer)
            .toList();
        final deviceVoices = VoiceProfile.catalog
            .where((v) => v.engine == VoiceEngineType.deviceOffline)
            .toList();

        return DefaultTabController(
          length: 3,
          child: SizedBox(
            height: MediaQuery.of(context).size.height * 0.85,
            child: Material(
              color: palette.elevatedSurface,
              shape: RoundedRectangleBorder(
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(24)),
                side: BorderSide(color: palette.divider),
              ),
              clipBehavior: Clip.antiAlias,
              child: SafeArea(
                top: false,
                child: Column(
                  children: [
                    const SizedBox(height: 10),
                    Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: palette.divider,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 10, 12, 4),
                      child: Row(
                        children: [
                          Icon(Icons.graphic_eq_rounded, color: palette.accent),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Phòng Audio LaziBook',
                                  style: TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w700,
                                    color: palette.textPrimary,
                                  ),
                                ),
                                Text(
                                  'Giọng đang chọn: ${audio.currentSpeakingVoice.name} • ${speed.toStringAsFixed(2)}x',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: palette.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'Đóng Phòng Audio',
                            onPressed: () => Navigator.pop(context),
                            icon: Icon(Icons.close_rounded,
                                color: palette.textSecondary),
                          ),
                        ],
                      ),
                    ),
                    if (audio.statusBanner != null)
                      Container(
                        width: double.infinity,
                        margin: const EdgeInsets.fromLTRB(16, 4, 16, 4),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: palette.accentSoft,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          audio.statusBanner!,
                          style: TextStyle(
                            fontSize: 12,
                            color: palette.accent,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    TabBar(
                      labelColor: palette.accent,
                      unselectedLabelColor: palette.textSecondary,
                      indicatorColor: palette.accent,
                      tabs: const [
                        Tab(text: 'Giọng VieNeu .onnx'),
                        Tab(text: 'Âm thanh nền'),
                        Tab(text: 'Tốc độ & Hẹn giờ'),
                      ],
                    ),
                    Expanded(
                      child: TabBarView(
                        children: [
                          // TAB 1: VieNeu-TTS ONNX (.onnx) 100% độc lập thiết bị
                          ListView(
                            padding: const EdgeInsets.all(16),
                            children: [
                              _buildOnnxInstallerCard(onnxProgress),
                              const SizedBox(height: 14),
                              _sectionLabel(
                                'Giọng Miền Nam Nam & Nữ • VieNeu-TTS .onnx (Độc lập thiết bị)',
                              ),
                              const SizedBox(height: 8),
                              ...onnxVoices.map(
                                (v) => _voiceTile(
                                  voice: v,
                                  selected: settings.primaryVoiceId == v.id,
                                  onSelect: () => audio.selectPrimaryVoice(v.id),
                                  onPreview: () => audio.previewVoice(v),
                                ),
                              ),
                              const SizedBox(height: 14),
                              Material(
                                color: palette.surface,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                  side: BorderSide(color: palette.divider),
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.all(14),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      SwitchListTile(
                                        contentPadding: EdgeInsets.zero,
                                        title: Text(
                                          'Giọng riêng cho lời thoại (“...”)',
                                          style: TextStyle(
                                            fontWeight: FontWeight.w700,
                                            color: palette.textPrimary,
                                            fontSize: 14,
                                          ),
                                        ),
                                        subtitle: Text(
                                          'Tự nhận diện lời thoại để đổi sang giọng thứ hai (Nam/Nữ miền Nam).',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: palette.textSecondary,
                                          ),
                                        ),
                                        value: settings.enableDialogueVoice,
                                        activeThumbColor: palette.accent,
                                        onChanged: audio.toggleDialogueVoice,
                                      ),
                                      if (settings.enableDialogueVoice) ...[
                                        const SizedBox(height: 8),
                                        Wrap(
                                          spacing: 8,
                                          runSpacing: 8,
                                          children: onnxVoices.map((v) {
                                            final isDlg =
                                                settings.dialogueVoiceId == v.id;
                                            return ChoiceChip(
                                              label: Text(
                                                '${v.name} (${v.gender})',
                                              ),
                                              selected: isDlg,
                                              selectedColor: palette.accentSoft,
                                              onSelected: (_) =>
                                                  audio.selectDialogueVoice(v.id),
                                            );
                                          }).toList(),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: 16),
                              _sectionLabel(
                                'VieNeu-TTS Server 48kHz (Tùy chọn qua máy tính LAN)',
                              ),
                              const SizedBox(height: 8),
                              ...serverVoices.map(
                                (v) => _voiceTile(
                                  voice: v,
                                  selected: settings.primaryVoiceId == v.id,
                                  onSelect: () => audio.selectPrimaryVoice(v.id),
                                  onPreview: () => audio.previewVoice(v),
                                ),
                              ),
                              const SizedBox(height: 16),
                              _sectionLabel('Giọng dự phòng trên hệ điều hành'),
                              const SizedBox(height: 8),
                              ...deviceVoices.map(
                                (v) => _voiceTile(
                                  voice: v,
                                  selected: settings.primaryVoiceId == v.id,
                                  onSelect: () => audio.selectPrimaryVoice(v.id),
                                  onPreview: () => audio.previewVoice(v),
                                ),
                              ),
                            ],
                          ),

                          // TAB 2: Trình trộn âm thanh nền thư giãn kiểu LaziBook
                          ListView(
                            padding: const EdgeInsets.all(16),
                            children: [
                              _sectionLabel(
                                'Không gian âm thanh nền (100% ngoại tuyến)',
                              ),
                              const SizedBox(height: 10),
                              ...AmbientSoundType.values.map((ambient) {
                                final selected =
                                    settings.ambientSound == ambient;
                                return Card(
                                  margin: const EdgeInsets.only(bottom: 10),
                                  color: selected
                                      ? palette.accentSoft
                                      : palette.surface,
                                  child: ListTile(
                                    leading: Icon(
                                      _ambientIcon(ambient),
                                      color: selected
                                          ? palette.accent
                                          : palette.textSecondary,
                                    ),
                                    title: Text(
                                      ambient.label,
                                      style: TextStyle(
                                        fontWeight: FontWeight.w700,
                                        color: palette.textPrimary,
                                      ),
                                    ),
                                    subtitle: Text(
                                      ambient.subtitle,
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: palette.textSecondary,
                                      ),
                                    ),
                                    trailing: selected
                                        ? Icon(Icons.check_circle_rounded,
                                            color: palette.accent)
                                        : null,
                                    onTap: () => audio.setAmbientSound(ambient),
                                  ),
                                );
                              }),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Icon(Icons.volume_down_rounded,
                                      color: palette.textSecondary),
                                  Expanded(
                                    child: Slider(
                                      value: settings.ambientVolume,
                                      min: 0.0,
                                      max: 0.85,
                                      activeColor: palette.accent,
                                      onChanged: audio.setAmbientVolume,
                                    ),
                                  ),
                                  Text(
                                    '${(settings.ambientVolume * 100).round()}%',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      color: palette.textPrimary,
                                    ),
                                  ),
                                ],
                              ),
                              SwitchListTile(
                                contentPadding: EdgeInsets.zero,
                                title: Text(
                                  'Nhạc chuông nhẹ khi chuyển chương',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    color: palette.textPrimary,
                                  ),
                                ),
                                value: settings.chapterTransitionChime,
                                activeThumbColor: palette.accent,
                                onChanged: (v) => audio.updateSettings(
                                  settings.copyWith(chapterTransitionChime: v),
                                ),
                              ),
                            ],
                          ),

                          // TAB 3: Tốc độ 0.5x-2.0x, Hẹn giờ ngủ & Nhịp nghỉ
                          ListView(
                            padding: const EdgeInsets.all(16),
                            children: [
                              _sectionLabel(
                                'Tốc độ đọc riêng cho cuốn này (${speed.toStringAsFixed(2)}x)',
                              ),
                              Slider(
                                value: speed,
                                min: AppConstants.minAudioSpeed,
                                max: AppConstants.maxAudioSpeed,
                                divisions: 30,
                                activeColor: palette.accent,
                                onChanged: audio.setSpeedForActiveBook,
                              ),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: AppConstants.audioSpeedPresets.map((p) {
                                  final selected = (speed - p).abs() < 0.03;
                                  return ChoiceChip(
                                    label: Text('${p}x'),
                                    selected: selected,
                                    selectedColor: palette.accentSoft,
                                    onSelected: (_) =>
                                        audio.setSpeedForActiveBook(p),
                                  );
                                }).toList(),
                              ),
                              const SizedBox(height: 22),
                              _sectionLabel(
                                'Hẹn giờ tắt ngủ (${audio.sleepTimerBadgeLabel})',
                              ),
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  ChoiceChip(
                                    label: const Text('Tắt'),
                                    selected: audio.sleepTimerMode ==
                                        SleepTimerMode.off,
                                    onSelected: (_) => audio.cancelSleepTimer(),
                                  ),
                                  ...AppConstants.sleepTimerMinutes.map(
                                    (m) => ChoiceChip(
                                      label: Text('$m phút'),
                                      selected: audio.sleepTimerMode ==
                                              SleepTimerMode.minutes &&
                                          (audio.sleepRemainingSeconds / 60)
                                                  .ceil() ==
                                              m,
                                      onSelected: (_) =>
                                          audio.setSleepTimerMinutes(m),
                                    ),
                                  ),
                                  ChoiceChip(
                                    label: const Text('Hết chương này'),
                                    selected: audio.sleepTimerMode ==
                                        SleepTimerMode.endOfChapter,
                                    selectedColor: palette.accentSoft,
                                    onSelected: (_) =>
                                        audio.setSleepTimerEndOfChapter(),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 22),
                              _sectionLabel('Nhịp đọc & Đồng bộ trang sách'),
                              const SizedBox(height: 8),
                              SwitchListTile(
                                contentPadding: EdgeInsets.zero,
                                title: Text(
                                  'Tự động lật trang theo giọng đọc',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    color: palette.textPrimary,
                                  ),
                                ),
                                subtitle: Text(
                                  'Trang sách tự chuyển mượt khi giọng đọc sang trang mới.',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: palette.textSecondary,
                                  ),
                                ),
                                value: settings.autoTurnPage,
                                activeThumbColor: palette.accent,
                                onChanged: (v) => audio.updateSettings(
                                  settings.copyWith(autoTurnPage: v),
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Nghỉ giữa câu: ${settings.sentencePauseMs} ms',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: palette.textSecondary,
                                ),
                              ),
                              Slider(
                                value: settings.sentencePauseMs.toDouble(),
                                min: 100,
                                max: 800,
                                divisions: 14,
                                activeColor: palette.accent,
                                onChanged: (v) => audio.updateSettings(
                                  settings.copyWith(sentencePauseMs: v.round()),
                                ),
                              ),
                              Text(
                                'Nghỉ giữa đoạn: ${settings.paragraphPauseMs} ms',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: palette.textSecondary,
                                ),
                              ),
                              Slider(
                                value: settings.paragraphPauseMs.toDouble(),
                                min: 200,
                                max: 1400,
                                divisions: 12,
                                activeColor: palette.accent,
                                onChanged: (v) => audio.updateSettings(
                                  settings.copyWith(paragraphPauseMs: v.round()),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildOnnxInstallerCard(dynamic onnxProgress) {
    final isReady = onnxProgress.isReady as bool;
    final status = onnxProgress.status as String;
    final progress = onnxProgress.progress as double;
    final message = onnxProgress.message as String;
    final busy = status == 'downloading' || status == 'loading';

    return Material(
      color: palette.accentSoft,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: palette.accent.withValues(alpha: 0.35)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  isReady
                      ? Icons.verified_rounded
                      : Icons.memory_rounded,
                  color: palette.accent,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    isReady
                        ? 'VieNeu-TTS .onnx đã cài 100% trên thiết bị'
                        : 'Bộ mô hình VieNeu-TTS v3 Nano (.onnx)',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                      color: palette.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              message,
              style: TextStyle(fontSize: 12, color: palette.textSecondary),
            ),
            if (busy) ...[
              const SizedBox(height: 8),
              LinearProgressIndicator(
                value: progress > 0 ? progress : null,
                minHeight: 5,
                backgroundColor: palette.divider,
                color: palette.accent,
              ),
            ] else if (!isReady) ...[
              const SizedBox(height: 10),
              FilledButton.icon(
                onPressed: audio.installOnnxModels,
                icon: const Icon(Icons.download_for_offline_rounded, size: 18),
                label: const Text('Cài & Nạp gói .onnx (157 MB, dùng ngoại tuyến)'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _sectionLabel(String text) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w700,
        color: palette.textSecondary,
      ),
    );
  }

  Widget _voiceTile({
    required VoiceProfile voice,
    required bool selected,
    required VoidCallback onSelect,
    required VoidCallback onPreview,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      color: selected ? palette.accentSoft : palette.surface,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        leading: CircleAvatar(
          backgroundColor: selected ? palette.accent : palette.divider,
          foregroundColor: selected ? Colors.white : palette.textPrimary,
          child: Icon(
            voice.gender == 'Nam' ? Icons.record_voice_over : Icons.face_3,
            size: 20,
          ),
        ),
        title: Row(
          children: [
            Flexible(
              child: Text(
                voice.name,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: palette.textPrimary,
                ),
              ),
            ),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: palette.elevatedSurface,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: palette.divider),
              ),
              child: Text(
                voice.badge,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: palette.accent,
                ),
              ),
            ),
          ],
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 3),
          child: Text(
            '${voice.gender} • ${voice.region.label}\n${voice.description}',
            style: TextStyle(
              fontSize: 12,
              color: palette.textSecondary,
              height: 1.35,
            ),
          ),
        ),
        trailing: TextButton.icon(
          onPressed: onPreview,
          icon: const Icon(Icons.play_circle_outline_rounded, size: 18),
          label: const Text('Thử'),
        ),
        onTap: onSelect,
      ),
    );
  }

  IconData _ambientIcon(AmbientSoundType type) {
    switch (type) {
      case AmbientSoundType.none:
        return Icons.volume_off_rounded;
      case AmbientSoundType.gentleRain:
        return Icons.water_drop_outlined;
      case AmbientSoundType.mountainStream:
        return Icons.waves_rounded;
      case AmbientSoundType.warmCampfire:
        return Icons.local_fire_department_outlined;
      case AmbientSoundType.quietNight:
        return Icons.nights_stay_outlined;
      case AmbientSoundType.softPianoPad:
        return Icons.music_note_rounded;
    }
  }
}
