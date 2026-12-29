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
      expect(normalized, contains('Thi-thiên'));
      expect(normalized, contains('Giăng'));
      expect(normalized, isNot(contains('[1]')));
      expect(normalized, isNot(contains('²')));
    });
  });

  group('BookParserService', () {
    test('parses Markdown file into chapters and blocks', () async {
      const parser = BookParserService();
      const md = '# Chương Mở Đầu\n\nĐây là đoạn văn tiếng Việt có dấu.\n\n> Trích dẫn sâu lắng.';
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
    test('generates valid RIFF/WAVE bytes for every ambient preset and chime', () {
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
    test('paginates chapter and preserves active block index on font resize', () {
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

      final preservedPage = BookPaginator.findPageIndexForBlock(largeFontPages, 4);
      expect(largeFontPages[preservedPage].blockIndices, contains(4));
    });
  });

  group('LaziBookAudioController', () {
    test('builds queue, switches dialogue voice, saves per-book speed, and sets sleep timer', () async {
      final storage = LocalStorageService();
      final controller = LaziBookAudioController(
        storage: storage,
        enablePlatformPlugins: false,
      );
      await controller.init();

      final book = SampleBooksData.buildSampleBooks().first;
      await controller.playFromPosition(book: book, chapterIndex: 0, blockIndex: 3);
      expect(controller.isPlaying, isTrue);
      expect(controller.currentSentence, isNotNull);
      // Block 3 starts with a Vietnamese dialogue line in quotes -> switches to dialogueVoice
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

  testWidgets('App boots 4 tabs, opens Apple Books reader, Aa sheet, and LaziBook audio sheet',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const ChurchReadingApp(enableAudioPlatformPlugins: false),
    );
    await tester.pumpAndSettle();

    // 1. Verify 4 core tabs & Reading Now library screen
    expect(find.text('Thư viện'), findsWidgets);
    expect(find.text('Đọc sách'), findsOneWidget);
    expect(find.text('Cộng đồng'), findsOneWidget);
    expect(find.text('Tư liệu / Video'), findsOneWidget);
    expect(find.text('Nhập sách'), findsOneWidget);
    expect(find.text('Đang đọc'), findsOneWidget);

    // 2. Open Reader tab via "Đọc tiếp"
    await tester.tap(find.text('Đọc tiếp'));
    await tester.pumpAndSettle();
    expect(find.text('Mục lục'), findsOneWidget);
    expect(find.text('Aa'), findsOneWidget);

    // 3. Open Apple Books Aa Sheet & switch to Dark theme
    await tester.tap(find.text('Aa'));
    await tester.pumpAndSettle();
    expect(find.text('Chủ đề & Cài đặt chữ (Aa)'), findsOneWidget);
    await tester.tap(find.text('Tối'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Đóng Aa'));
    await tester.pumpAndSettle();

    // 4. Open LaziBook Audio Control Sheet
    await tester.tap(find.text('Âm thanh'));
    await tester.pumpAndSettle();
    expect(find.text('Phòng Audio LaziBook'), findsOneWidget);
    expect(find.text('Minh Triết'), findsOneWidget);
    expect(find.text('Mỹ Duyên'), findsOneWidget);
    await tester.tapAt(const Offset(20, 20));
    await tester.pumpAndSettle();

    // 5. Navigate to Community & Video tabs cleanly
    await tester.tap(find.text('Cộng đồng'));
    await tester.pumpAndSettle();
    expect(find.text('Nhóm nhỏ'), findsOneWidget);
    expect(find.text('Cầu thay'), findsOneWidget);
    expect(find.text('Đố Kinh Thánh'), findsOneWidget);

    await tester.tap(find.text('Tư liệu / Video'));
    await tester.pumpAndSettle();
    expect(find.text('Tư liệu & Video'), findsOneWidget);
  });
}
