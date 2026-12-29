import 'package:church_reading_app/core/constants/app_constants.dart';
import 'package:church_reading_app/core/theme/app_theme.dart';
import 'package:church_reading_app/services/community_repository.dart';
import 'package:church_reading_app/services/lazibook_audio_controller.dart';
import 'package:church_reading_app/services/library_repository.dart';
import 'package:church_reading_app/services/local_storage_service.dart';
import 'package:church_reading_app/services/resources_repository.dart';
import 'package:church_reading_app/services/sync_service.dart';
import 'package:church_reading_app/ui/main_shell.dart';
import 'package:material_ui/material_ui.dart';

class ChurchReadingApp extends StatefulWidget {
  const ChurchReadingApp({
    super.key,
    this.enableAudioPlatformPlugins = true,
  });

  final bool enableAudioPlatformPlugins;

  @override
  State<ChurchReadingApp> createState() => _ChurchReadingAppState();
}

class _ChurchReadingAppState extends State<ChurchReadingApp> {
  late final LocalStorageService _storage;
  late final SyncService _syncService;
  late final OfflineLibraryRepository _library;
  late final OfflineCommunityRepository _community;
  late final OfflineResourcesRepository _resources;
  late final LaziBookAudioController _audio;
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    _storage = LocalStorageService();
    _syncService = SyncService(storage: _storage);
    _library = OfflineLibraryRepository(
      storage: _storage,
      onDataChanged: _syncService.markLocalChange,
    );
    _community = OfflineCommunityRepository(
      storage: _storage,
      onDataChanged: _syncService.markLocalChange,
    );
    _resources = OfflineResourcesRepository(
      storage: _storage,
      onDataChanged: _syncService.markLocalChange,
    );
    _audio = LaziBookAudioController(
      storage: _storage,
      enablePlatformPlugins: widget.enableAudioPlatformPlugins,
      onListeningSecondsRecorded: (sec) {
        _library.addReadingSeconds(listenSeconds: sec);
      },
    );
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    await Future.wait([
      _syncService.init(),
      _library.init(),
      _community.init(),
      _resources.init(),
      _audio.init(),
    ]);
    if (mounted) {
      setState(() => _initialized = true);
    }
  }

  @override
  void dispose() {
    _audio.dispose();
    _library.dispose();
    _community.dispose();
    _resources.dispose();
    _syncService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([
        _library,
        _community,
        _resources,
        _syncService,
      ]),
      builder: (context, _) {
        final palette =
            ReadingPalette.fromPreset(_library.readerSettings.themePreset);

        return MaterialApp(
          title: AppConstants.appName,
          debugShowCheckedModeBanner: false,
          theme: AppTheme.buildTheme(palette),
          home: _initialized
              ? MainShell(
                  library: _library,
                  audio: _audio,
                  community: _community,
                  resources: _resources,
                  syncService: _syncService,
                  storage: _storage,
                  palette: palette,
                )
              : Scaffold(
                  backgroundColor: palette.background,
                  body: Center(
                    child: CircularProgressIndicator(color: palette.accent),
                  ),
                ),
        );
      },
    );
  }
}
