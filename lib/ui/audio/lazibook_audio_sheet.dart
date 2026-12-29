import 'package:church_reading_app/core/constants/app_constants.dart';
import 'package:church_reading_app/core/theme/app_theme.dart';
import 'package:church_reading_app/models/audio_models.dart';
import 'package:church_reading_app/services/lazibook_audio_controller.dart';
import 'package:material_ui/material_ui.dart';

/// Bảng điều khiển Audio đầy đủ chuẩn LaziBook:
/// - Chọn giọng đọc (4 giọng miền Nam VieNeu-TTS Turbo + 4 giọng Offline trên máy) + nút Nghe thử
/// - Giọng riêng cho lời thoại trong ngoặc kép
/// - Tốc độ 0.5x – 2.0x lưu riêng từng cuốn sách
/// - Kho âm thanh nền thư giãn (Mưa, Suối, Lửa trại, Đêm tĩnh, Nhạc thiền) + thanh âm lượng riêng + chuông chuyển chương
/// - Hẹn giờ tắt ngủ (5/15/30/45/60 phút / Hết chương này)
/// - Nhịp ngắt nghỉ câu/đoạn & Tự động lật trang theo giọng đọc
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
        final vieNeuVoices = VoiceProfile.catalog
            .where((v) => v.engine == VoiceEngineType.vieNeuServer)
            .toList();
        final deviceVoices = VoiceProfile.catalog
            .where((v) => v.engine == VoiceEngineType.deviceOffline)
            .toList();

        return DefaultTabController(
          length: 3,
          child: SizedBox(
            height: MediaQuery.of(context).size.height * 0.84,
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
                    padding: const EdgeInsets.fromLTRB(20, 12, 12, 4),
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
                                'Giọng đang đọc: ${audio.currentSpeakingVoice.name} • ${speed.toStringAsFixed(2)}x',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: palette.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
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
                      margin: const EdgeInsets.fromLTRB(16, 4, 16, 6),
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
                      Tab(text: 'Giọng đọc'),
                      Tab(text: 'Âm thanh nền'),
                      Tab(text: 'Tốc độ & Hẹn giờ'),
                    ],
                  ),
                  Expanded(
                    child: TabBarView(
                      children: [
                        // TAB 1: Giọng đọc (VieNeu-TTS miền Nam + Offline trên máy + Lời thoại)
                        ListView(
                          padding: const EdgeInsets.all(16),
                          children: [
                            _sectionLabel(
                              'Giọng Miền Nam (Sài Gòn) • VieNeu-TTS Turbo',
                            ),
                            const SizedBox(height: 8),
                            ...vieNeuVoices.map(
                              (v) => _voiceTile(
                                voice: v,
                                selected: settings.primaryVoiceId == v.id,
                                onSelect: () => audio.selectPrimaryVoice(v.id),
                                onPreview: () => audio.previewVoice(v),
                              ),
                            ),
                            const SizedBox(height: 16),
                            _sectionLabel(
                              'Giọng Tiếng Việt Offline (Chạy ngay trên máy)',
                            ),
                            const SizedBox(height: 8),
                            ...deviceVoices.map(
                              (v) => _voiceTile(
                                voice: v,
                                selected: settings.primaryVoiceId == v.id,
                                onSelect: () => audio.selectPrimaryVoice(v.id),
                                onPreview: () => audio.previewVoice(v),
                              ),
                            ),
                            const SizedBox(height: 16),
                            Material(
                              color: palette.surface,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                                side: BorderSide(color: palette.divider),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(14),
                                child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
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
                                      'Tự nhận diện câu thoại trong ngoặc kép để đổi sang giọng thứ hai như LaziBook.',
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
                                      children: VoiceProfile.catalog.map((v) {
                                        final isDlg =
                                            settings.dialogueVoiceId == v.id;
                                        return ChoiceChip(
                                          label: Text('${v.name} (${v.gender})'),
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
                          ],
                        ),

                        // TAB 2: Trình trộn âm thanh nền thư giãn kiểu LaziBook
                        ListView(
                          padding: const EdgeInsets.all(16),
                          children: [
                            _sectionLabel(
                              'Không gian âm thanh nền (Chạy ngoại tuyến)',
                            ),
                            const SizedBox(height: 10),
                            ...AmbientSoundType.values.map((ambient) {
                              final selected = settings.ambientSound == ambient;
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
                                  selected:
                                      audio.sleepTimerMode == SleepTimerMode.off,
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
          foregroundColor:
              selected ? Colors.white : palette.textPrimary,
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
