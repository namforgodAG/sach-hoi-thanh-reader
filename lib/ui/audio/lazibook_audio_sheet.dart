import 'package:church_reading_app/core/constants/app_constants.dart';
import 'package:church_reading_app/core/theme/app_theme.dart';
import 'package:church_reading_app/models/audio_models.dart';
import 'package:church_reading_app/models/book.dart';
import 'package:church_reading_app/services/lazibook_audio_controller.dart';
import 'package:material_ui/material_ui.dart';

/// Bảng điều khiển Phòng Audio Thiên Thư tích hợp 100% VieNeu-TTS ONNX (.onnx):
/// - Tải & cài trọn gói mô hình .onnx VieNeu-TTS v3 Nano (Nam & Nữ miền Nam) chạy độc lập trên thiết bị
/// - Tải sẵn trọn chương âm thanh offline (0% CPU AI khi phát lại, tiết kiệm pin tối đa)
/// - Chọn giọng đọc miền Nam (Thục Đoan, Ái Hân, Adam, Mỹ Duyên, Đức Trí) + Nghe thử
/// - Giọng riêng cho lời thoại trong ngoặc kép
/// - Kho âm thanh nền thư giãn (Mưa, Suối, Lửa trại, Đêm tĩnh, Nhạc thiền)
/// - Tốc độ 0.5x – 2.0x lưu riêng từng cuốn + Hẹn giờ tắt ngủ (5–60 phút / Hết chương)
class LaziBookAudioSheet extends StatelessWidget {
  const LaziBookAudioSheet({
    super.key,
    required this.audio,
    required this.palette,
    this.currentBook,
    this.currentChapterIndex,
  });

  final LaziBookAudioController audio;
  final ReadingPalette palette;
  final Book? currentBook;
  final int? currentChapterIndex;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: audio,
      builder: (context, _) {
        final settings = audio.settings;
        final speed = audio.currentSpeed;
        final onnxProgress = audio.onnxProgress;
        final targetBook = currentBook ?? audio.activeBook;
        final targetChapterIdx = currentBook != null
            ? (currentChapterIndex ?? 0)
            : audio.activeChapterIndex;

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
            height: MediaQuery.of(context).size.height * 0.88,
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
                      padding: const EdgeInsets.fromLTRB(20, 12, 12, 8),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Icon(
                              Icons.graphic_eq_rounded,
                              color: palette.accent,
                              size: 26,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Phòng Audio Thiên Thư',
                                  style: TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w700,
                                    color: palette.textPrimary,
                                    height: 1.25,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  'Giọng đang chọn: ${audio.currentSpeakingVoice.name} • ${speed.toStringAsFixed(2)}x',
                                  style: TextStyle(
                                    fontSize: 14,
                                    height: 1.35,
                                    color: palette.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'Đóng Phòng Audio',
                            onPressed: () => Navigator.pop(context),
                            icon: Icon(
                              Icons.close_rounded,
                              size: 26,
                              color: palette.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (audio.statusBanner != null)
                      Container(
                        width: double.infinity,
                        margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: palette.accentSoft,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          audio.statusBanner!,
                          style: TextStyle(
                            fontSize: 14,
                            height: 1.4,
                            color: palette.accent,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    TabBar(
                      labelColor: palette.accent,
                      unselectedLabelColor: palette.textSecondary,
                      indicatorColor: palette.accent,
                      dividerColor: palette.divider,
                      labelPadding: const EdgeInsets.symmetric(horizontal: 6),
                      labelStyle: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                      ),
                      unselectedLabelStyle: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                      tabs: const [
                        Tab(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text('Giọng đọc'),
                          ),
                        ),
                        Tab(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text('Âm thanh nền'),
                          ),
                        ),
                        Tab(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text('Tốc độ & Hẹn giờ'),
                          ),
                        ),
                      ],
                    ),
                    Expanded(
                      child: TabBarView(
                        children: [
                          // TAB 1: Giọng đọc Thiên Thư — VieNeu-TTS ONNX (.onnx) 100% độc lập thiết bị
                          ListView(
                            padding: const EdgeInsets.fromLTRB(16, 16, 16, 36),
                            children: [
                              _buildOnnxInstallerCard(onnxProgress),
                              const SizedBox(height: 16),
                              _sectionLabel(
                                'Giọng Miền Nam • VieNeu-TTS .onnx (Chạy trực tiếp trên máy)',
                              ),
                              const SizedBox(height: 10),
                              ...onnxVoices.map(
                                (v) => _voiceTile(
                                  voice: v,
                                  selected: settings.primaryVoiceId == v.id,
                                  onSelect: () => audio.selectPrimaryVoice(v.id),
                                  onPreview: () => audio.previewVoice(v),
                                ),
                              ),
                              if (targetBook != null &&
                                  targetBook.chapters.isNotEmpty) ...[
                                const SizedBox(height: 10),
                                _buildOfflineChapterCacheCard(
                                  targetBook,
                                  targetChapterIdx.clamp(
                                    0,
                                    targetBook.chapters.length - 1,
                                  ),
                                ),
                              ],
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
                                            fontSize: 15.5,
                                            height: 1.35,
                                          ),
                                        ),
                                        subtitle: Padding(
                                          padding: const EdgeInsets.only(top: 4),
                                          child: Text(
                                            'Tự nhận diện lời thoại để đổi sang giọng thứ hai (Nam/Nữ miền Nam).',
                                            style: TextStyle(
                                              fontSize: 13.5,
                                              height: 1.4,
                                              color: palette.textSecondary,
                                            ),
                                          ),
                                        ),
                                        value: settings.enableDialogueVoice,
                                        activeThumbColor: palette.accent,
                                        onChanged: audio.toggleDialogueVoice,
                                      ),
                                      if (settings.enableDialogueVoice) ...[
                                        const SizedBox(height: 10),
                                        Wrap(
                                          spacing: 8,
                                          runSpacing: 8,
                                          children: onnxVoices.map((v) {
                                            final isDlg =
                                                settings.dialogueVoiceId == v.id;
                                            return ChoiceChip(
                                              label: Text(
                                                v.name,
                                                style: const TextStyle(
                                                  fontSize: 13.5,
                                                ),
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
                              const SizedBox(height: 18),
                              _sectionLabel(
                                'VieNeu-TTS Server 48kHz (Tùy chọn qua máy tính LAN)',
                              ),
                              const SizedBox(height: 10),
                              ...serverVoices.map(
                                (v) => _voiceTile(
                                  voice: v,
                                  selected: settings.primaryVoiceId == v.id,
                                  onSelect: () => audio.selectPrimaryVoice(v.id),
                                  onPreview: () => audio.previewVoice(v),
                                ),
                              ),
                              const SizedBox(height: 18),
                              _sectionLabel('Giọng dự phòng trên hệ điều hành'),
                              const SizedBox(height: 10),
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

                          // TAB 2: Không gian âm thanh nền thư giãn (100% ngoại tuyến)
                          ListView(
                            padding: const EdgeInsets.fromLTRB(16, 16, 16, 36),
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
                                  child: InkWell(
                                    onTap: () => audio.setAmbientSound(ambient),
                                    borderRadius: BorderRadius.circular(14),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 14,
                                        vertical: 12,
                                      ),
                                      child: Row(
                                        children: [
                                          Icon(
                                            _ambientIcon(ambient),
                                            size: 24,
                                            color: selected
                                                ? palette.accent
                                                : palette.textSecondary,
                                          ),
                                          const SizedBox(width: 14),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  ambient.label,
                                                  style: TextStyle(
                                                    fontSize: 16,
                                                    fontWeight: FontWeight.w700,
                                                    color: palette.textPrimary,
                                                  ),
                                                ),
                                                const SizedBox(height: 3),
                                                Text(
                                                  ambient.subtitle,
                                                  style: TextStyle(
                                                    fontSize: 13.5,
                                                    height: 1.4,
                                                    color: palette.textSecondary,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          if (selected) ...[
                                            const SizedBox(width: 8),
                                            Icon(
                                              Icons.check_circle_rounded,
                                              color: palette.accent,
                                              size: 24,
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              }),
                              const SizedBox(height: 12),
                              Text(
                                'Âm lượng tiếng nền: ${(settings.ambientVolume * 100).round()}%',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  color: palette.textPrimary,
                                ),
                              ),
                              Row(
                                children: [
                                  Icon(
                                    Icons.volume_down_rounded,
                                    color: palette.textSecondary,
                                  ),
                                  Expanded(
                                    child: Slider(
                                      value: settings.ambientVolume,
                                      min: 0.0,
                                      max: 0.85,
                                      activeColor: palette.accent,
                                      onChanged: audio.setAmbientVolume,
                                    ),
                                  ),
                                  Icon(
                                    Icons.volume_up_rounded,
                                    color: palette.textSecondary,
                                  ),
                                ],
                              ),
                              SwitchListTile(
                                contentPadding: EdgeInsets.zero,
                                title: Text(
                                  'Nhạc chuông nhẹ khi chuyển chương',
                                  style: TextStyle(
                                    fontSize: 15.5,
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
                            padding: const EdgeInsets.fromLTRB(16, 16, 16, 36),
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
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w600,
                                    color: palette.textPrimary,
                                  ),
                                ),
                                subtitle: Padding(
                                  padding: const EdgeInsets.only(top: 3),
                                  child: Text(
                                    'Trang sách tự chuyển mượt khi giọng đọc sang trang mới.',
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      height: 1.4,
                                      color: palette.textSecondary,
                                    ),
                                  ),
                                ),
                                value: settings.autoTurnPage,
                                activeThumbColor: palette.accent,
                                onChanged: (v) => audio.updateSettings(
                                  settings.copyWith(autoTurnPage: v),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Nghỉ giữa câu: ${settings.sentencePauseMs} ms (thấp = nối câu mượt hơn)',
                                style: TextStyle(
                                  fontSize: 14.5,
                                  height: 1.4,
                                  color: palette.textSecondary,
                                ),
                              ),
                              Slider(
                                value: settings.sentencePauseMs
                                    .toDouble()
                                    .clamp(0, 600),
                                min: 0,
                                max: 600,
                                divisions: 12,
                                activeColor: palette.accent,
                                onChanged: (v) => audio.updateSettings(
                                  settings.copyWith(sentencePauseMs: v.round()),
                                ),
                              ),
                              Text(
                                'Nghỉ giữa đoạn: ${settings.paragraphPauseMs} ms',
                                style: TextStyle(
                                  fontSize: 14.5,
                                  height: 1.4,
                                  color: palette.textSecondary,
                                ),
                              ),
                              Slider(
                                value: settings.paragraphPauseMs
                                    .toDouble()
                                    .clamp(80, 1000),
                                min: 80,
                                max: 1000,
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
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Icon(
                    isReady
                        ? Icons.verified_rounded
                        : Icons.memory_rounded,
                    size: 24,
                    color: palette.accent,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    isReady
                        ? 'VieNeu-TTS .onnx đã cài 100% trên thiết bị'
                        : 'Bộ mô hình VieNeu-TTS v3 Nano (.onnx)',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                      height: 1.35,
                      color: palette.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              message,
              style: TextStyle(
                fontSize: 14,
                height: 1.45,
                color: palette.textSecondary,
              ),
            ),
            if (busy) ...[
              const SizedBox(height: 10),
              LinearProgressIndicator(
                value: progress > 0 ? progress : null,
                minHeight: 5,
                backgroundColor: palette.divider,
                color: palette.accent,
              ),
            ] else if (!isReady) ...[
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: audio.installOnnxModels,
                  icon: const Icon(Icons.download_for_offline_rounded, size: 20),
                  label: const Text(
                    'Cài gói giọng .onnx (157 MB, dùng ngoại tuyến)',
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildOfflineChapterCacheCard(Book book, int chapterIndex) {
    final chapter = book.chapters[chapterIndex];
    final cached = audio.isChapterCachedOffline(book.id, chapterIndex);
    final downloading = audio.isDownloadingChapter;
    final progress = audio.chapterDownloadProgress;
    final voice = audio.primaryVoice;
    final speed = audio.settings.speedForBook(book.id);

    return Material(
      color: palette.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: cached
              ? palette.accent.withValues(alpha: 0.45)
              : palette.divider,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Icon(
                    cached
                        ? Icons.offline_pin_rounded
                        : Icons.cloud_download_outlined,
                    size: 23,
                    color: cached ? palette.accent : palette.textSecondary,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        cached
                            ? 'Chương này đã lưu sẵn âm thanh Offline'
                            : 'Tải sẵn âm thanh trọn chương',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15.5,
                          height: 1.35,
                          color: palette.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${chapter.title} • ${voice.name} (${speed.toStringAsFixed(2)}x)',
                        style: TextStyle(
                          fontSize: 13.5,
                          height: 1.4,
                          color: palette.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              downloading
                  ? (audio.chapterDownloadStatus ?? 'Đang chuẩn bị âm thanh...')
                  : cached
                      ? 'Phát lại mượt tuyệt đối 0% CPU AI, không hao pin và nghe mọi lúc kể cả khi tắt mạng.'
                      : 'Tổng hợp trước trọn chương vào máy để nghe đi nghe lại siêu nhẹ, không ngắt quãng và tiết kiệm pin.',
              style: TextStyle(
                fontSize: 13.5,
                height: 1.45,
                color: palette.textSecondary,
              ),
            ),
            if (downloading) ...[
              const SizedBox(height: 10),
              LinearProgressIndicator(
                value: progress > 0 ? progress : null,
                minHeight: 6,
                backgroundColor: palette.divider,
                color: palette.accent,
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Text(
                    '${(progress * 100).round()}%',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: palette.accent,
                    ),
                  ),
                  const Spacer(),
                  TextButton.icon(
                    onPressed: audio.cancelChapterDownload,
                    icon: const Icon(Icons.stop_circle_outlined, size: 18),
                    label: const Text('Hủy tải'),
                  ),
                ],
              ),
            ] else ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (!cached)
                    FilledButton.tonalIcon(
                      onPressed: () => audio.downloadChapterAudioOffline(
                        book: book,
                        chapterIndex: chapterIndex,
                      ),
                      icon: const Icon(Icons.download_done_rounded, size: 19),
                      label: const Text('Tải sẵn chương này'),
                    ),
                  if (cached)
                    OutlinedButton.icon(
                      onPressed: () => audio.clearChapterAudioOffline(
                        bookId: book.id,
                        chapterIndex: chapterIndex,
                      ),
                      icon: const Icon(Icons.delete_outline_rounded, size: 18),
                      label: const Text('Xóa bộ đệm chương này'),
                    ),
                ],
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
        fontSize: 15,
        height: 1.35,
        fontWeight: FontWeight.w700,
        color: palette.textSecondary,
      ),
    );
  }

  /// Thẻ giọng đọc thoáng rộng, hiện đầy đủ 100% tên giọng, nhãn công nghệ và mô tả — không bao giờ bị cắt hay nén chữ trên màn hình điện thoại.
  Widget _voiceTile({
    required VoiceProfile voice,
    required bool selected,
    required VoidCallback onSelect,
    required VoidCallback onPreview,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      color: selected ? palette.accentSoft : palette.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: selected
              ? palette.accent.withValues(alpha: 0.55)
              : palette.divider,
        ),
      ),
      child: InkWell(
        onTap: onSelect,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: 21,
                    backgroundColor: selected ? palette.accent : palette.divider,
                    foregroundColor: selected ? Colors.white : palette.textPrimary,
                    child: Icon(
                      voice.gender == 'Nam'
                          ? Icons.record_voice_over_rounded
                          : Icons.face_3_rounded,
                      size: 21,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          voice.name,
                          style: TextStyle(
                            fontSize: 16.5,
                            fontWeight: FontWeight.w700,
                            height: 1.3,
                            color: palette.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: palette.elevatedSurface,
                                borderRadius: BorderRadius.circular(7),
                                border: Border.all(color: palette.divider),
                              ),
                              child: Text(
                                voice.badge,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: palette.accent,
                                ),
                              ),
                            ),
                            Text(
                              '${voice.gender} • ${voice.region.label}',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w500,
                                color: palette.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (selected)
                    Padding(
                      padding: const EdgeInsets.only(left: 6, top: 2),
                      child: Icon(
                        Icons.check_circle_rounded,
                        color: palette.accent,
                        size: 22,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                voice.description,
                style: TextStyle(
                  fontSize: 14,
                  height: 1.45,
                  color: palette.textSecondary,
                ),
              ),
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerRight,
                child: OutlinedButton.icon(
                  onPressed: onPreview,
                  style: OutlinedButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                  ),
                  icon: const Icon(Icons.play_circle_outline_rounded, size: 19),
                  label: const Text('Nghe thử'),
                ),
              ),
            ],
          ),
        ),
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
