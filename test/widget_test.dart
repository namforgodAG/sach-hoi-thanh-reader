import 'dart:convert';
import 'dart:typed_data';

import 'package:church_reading_app/app.dart';
import 'package:church_reading_app/core/utils/text_utils.dart';
import 'package:church_reading_app/models/audio_models.dart';
import 'package:church_reading_app/models/reader_settings.dart';
import 'package:church_reading_app/services/ambient_sound_service.dart';
import 'package:church_reading_app/services/book_parser_service.dart';
import 'package:church_reading_app/services/lazibook_audio_controller.dart';
import 'package:church_reading_app/services/local_storage_service.dart';
import 'package:church_reading_app/services/sample_books_data.dart';
import 'package:church_reading_app/ui/audio/lazibook_player_bar.dart';
import 'package:church_reading_app/ui/reader/page_curl_renderer.dart';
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
    test('parses Markdown file into chapters and blocks', () async {
      const parser = BookParserService();
      const md =
          '# Chương Mở Đầu\n\nĐây là đoạn văn tiếng Việt có dấu.\n\n> Trích dẫn sâu lắng.';
      final book = await parser.parseBytes(
        bytes: Uint8List.fromList(utf8.encode(md)),
        fileName: 'bai_hoc_nhom.md',
      );
      expect(book.title, 'bai hoc nhom');
      expect(book.sourceFormat, 'MD');
      expect(book.chapters.length, 1);
      expect(book.chapters.first.blocks.length, 3);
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
    test('paginates chapter and preserves active block index on font resize',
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
    });
  });

  group('LaziBookAudioController with VieNeu ONNX Southern voices', () {
    test(
        'defaults to VieNeu ONNX Southern Female & Male dialogue voice, saves speed & sleep timer',
        () async {
      final storage = LocalStorageService();
      final controller = LaziBookAudioController(
        storage: storage,
        enablePlatformPlugins: false,
      );
      await controller.init();

      expect(controller.primaryVoice.engine, VoiceEngineType.onnxOffline);
      expect(controller.primaryVoice.onnxVoiceKey, 'ai_han');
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
  });

  testWidgets(
      'Compact taskbar, Reader opens as window from Library, audio bar hides on Listen, VieNeu ONNX sheet opens',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const ChurchReadingApp(enableAudioPlatformPlugins: false),
    );
    await tester.pumpAndSettle();

    // 1. Compact 3-tab shell (Reader opens as window, not permanent bottom tab)
    expect(find.text('Thư viện'), findsWidgets);
    expect(find.text('Cộng đồng'), findsOneWidget);
    expect(find.text('Tư liệu / Video'), findsOneWidget);
    expect(find.text('Nhập sách'), findsOneWidget);

    // 2. Tap "Đọc tiếp" -> opens Reader as dedicated full-screen window
    await tester.tap(find.text('Đọc tiếp'));
    await tester.pumpAndSettle();
    expect(find.text('Mục lục'), findsOneWidget);
    expect(find.text('Aa'), findsOneWidget);

    // 3. Tap "Nghe sách" -> starts playing AND hides LaziBookPlayerBar taskbar
    await tester.tap(find.text('Nghe sách'));
    await tester.pump(const Duration(milliseconds: 150));
    expect(find.byType(LaziBookPlayerBar), findsNothing);
    expect(find.text('Tạm dừng'), findsWidgets);

    // 4. Open LaziBook Audio Sheet -> verify VieNeu ONNX Southern Male & Female voices
    await tester.tap(find.text('Âm thanh'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    expect(find.text('Phòng Audio LaziBook'), findsOneWidget);
    expect(find.text('Ái Hân (Nữ Miền Nam)'), findsOneWidget);
    await tester.dragFrom(const Offset(400, 460), const Offset(0, -260));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('Adam (Nam Miền Nam)'), findsOneWidget);
    await tester.tap(find.byTooltip('Đóng Phòng Audio'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));

    // Pause audio so periodic word ticker stops cleanly before ending test
    await tester.tap(find.text('Tạm dừng').first);
    await tester.pumpAndSettle();

    // 5. Close Reader window back to Library
    await tester.tap(find.byTooltip('Về Thư viện'));
    await tester.pumpAndSettle();
    expect(find.text('Đang đọc'), findsOneWidget);
  });
}
