import 'package:church_reading_app/core/theme/app_theme.dart';
import 'package:church_reading_app/core/utils/text_utils.dart';
import 'package:church_reading_app/models/annotation.dart';
import 'package:church_reading_app/models/book.dart';
import 'package:church_reading_app/models/reader_settings.dart';
import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

/// Hiển thị từng khối nội dung chuẩn Apple Books + tô sáng câu/từ đang nghe chuẩn LaziBook:
/// - Thẻ `<p>` căn đều hai bên và thụt đầu dòng chuẩn file gốc
/// - Blockquote, Khung Kinh Thánh (scriptureBox), Thơ, Tham khảo chọn lọc học thuật
/// - Hình ảnh PNG hiển thị trực tiếp KHÔNG khung/viền, KHÔNG tên file, nền đồng nhất Sáng/Sepia/Tối
/// - Số chú thích 1, 2, 3 nhô nhẹ sát chữ, không ngoặc vuông, không gạch chân
/// - Tô sáng câu & từ theo thời gian thực khi nghe Audio LaziBook
class ContentBlockWidget extends StatelessWidget {
  const ContentBlockWidget({
    super.key,
    required this.block,
    required this.blockIndex,
    required this.chapterIndex,
    required this.palette,
    required this.settings,
    required this.footnotes,
    required this.highlights,
    required this.activeSentence,
    required this.activeWordStart,
    required this.activeWordEnd,
    required this.onFootnoteTap,
    required this.onBlockActionTap,
    required this.onListenFromBlock,
  });

  final ContentBlock block;
  final int blockIndex;
  final int chapterIndex;
  final ReadingPalette palette;
  final ReaderSettings settings;
  final Map<String, BookFootnote> footnotes;
  final List<TextHighlight> highlights;
  final SpokenSentence? activeSentence;
  final int activeWordStart;
  final int activeWordEnd;
  final void Function(BookFootnote footnote) onFootnoteTap;
  final void Function(ContentBlock block, int blockIndex) onBlockActionTap;
  final void Function(int blockIndex, int sentenceIndex) onListenFromBlock;

  TextStyle _baseTextStyle({
    double sizeDelta = 0,
    FontWeight weight = FontWeight.w400,
    FontStyle fontStyle = FontStyle.normal,
    Color? color,
  }) {
    return TextStyle(
      fontFamily: settings.fontFamily.fontFamilyName,
      fontFamilyFallback: settings.fontFamily.fallbackFonts,
      fontSize: (settings.fontSize + sizeDelta).clamp(13.0, 36.0),
      height: settings.lineHeight,
      fontWeight: weight,
      fontStyle: fontStyle,
      color: color ?? palette.textPrimary,
    );
  }

  TextAlign get _paragraphAlign => settings.textAlign == ReaderTextAlignMode.justify
      ? TextAlign.justify
      : TextAlign.left;

  bool get _isAudioActiveHere =>
      activeSentence != null &&
      activeSentence!.chapterIndex == chapterIndex &&
      activeSentence!.blockIndex == blockIndex;

  @override
  Widget build(BuildContext context) {
    switch (block.type) {
      case ContentBlockType.divider:
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 18),
          child: Center(
            child: Container(
              width: 72,
              height: 1.5,
              color: palette.divider,
            ),
          ),
        );

      case ContentBlockType.image:
        return _buildCleanImage();

      case ContentBlockType.heading1:
        return Padding(
          padding: const EdgeInsets.only(top: 10, bottom: 18),
          child: GestureDetector(
            onTap: () => onBlockActionTap(block, blockIndex),
            child: Text(
              block.text,
              textAlign: block.centered ? TextAlign.center : TextAlign.left,
              style: _baseTextStyle(
                sizeDelta: 5,
                weight: FontWeight.w700,
              ).copyWith(height: 1.3),
            ),
          ),
        );

      case ContentBlockType.heading2:
        return Padding(
          padding: const EdgeInsets.only(top: 18, bottom: 10),
          child: GestureDetector(
            onTap: () => onBlockActionTap(block, blockIndex),
            child: Text(
              block.text,
              style: _baseTextStyle(
                sizeDelta: 2.5,
                weight: FontWeight.w700,
              ).copyWith(height: 1.35),
            ),
          ),
        );

      case ContentBlockType.heading3:
        return Padding(
          padding: const EdgeInsets.only(top: 14, bottom: 8),
          child: Text(
            block.text,
            style: _baseTextStyle(
              sizeDelta: 1,
              weight: FontWeight.w600,
            ),
          ),
        );

      case ContentBlockType.scriptureBox:
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: GestureDetector(
            onLongPress: () => onBlockActionTap(block, blockIndex),
            onDoubleTap: () => onListenFromBlock(blockIndex, 0),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
              decoration: BoxDecoration(
                color: _isAudioActiveHere
                    ? palette.audioHighlightBg
                    : palette.scriptureBg,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: palette.scriptureBorder, width: 1),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildSpokenOrRichText(
                    style: _baseTextStyle(
                      sizeDelta: -0.5,
                      fontStyle: FontStyle.italic,
                    ),
                    textAlign: TextAlign.left,
                    indent: false,
                  ),
                  if (block.reference != null &&
                      block.reference!.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Align(
                      alignment: Alignment.centerRight,
                      child: Text(
                        '— ${block.reference!}',
                        style: _baseTextStyle(
                          sizeDelta: -2.5,
                          weight: FontWeight.w700,
                          color: palette.accent,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );

      case ContentBlockType.blockquote:
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: GestureDetector(
            onLongPress: () => onBlockActionTap(block, blockIndex),
            onDoubleTap: () => onListenFromBlock(blockIndex, 0),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(16, 12, 14, 12),
              decoration: BoxDecoration(
                color: _isAudioActiveHere
                    ? palette.audioHighlightBg
                    : palette.blockquoteBg,
                border: Border(
                  left: BorderSide(
                    color: palette.blockquoteBorder,
                    width: 3.2,
                  ),
                ),
                borderRadius: const BorderRadius.horizontal(
                  right: Radius.circular(10),
                ),
              ),
              child: _buildSpokenOrRichText(
                style: _baseTextStyle(
                  sizeDelta: -0.5,
                  fontStyle: FontStyle.italic,
                  color: palette.textSecondary,
                ),
                textAlign: TextAlign.left,
                indent: false,
              ),
            ),
          ),
        );

      case ContentBlockType.poetry:
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
          child: GestureDetector(
            onLongPress: () => onBlockActionTap(block, blockIndex),
            onDoubleTap: () => onListenFromBlock(blockIndex, 0),
            child: _buildSpokenOrRichText(
              style: _baseTextStyle(
                sizeDelta: -0.5,
                fontStyle: FontStyle.italic,
              ),
              textAlign: TextAlign.left,
              indent: false,
            ),
          ),
        );

      case ContentBlockType.bibliography:
        // Tham khảo chọn lọc chuẩn học thuật: thụt lề treo (hanging indent) + in nghiêng tên tác phẩm
        return Padding(
          padding: const EdgeInsets.only(left: 20, bottom: 10),
          child: GestureDetector(
            onLongPress: () => onBlockActionTap(block, blockIndex),
            child: Transform.translate(
              offset: const Offset(-12, 0),
              child: _buildSpokenOrRichText(
                style: _baseTextStyle(sizeDelta: -2),
                textAlign: TextAlign.left,
                indent: false,
              ),
            ),
          ),
        );

      case ContentBlockType.paragraph:
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: GestureDetector(
            onLongPress: () => onBlockActionTap(block, blockIndex),
            onDoubleTap: () => onListenFromBlock(blockIndex, 0),
            child: _buildSpokenOrRichText(
              style: _baseTextStyle(),
              textAlign: block.centered ? TextAlign.center : _paragraphAlign,
              indent: block.indentFirstLine && !block.centered,
            ),
          ),
        );
    }
  }

  /// Hình ảnh hiển thị trực tiếp không viền/khung, không tên file, nền đồng nhất theo Sáng/Sepia/Tối.
  Widget _buildCleanImage() {
    final bytes = block.decodedImageBytes;
    Widget? img;
    if (bytes != null) {
      img = Image.memory(
        bytes,
        fit: BoxFit.contain,
        color: palette.preset.isDark ? palette.background : null,
        colorBlendMode: palette.preset.isDark ? BlendMode.screen : null,
      );
    } else if (block.imageAssetPath != null) {
      img = Image.asset(block.imageAssetPath!, fit: BoxFit.contain);
    }
    if (img == null) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Center(
        child: ColorFiltered(
          colorFilter: palette.preset == ReadingThemePreset.sepia ||
                  palette.preset == ReadingThemePreset.warmPaper
              ? ColorFilter.mode(palette.background, BlendMode.multiply)
              : const ColorFilter.mode(Colors.transparent, BlendMode.dst),
          child: img,
        ),
      ),
    );
  }

  Widget _buildSpokenOrRichText({
    required TextStyle style,
    required TextAlign textAlign,
    required bool indent,
  }) {
    final indentPrefix = indent ? '\u2003\u2003' : '';

    // 1. Khi LaziBook Audio đang đọc đúng đoạn này -> tô sáng chính xác câu & từ đang đọc!
    if (_isAudioActiveHere && activeSentence != null) {
      return RichText(
        textAlign: textAlign,
        text: TextSpan(
          style: style,
          children: _buildAudioHighlightedSpans(
            indentPrefix: indentPrefix,
            fullText: block.text,
            sentence: activeSentence!,
            style: style,
          ),
        ),
      );
    }

    // 2. Nếu có richSegments (in đậm, in nghiêng, số chú thích superscript 1, 2, 3)
    if (block.richSegments != null && block.richSegments!.isNotEmpty) {
      final spans = <InlineSpan>[];
      if (indentPrefix.isNotEmpty) {
        spans.add(TextSpan(text: indentPrefix));
      }
      for (var i = 0; i < block.richSegments!.length; i++) {
        final seg = block.richSegments![i];
        if (seg.footnoteId != null) {
          final fn = footnotes[seg.footnoteId] ??
              footnotes['fn${seg.text}'] ??
              BookFootnote(
                id: seg.footnoteId!,
                numberLabel: seg.text,
                plainText: 'Ghi chú tham khảo mục ${seg.text}.',
              );
          // Số chú thích nhô nhẹ sát chữ trước đó, không ngoặc vuông, không gạch chân, đúng 1 khoảng trắng sau số
          spans.add(
            WidgetSpan(
              alignment: PlaceholderAlignment.top,
              child: GestureDetector(
                onTap: () => onFootnoteTap(fn),
                child: Padding(
                  padding: const EdgeInsets.only(left: 1, right: 3),
                  child: Transform.translate(
                    offset: const Offset(0, -3),
                    child: Text(
                      seg.text,
                      style: style.copyWith(
                        fontSize: (style.fontSize ?? 18) * 0.66,
                        fontWeight: FontWeight.w700,
                        color: palette.accent,
                        height: 1.0,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        } else {
          spans.add(
            TextSpan(
              text: seg.text,
              style: style.copyWith(
                fontWeight: seg.bold ? FontWeight.w700 : style.fontWeight,
                fontStyle: seg.italic ? FontStyle.italic : style.fontStyle,
                backgroundColor: _matchingHighlightColor(seg.text),
              ),
            ),
          );
        }
      }
      return RichText(
        textAlign: textAlign,
        text: TextSpan(style: style, children: spans),
      );
    }

    // 3. Đoạn văn chuẩn (hỗ trợ tô sáng highlight Apple Books + chạm từng câu để nghe)
    final sentences = TextUtils.splitBlockIntoSentences(
      text: block.text,
      chapterIndex: chapterIndex,
      blockIndex: blockIndex,
    );
    final blockHighlight = _blockHighlightColor();

    if (sentences.isEmpty) {
      return Text('$indentPrefix${block.text}', style: style, textAlign: textAlign);
    }

    final spans = <InlineSpan>[];
    if (indentPrefix.isNotEmpty) {
      spans.add(TextSpan(text: indentPrefix));
    }

    var cursor = 0;
    for (var i = 0; i < sentences.length; i++) {
      final s = sentences[i];
      if (s.startOffset > cursor) {
        spans.add(TextSpan(text: block.text.substring(cursor, s.startOffset)));
      }
      final idx = i;
      spans.add(
        TextSpan(
          text: block.text.substring(s.startOffset, s.endOffset),
          style: blockHighlight != null
              ? style.copyWith(backgroundColor: blockHighlight)
              : null,
          recognizer: LongPressGestureRecognizer()
            ..onLongPress = () => onBlockActionTap(block, blockIndex),
        ),
      );
      cursor = s.endOffset;
      // Suppress unused local variable warning cleanly
      if (idx < 0) break;
    }
    if (cursor < block.text.length) {
      spans.add(TextSpan(text: block.text.substring(cursor)));
    }

    return RichText(
      textAlign: textAlign,
      text: TextSpan(style: style, children: spans),
    );
  }

  List<InlineSpan> _buildAudioHighlightedSpans({
    required String indentPrefix,
    required String fullText,
    required SpokenSentence sentence,
    required TextStyle style,
  }) {
    final spans = <InlineSpan>[];
    if (indentPrefix.isNotEmpty) {
      spans.add(TextSpan(text: indentPrefix));
    }
    final sStart = sentence.startOffset.clamp(0, fullText.length);
    final sEnd = sentence.endOffset.clamp(sStart, fullText.length);

    if (sStart > 0) {
      spans.add(TextSpan(text: fullText.substring(0, sStart)));
    }

    final sentenceText = fullText.substring(sStart, sEnd);
    final wStart = activeWordStart.clamp(0, sentenceText.length);
    final wEnd = activeWordEnd.clamp(wStart, sentenceText.length);

    if (wEnd > wStart) {
      if (wStart > 0) {
        spans.add(
          TextSpan(
            text: sentenceText.substring(0, wStart),
            style: style.copyWith(backgroundColor: palette.audioHighlightBg),
          ),
        );
      }
      spans.add(
        TextSpan(
          text: sentenceText.substring(wStart, wEnd),
          style: style.copyWith(
            backgroundColor: palette.audioWordBg,
            fontWeight: FontWeight.w600,
          ),
        ),
      );
      if (wEnd < sentenceText.length) {
        spans.add(
          TextSpan(
            text: sentenceText.substring(wEnd),
            style: style.copyWith(backgroundColor: palette.audioHighlightBg),
          ),
        );
      }
    } else {
      spans.add(
        TextSpan(
          text: sentenceText,
          style: style.copyWith(backgroundColor: palette.audioHighlightBg),
        ),
      );
    }

    if (sEnd < fullText.length) {
      spans.add(TextSpan(text: fullText.substring(sEnd)));
    }
    return spans;
  }

  Color? _blockHighlightColor() {
    for (final h in highlights) {
      if (h.chapterIndex == chapterIndex && h.blockIndex == blockIndex) {
        return h.color.swatchColor(palette.preset.isDark);
      }
    }
    return null;
  }

  Color? _matchingHighlightColor(String segmentText) {
    for (final h in highlights) {
      if (h.chapterIndex == chapterIndex &&
          h.blockIndex == blockIndex &&
          (segmentText.contains(h.selectedText) ||
              h.selectedText.contains(segmentText.trim()))) {
        return h.color.swatchColor(palette.preset.isDark);
      }
    }
    return null;
  }
}
