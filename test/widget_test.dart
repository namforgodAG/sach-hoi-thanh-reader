import 'dart:convert';
import 'dart:typed_data';

import 'package:church_reading_app/app.dart';
import 'package:church_reading_app/core/utils/text_utils.dart';
import 'package:church_reading_app/models/audio_models.dart';
import 'package:church_reading_app/models/book.dart';
import 'package:church_reading_app/models/reader_settings.dart';
import 'package:church_reading_app/services/ambient_sound_service.dart';
import 'package:church_reading_app/services/book_parser_service.dart';
import 'package:church_reading_app/services/lazibook_audio_controller.dart';
import 'package:church_reading_app/services/local_storage_service.dart';
import 'package:church_reading_app/services/sample_books_data.dart';
import 'package:church_reading_app/ui/audio/global_mini_player.dart';
import 'package:church_reading_app/ui/audio/lazibook_player_bar.dart';
import 'package:church_reading_app/ui/reader/page_curl_renderer.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('TextUtils & LaziBook dialogue detection', () {
    test('splits Vietnamese sentences and detects quoted dialogue', () {
      const sample =
          '“Thầy ơi, chúng ta chết mất sao?” Tiếng kêu vang lên. Chúa mỉm cười đáp.';
      final sentences = TextUtils.splitBlockIntoSentences(
        text: sample,
        chapterIndex: 0,
        blockIndex: 1,
      );
      expect(sentences.length, 3);
      expect(sentences[0].isDialogue, isTrue);
      expect(sentences[1].isDialogue, isFalse);
    });

    test('normalizes footnotes and scripture abbreviations for TTS', () {
      final normalized =
          TextUtils.normalizeForTts('Hãy xem Tv. 46:10[1] và Gi. 14:27².');
      expect(normalized, contains('Thi thiên đoạn bốn mươi sáu câu mười'));
      expect(normalized, contains('Giăng đoạn mười bốn câu hai mươi bảy'));
      expect(normalized, isNot(contains('[1]')));
      expect(normalized, isNot(contains('²')));
    });
  });

  group('BookParserService', () {
    test('parses Markdown file into chapters, blocks, and footnotes', () async {
      const parser = BookParserService();
      const md =
          '# Chương Mở Đầu\n\nĐây là đoạn văn tiếng Việt có dấu[^1].\n\n> Trích dẫn sâu lắng.\n\n[^1]: Nội dung chú thích đầy đủ để hiện trong popup.';
      final book = await parser.parseBytes(
        bytes: Uint8List.fromList(utf8.encode(md)),
        fileName: 'bai_hoc_nhom.md',
      );
      expect(book.title, 'bai hoc nhom');
      expect(book.sourceFormat, 'MD');
      expect(book.chapters.length, 1);
      expect(book.chapters.first.blocks.length, 3);
      expect(book.footnotes['fn1']?.plainText,
          'Nội dung chú thích đầy đủ để hiện trong popup.');
    });

    test('throws clear Vietnamese error on unsupported extension', () async {
      const parser = BookParserService();
      expect(
        () => parser.parseBytes(
          bytes: Uint8List.fromList([1, 2, 3]),
          fileName: 'demo.xyz',
        ),
        throwsA(isA<BookImportException>()),
      );
    });
  });

  group('AmbientSoundService WAV synthesis', () {
    test('generates valid RIFF/WAVE bytes for every ambient preset and chime',
        () {
      for (final preset in AmbientSoundType.values) {
        if (preset == AmbientSoundType.none) continue;
        final wav = AmbientSoundService.generateLoopWav(
          preset,
          durationSeconds: 0.5,
        );
        expect(wav.length, greaterThan(44));
        expect(String.fromCharCodes(wav.sublist(0, 4)), 'RIFF');
        expect(String.fromCharCodes(wav.sublist(8, 12)), 'WAVE');
      }
      final chime = AmbientSoundService.generateChimeWav();
      expect(String.fromCharCodes(chime.sublist(0, 4)), 'RIFF');
    });
  });

  group('Apple Books BookPaginator', () {
    test(
        'paginates chapter strictly into 1 screen per device and preserves active block index on font resize',
        () {
      final book = SampleBooksData.buildSampleBooks().first;
      final chapter = book.chapters.first;

      final smallFontPages = BookPaginator.paginateChapter(
        chapter: chapter,
        pageWidth: 380,
        pageHeight: 560,
        settings: const ReaderSettings(fontSize: 16),
      );
      final largeFontPages = BookPaginator.paginateChapter(
        chapter: chapter,
        pageWidth: 380,
        pageHeight: 560,
        settings: const ReaderSettings(fontSize: 26),
      );

      expect(smallFontPages, isNotEmpty);
      expect(largeFontPages.length, greaterThanOrEqualTo(smallFontPages.length));

      final preservedPage =
          BookPaginator.findPageIndexForBlock(largeFontPages, 4);
      expect(largeFontPages[preservedPage].blockIndices, contains(4));

      // Verify a very long paragraph splits cleanly across multiple single-screen pages on a compact phone
      final longParagraph = List.filled(
        45,
        'Đức Chúa Trời là nơi nương náu và sức mạnh của chúng ta, Ngài sẵn giúp đỡ trong cơn gian truân.',
      ).join(' ');
      final longChapter = BookChapter(
        id: 'ch_long',
        title: 'Đoạn dài',
        blocks: [
          ContentBlock(
            id: 'b_long',
            type: ContentBlockType.paragraph,
            text: longParagraph,
          ),
        ],
      );
      final splitPages = BookPaginator.paginateChapter(
        chapter: longChapter,
        pageWidth: 360,
        pageHeight: 520,
        settings: const ReaderSettings(fontSize: 20),
      );
      expect(splitPages.length, greaterThan(2));
      expect(splitPages[0].fragments.first.isContinuation, isFalse);
      expect(splitPages[1].fragments.first.isContinuation, isTrue);
    });
  });

  group('LaziBookAudioController with VieNeu ONNX Southern voices', () {
    test(
        'defaults to Thục Đoan VieNeu ONNX on-device voice & Adam dialogue voice, saves speed & sleep timer',
        () async {
      final storage = LocalStorageService();
      final controller = LaziBookAudioController(
        storage: storage,
        enablePlatformPlugins: false,
      );
      await controller.init();

      expect(controller.primaryVoice.engine, VoiceEngineType.onnxOffline);
      expect(controller.primaryVoice.onnxVoiceKey, 'thuc_doan');
      expect(controller.primaryVoice.name, contains('Thục Đoan'));
      expect(controller.dialogueVoice.onnxVoiceKey, 'adam');

      final book = SampleBooksData.buildSampleBooks().first;
      await controller.playFromPosition(
        book: book,
        chapterIndex: 0,
        blockIndex: 3,
      );
      expect(controller.isPlaying, isTrue);
      expect(controller.currentSentence, isNotNull);
      expect(controller.currentSentence!.isDialogue, isTrue);
      expect(controller.currentSpeakingVoice.id, controller.dialogueVoice.id);

      await controller.setSpeedForActiveBook(1.4);
      expect(controller.currentSpeed, closeTo(1.4, 0.001));

      controller.setSleepTimerEndOfChapter();
      expect(controller.sleepTimerMode, SleepTimerMode.endOfChapter);
      expect(controller.sleepTimerBadgeLabel, 'Hết chương');

      await controller.stop();
      expect(controller.isPlaying, isFalse);
      controller.dispose();
    });

    test('responds to Lock Screen & Dynamic Island remote actions', () async {
      final storage = LocalStorageService();
      final controller = LaziBookAudioController(
        storage: storage,
        enablePlatformPlugins: false,
      );
      await controller.init();

      final book = SampleBooksData.buildSampleBooks().first;
      await controller.playFromPosition(book: book, chapterIndex: 0);
      expect(controller.isPlaying, isTrue);
      expect(controller.backgroundBridge.metadata, isNotNull);
      expect(controller.backgroundBridge.metadata!.isPlaying, isTrue);
      expect(
        controller.backgroundBridge.metadata!.artworkPath,
        contains('cover_an_dien_tinh_lang.png'),
      );

      final initialQueueIndex = controller.queueIndex;
      controller.backgroundBridge.dispatchRemoteAction('next');
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(controller.queueIndex, initialQueueIndex + 1);

      controller.backgroundBridge.dispatchRemoteAction('previous');
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(controller.queueIndex, initialQueueIndex);

      controller.backgroundBridge.dispatchRemoteAction('pause');
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(controller.isPlaying, isFalse);
      expect(controller.backgroundBridge.metadata!.isPlaying, isFalse);

      controller.backgroundBridge.dispatchRemoteAction('play');
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(controller.isPlaying, isTrue);

      controller.backgroundBridge.dispatchRemoteAction('stop');
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(controller.isPlaying, isFalse);
      expect(controller.backgroundBridge.metadata, isNull);
      controller.dispose();
    });
  });

  testWidgets(
      'Compact taskbar, Reader single-screen page-turn, Footnote popup displays full content, Thục Đoan ONNX voice ready',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const ChurchReadingApp(enableAudioPlatformPlugins: false),
    );
    await tester.pumpAndSettle();

    // 1. Compact 3-tab shell & Library audio mini-player is hidden when not listening
    expect(find.text('Thư viện'), findsWidgets);
    expect(find.text('Cộng đồng'), findsOneWidget);
    expect(find.text('Tư liệu / Video'), findsOneWidget);
    expect(find.text('Nhập sách'), findsOneWidget);
    expect(find.byType(GlobalMiniPlayer), findsOneWidget);
    expect(find.byTooltip('Đóng trình phát'), findsNothing);

    // 2. Tap "Đọc tiếp" -> opens Reader as dedicated full-screen window (strict 1-screen page, NO SingleChildScrollView)
    await tester.tap(find.text('Đọc tiếp'));
    await tester.pumpAndSettle();
    expect(find.text('Mục lục'), findsOneWidget);
    expect(find.text('Aa'), findsOneWidget);
    expect(find.byType(SingleChildScrollView), findsNothing);

    // 2b. Tap footnote "1" -> FootnotePopup displays real footnote text cleanly
    final fnFinder = find.text('1');
    if (fnFinder.evaluate().isNotEmpty) {
      await tester.tap(fnFinder.first);
      await tester.pumpAndSettle();
      expect(find.textContaining('Dietrich Bonhoeffer'), findsOneWidget);
      await tester.tap(find.byTooltip('Đóng'));
      await tester.pumpAndSettle();
    }

    // 3. Tap "Nghe sách" -> starts playing AND hides LaziBookPlayerBar taskbar
    await tester.tap(find.text('Nghe sách'));
    await tester.pump(const Duration(milliseconds: 150));
    expect(find.byType(LaziBookPlayerBar), findsNothing);
    expect(find.text('Tạm dừng'), findsWidgets);

    // 4. Open LaziBook Audio Sheet -> verify Thục Đoan ONNX voice is #1
    await tester.tap(find.text('Âm thanh'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    expect(find.text('Phòng Audio LaziBook'), findsOneWidget);
    expect(find.text('Thục Đoan (Nữ Miền Nam)'), findsOneWidget);
    await tester.tap(find.byTooltip('Đóng Phòng Audio'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));

    // 5. Return to Library while actively playing -> mini-player appears
    await tester.tap(find.byTooltip('Về Thư viện'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    expect(find.text('Đang đọc'), findsOneWidget);
    expect(find.byTooltip('Đóng trình phát'), findsOneWidget);

    // 6. Tap Pause on Library mini-player -> mini-player immediately hides!
    await tester.tap(
      find.descendant(
        of: find.byType(GlobalMiniPlayer),
        matching: find.byTooltip('Tạm dừng'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byTooltip('Đóng trình phát'), findsNothing);
    expect(
      find.descendant(
        of: find.byType(GlobalMiniPlayer),
        matching: find.byType(SizedBox),
      ),
      findsOneWidget,
    );
  });
}
