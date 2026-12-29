import 'package:church_reading_app/core/theme/app_theme.dart';
import 'package:church_reading_app/models/book.dart';
import 'package:church_reading_app/services/community_repository.dart';
import 'package:church_reading_app/services/lazibook_audio_controller.dart';
import 'package:church_reading_app/services/library_repository.dart';
import 'package:church_reading_app/services/local_storage_service.dart';
import 'package:church_reading_app/services/resources_repository.dart';
import 'package:church_reading_app/services/sync_service.dart';
import 'package:church_reading_app/ui/audio/global_mini_player.dart';
import 'package:church_reading_app/ui/community/community_screen.dart';
import 'package:church_reading_app/ui/library/library_screen.dart';
import 'package:church_reading_app/ui/reader/reader_screen.dart';
import 'package:church_reading_app/ui/resources/resources_screen.dart';
import 'package:church_reading_app/ui/settings/settings_profile_screen.dart';
import 'package:material_ui/material_ui.dart';

/// Khung điều hướng 4 tab chính chuẩn MVP_SPEC.md:
/// 0: Thư viện • 1: Đọc sách • 2: Cộng đồng • 3: Tư liệu / Video
/// + Thanh GlobalMiniPlayer nổi xuyên suốt khi đang nghe sách.
class MainShell extends StatefulWidget {
  const MainShell({
    super.key,
    required this.library,
    required this.audio,
    required this.community,
    required this.resources,
    required this.syncService,
    required this.storage,
    required this.palette,
  });

  final LibraryRepository library;
  final LaziBookAudioController audio;
  final CommunityRepository community;
  final ResourcesRepository resources;
  final SyncService syncService;
  final LocalStorageService storage;
  final ReadingPalette palette;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _selectedIndex = 0;

  void _openBookInReader(Book book) {
    widget.library.selectBook(book.id);
    setState(() => _selectedIndex = 1);
  }

  void _listenBookInReader(Book book) {
    widget.library.selectBook(book.id);
    final saved = widget.library.progressMap[book.id];
    setState(() => _selectedIndex = 1);
    widget.audio.playFromPosition(
      book: book,
      chapterIndex: saved?.chapterIndex ?? 0,
      blockIndex: saved?.blockIndex ?? 0,
    );
  }

  void _openSettings() {
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => AnimatedBuilder(
          animation: Listenable.merge([
            widget.library,
            widget.audio,
            widget.syncService,
          ]),
          builder: (ctx, _) => SettingsProfileScreen(
            library: widget.library,
            audio: widget.audio,
            syncService: widget.syncService,
            storage: widget.storage,
            palette: ReadingPalette.fromPreset(
              widget.library.readerSettings.themePreset,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = widget.palette;

    return Scaffold(
      backgroundColor: palette.background,
      body: Stack(
        children: [
          IndexedStack(
            index: _selectedIndex,
            children: [
              LibraryScreen(
                library: widget.library,
                audio: widget.audio,
                palette: palette,
                onOpenBook: _openBookInReader,
                onListenBook: _listenBookInReader,
                onOpenSettings: _openSettings,
              ),
              ReaderScreen(
                library: widget.library,
                audio: widget.audio,
                community: widget.community,
                resources: widget.resources,
                palette: palette,
                onBackToLibrary: () => setState(() => _selectedIndex = 0),
              ),
              CommunityScreen(
                community: widget.community,
                palette: palette,
              ),
              ResourcesScreen(
                resources: widget.resources,
                palette: palette,
                onReturnToReader: () => setState(() => _selectedIndex = 1),
              ),
            ],
          ),

          // Persistent LaziBook Global Mini-Player when away from Reader tab
          if (_selectedIndex != 1)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: GlobalMiniPlayer(
                audio: widget.audio,
                palette: palette,
                onTapOpenReader: () => setState(() => _selectedIndex = 1),
              ),
            ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (idx) => setState(() => _selectedIndex = idx),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.auto_stories_outlined),
            selectedIcon: Icon(Icons.auto_stories_rounded),
            label: 'Thư viện',
          ),
          NavigationDestination(
            icon: Icon(Icons.menu_book_outlined),
            selectedIcon: Icon(Icons.menu_book_rounded),
            label: 'Đọc sách',
          ),
          NavigationDestination(
            icon: Icon(Icons.groups_outlined),
            selectedIcon: Icon(Icons.groups_rounded),
            label: 'Cộng đồng',
          ),
          NavigationDestination(
            icon: Icon(Icons.ondemand_video_outlined),
            selectedIcon: Icon(Icons.ondemand_video_rounded),
            label: 'Tư liệu / Video',
          ),
        ],
      ),
    );
  }
}
