import 'package:church_reading_app/core/theme/app_theme.dart';
import 'package:church_reading_app/models/book.dart';
import 'package:church_reading_app/services/community_repository.dart';
import 'package:church_reading_app/services/lazibook_audio_controller.dart';
import 'package:church_reading_app/services/library_repository.dart';
import 'package:church_reading_app/services/local_storage_service.dart';
import 'package:church_reading_app/services/resources_repository.dart';
import 'package:church_reading_app/services/sync_service.dart';
import 'package:church_reading_app/services/vieneu_onnx_bridge.dart';
import 'package:church_reading_app/ui/audio/global_mini_player.dart';
import 'package:church_reading_app/ui/community/community_screen.dart';
import 'package:church_reading_app/ui/library/library_screen.dart';
import 'package:church_reading_app/ui/library/quotes_notebook_screen.dart';
import 'package:church_reading_app/ui/reader/reader_screen.dart';
import 'package:church_reading_app/ui/resources/resources_screen.dart';
import 'package:church_reading_app/ui/settings/settings_profile_screen.dart';
import 'package:material_ui/material_ui.dart';

/// Khung điều hướng chính với thanh taskbar gọn rõ:
/// - 3 tab chính: Thư viện • Cộng đồng • Tư liệu / Video
/// - Đọc sách mở ra thành cửa sổ toàn màn hình riêng khi bấm vào cuốn sách (giống Apple Books).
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

  void _openBookWindow(
    Book book, {
    bool autoPlayAudio = false,
    int? chapterIndex,
    int? blockIndex,
  }) {
    widget.library.selectBook(book.id);
    if (autoPlayAudio) {
      VieNeuOnnxBridge.unlockAudio();
      final saved = widget.library.progressMap[book.id];
      widget.audio.playFromPosition(
        book: book,
        chapterIndex: chapterIndex ?? saved?.chapterIndex ?? 0,
        blockIndex: blockIndex ?? saved?.blockIndex ?? 0,
      );
    }
    Navigator.of(context).push(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 260),
        reverseTransitionDuration: const Duration(milliseconds: 220),
        pageBuilder: (ctx, _, _) => AnimatedBuilder(
          animation: Listenable.merge([
            widget.library,
            widget.community,
            widget.resources,
          ]),
          builder: (innerCtx, _) => ReaderScreen(
            library: widget.library,
            audio: widget.audio,
            community: widget.community,
            resources: widget.resources,
            palette: ReadingPalette.fromPreset(
              widget.library.readerSettings.themePreset,
            ),
            initialChapterIndex: chapterIndex,
            initialBlockIndex: blockIndex,
            onBackToLibrary: () => Navigator.of(innerCtx).maybePop(),
          ),
        ),
        transitionsBuilder: (_, animation, _, child) {
          final curved = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          );
          return FadeTransition(
            opacity: curved,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.04),
                end: Offset.zero,
              ).animate(curved),
              child: child,
            ),
          );
        },
      ),
    );
  }

  void _openQuotesNotebook() {
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => AnimatedBuilder(
          animation: Listenable.merge([widget.library, widget.community]),
          builder: (ctx, _) => QuotesNotebookScreen(
            library: widget.library,
            community: widget.community,
            palette: ReadingPalette.fromPreset(
              widget.library.readerSettings.themePreset,
            ),
            onJumpToBookPosition: (book, chIdx, bIdx) => _openBookWindow(
              book,
              chapterIndex: chIdx,
              blockIndex: bIdx,
            ),
          ),
        ),
      ),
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
            community: widget.community,
            resources: widget.resources,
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
                onOpenBook: (book) => _openBookWindow(book),
                onOpenBookAt: (book, chIdx, bIdx) => _openBookWindow(
                  book,
                  chapterIndex: chIdx,
                  blockIndex: bIdx,
                ),
                onListenBook: (book) =>
                    _openBookWindow(book, autoPlayAudio: true),
                onOpenQuotesNotebook: _openQuotesNotebook,
                onOpenSettings: _openSettings,
              ),
              CommunityScreen(
                community: widget.community,
                palette: palette,
              ),
              ResourcesScreen(
                resources: widget.resources,
                palette: palette,
                onReturnToReader: () =>
                    _openBookWindow(widget.library.currentBook),
              ),
            ],
          ),

          // Mini-Player thu gọn nổi khi đang nghe sách ở ngoài màn hình đọc
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: GlobalMiniPlayer(
              audio: widget.audio,
              palette: palette,
              onTapOpenReader: () =>
                  _openBookWindow(widget.audio.activeBook ?? widget.library.currentBook),
            ),
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        height: 68,
        selectedIndex: _selectedIndex,
        onDestinationSelected: (idx) => setState(() => _selectedIndex = idx),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.auto_stories_outlined, size: 25),
            selectedIcon: Icon(Icons.auto_stories_rounded, size: 25),
            label: 'Thư viện',
          ),
          NavigationDestination(
            icon: Icon(Icons.groups_outlined, size: 25),
            selectedIcon: Icon(Icons.groups_rounded, size: 25),
            label: 'Cộng đồng',
          ),
          NavigationDestination(
            icon: Icon(Icons.ondemand_video_outlined, size: 25),
            selectedIcon: Icon(Icons.ondemand_video_rounded, size: 25),
            label: 'Tư liệu / Video',
          ),
        ],
      ),
    );
  }
}
