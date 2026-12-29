import 'package:church_reading_app/core/theme/app_theme.dart';
import 'package:church_reading_app/core/utils/text_utils.dart';
import 'package:church_reading_app/models/annotation.dart';
import 'package:church_reading_app/models/book.dart';
import 'package:church_reading_app/models/reader_settings.dart';
import 'package:church_reading_app/services/offline_bible_service.dart';
import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

/// Hiển thị từng khối nội dung chuẩn Apple Books + tô sáng câu/từ đang nghe chuẩn LaziBook:
/// - Thẻ `<p>` căn đều hai bên và thụt đầu dòng chuẩn file gốc (hỗ trợ tách lát cắt giữa các trang)
/// - Blockquote, Khung Kinh Thánh (scriptureBox), Thơ, Tham khảo chọn lọc học thuật
/// - Hình ảnh PNG hiển thị trực tiếp KHÔNG khung/viền, KHÔNG tên file, nền đồng nhất Sáng/Sepia/Tối
/// - Số chú thích 1, 2, 3 (từ `<a href="#...">`, `<sup>`, `[1]`, `¹²³`) nhô nhẹ sát chữ, chạm là mở popup đầy đủ nội dung
/// - Tự động nhận diện địa chỉ Kinh Thánh tiếng Việt — chạm vào mở ngay câu Kinh Thánh 100% offline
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
    this.onScriptureTap,
    this.startChar = 0,
    this.endChar,
    this.isContinuation = false,
    this.maxImageHeight = 260.0,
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
  final void Function(BibleReferenceMatch ref)? onScriptureTap;
  final int startChar;
  final int? endChar;
  final bool isContinuation;
  final double maxImageHeight;

  static const _superDigitMap = {
    '⁰': '0',
    '¹': '1',
    '²': '2',
    '³': '3',
    '⁴': '4',
    '⁵': '5',
    '⁶': '6',
    '⁷': '7',
    '⁸': '8',
    '⁹': '9',
  };

  static final RegExp _inlineFootnoteMarkerRe = RegExp(
    r'\[\^?(\d{1,3})\]|([¹²³⁴⁵⁶⁷⁸⁹][⁰¹²³⁴⁵⁶⁷⁸⁹]{0,2})',
  );

  int get _safeStart => startChar.clamp(0, block.text.length);
  int get _safeEnd => (endChar ?? block.text.length).clamp(_safeStart, block.text.length);
  bool get _isSliced => _safeStart > 0 || _safeEnd < block.text.length;
  String get _visibleText => block.text.substring(_safeStart, _safeEnd);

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

  bool get _isAudioActiveHere {
    if (activeSentence == null) return false;
    if (activeSentence!.chapterIndex != chapterIndex ||
        activeSentence!.blockIndex != blockIndex) {
      return false;
    }
    if (!_isSliced) return true;
    return activeSentence!.endOffset > _safeStart &&
        activeSentence!.startOffset < _safeEnd;
  }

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
              _visibleText,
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
              _visibleText,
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
            _visibleText,
            style: _baseTextStyle(
              sizeDelta: 1,
              weight: FontWeight.w600,
            ),
          ),
        );

      case ContentBlockType.scriptureBox:
        final showReference = block.reference != null &&
            block.reference!.isNotEmpty &&
            _safeEnd >= block.text.length;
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
                  if (showReference) ...[
                    const SizedBox(height: 10),
                    Align(
                      alignment: Alignment.centerRight,
                      child: Builder(
                        builder: (_) {
                          final refText = block.reference!;
                          final refs = OfflineBibleService.findReferences(refText);
                          final tappable =
                              refs.isNotEmpty && onScriptureTap != null;
                          final label = Text(
                            '— $refText',
                            style: _baseTextStyle(
                              sizeDelta: -2.5,
                              weight: FontWeight.w700,
                              color: palette.accent,
                            ).copyWith(
                              decoration: tappable
                                  ? TextDecoration.underline
                                  : TextDecoration.none,
                              decorationStyle: TextDecorationStyle.dotted,
                              decorationColor:
                                  palette.accent.withValues(alpha: 0.65),
                            ),
                          );
                          if (!tappable) return label;
                          return InkWell(
                            onTap: () => onScriptureTap!(refs.first),
                            borderRadius: BorderRadius.circular(8),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                                vertical: 2,
                              ),
                              child: label,
                            ),
                          );
                        },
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
              indent: block.indentFirstLine && !block.centered && !isContinuation,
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
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxImageHeight),
          child: ColorFiltered(
            colorFilter: palette.preset == ReadingThemePreset.sepia ||
                    palette.preset == ReadingThemePreset.warmPaper
                ? ColorFilter.mode(palette.background, BlendMode.multiply)
                : const ColorFilter.mode(Colors.transparent, BlendMode.dst),
            child: img,
          ),
        ),
      ),
    );
  }

  BookFootnote? _resolveFootnote(String? footnoteId, String rawLabel) {
    final cleanLabel = rawLabel.replaceAll('[', '').replaceAll(']', '').trim();
    final normalizedDigits = _digitsOf(cleanLabel);

    if (footnoteId != null && footnoteId.isNotEmpty) {
      final raw = footnoteId.trim();
      final noHash = raw.replaceFirst('#', '');
      final afterHash = raw.contains('#') ? raw.split('#').last : noHash;
      final candidates = [
        raw,
        noHash,
        afterHash,
        raw.toLowerCase(),
        noHash.toLowerCase(),
        afterHash.toLowerCase(),
      ];
      for (final key in candidates) {
        final hit = footnotes[key];
        if (hit != null && hit.plainText.trim().isNotEmpty) return hit;
      }
      final idDigits = _digitsOf(afterHash);
      if (idDigits.isNotEmpty) {
        final byIdNum = _lookupByNumber(idDigits);
        if (byIdNum != null) return byIdNum;
      }
    }

    if (normalizedDigits.isNotEmpty) {
      final byLabelNum = _lookupByNumber(normalizedDigits);
      if (byLabelNum != null) return byLabelNum;
    }

    return null;
  }

  BookFootnote? _lookupByNumber(String digits) {
    for (final key in [
      'fn$digits',
      'ftn$digits',
      '_ftn$digits',
      'note$digits',
      'endnote$digits',
      'en$digits',
      'n$digits',
      digits,
    ]) {
      final hit = footnotes[key];
      if (hit != null && hit.plainText.trim().isNotEmpty) return hit;
    }
    for (final fn in footnotes.values) {
      if (fn.numberLabel == digits && fn.plainText.trim().isNotEmpty) {
        return fn;
      }
    }
    return null;
  }

  String _digitsOf(String input) {
    final buf = StringBuffer();
    for (final rune in input.runes) {
      final ch = String.fromCharCode(rune);
      if (_superDigitMap.containsKey(ch)) {
        buf.write(_superDigitMap[ch]);
      } else if (rune >= 48 && rune <= 57) {
        buf.write(ch);
      }
    }
    return buf.toString();
  }

  WidgetSpan _buildFootnoteSpan(String label, BookFootnote fn, TextStyle style) {
    final cleanLabel = label.replaceAll('[', '').replaceAll(']', '').trim();
    return WidgetSpan(
      alignment: PlaceholderAlignment.top,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onFootnoteTap(fn),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(2, 0, 4, 2),
          child: Text(
            cleanLabel.isEmpty ? fn.numberLabel : cleanLabel,
            style: style.copyWith(
              fontSize: ((style.fontSize ?? 18) * 0.68).clamp(11.0, 16.0),
              fontWeight: FontWeight.w700,
              color: palette.accent,
              height: 1.05,
            ),
          ),
        ),
      ),
    );
  }

  void _appendPlainOrScriptureSpans({
    required String text,
    required TextStyle baseStyle,
    required TextStyle? spanStyle,
    required List<InlineSpan> out,
    GestureRecognizer? recognizer,
  }) {
    if (text.isEmpty) return;
    if (onScriptureTap == null || !text.contains(':')) {
      out.add(TextSpan(text: text, style: spanStyle, recognizer: recognizer));
      return;
    }

    final refs = OfflineBibleService.findReferences(text);
    if (refs.isEmpty) {
      out.add(TextSpan(text: text, style: spanStyle, recognizer: recognizer));
      return;
    }

    final linkStyle = (spanStyle ?? baseStyle).copyWith(
      color: palette.accent,
      fontWeight: FontWeight.w600,
      decoration: TextDecoration.underline,
      decorationStyle: TextDecorationStyle.dotted,
      decorationColor: palette.accent.withValues(alpha: 0.65),
    );

    var cursor = 0;
    for (final ref in refs) {
      if (ref.start > cursor) {
        out.add(
          TextSpan(
            text: text.substring(cursor, ref.start),
            style: spanStyle,
            recognizer: recognizer,
          ),
        );
      }
      out.add(
        TextSpan(
          text: text.substring(ref.start, ref.end),
          style: linkStyle,
          recognizer: TapGestureRecognizer()
            ..onTap = () => onScriptureTap!(ref),
        ),
      );
      cursor = ref.end;
    }
    if (cursor < text.length) {
      out.add(
        TextSpan(
          text: text.substring(cursor),
          style: spanStyle,
          recognizer: recognizer,
        ),
      );
    }
  }

  void _appendTextWithInlineFootnotes({
    required String text,
    required TextStyle baseStyle,
    required TextStyle? spanStyle,
    required List<InlineSpan> out,
    GestureRecognizer? recognizer,
  }) {
    if (text.isEmpty) return;
    if (footnotes.isEmpty || !_inlineFootnoteMarkerRe.hasMatch(text)) {
      _appendPlainOrScriptureSpans(
        text: text,
        baseStyle: baseStyle,
        spanStyle: spanStyle,
        out: out,
        recognizer: recognizer,
      );
      return;
    }

    var cursor = 0;
    for (final m in _inlineFootnoteMarkerRe.allMatches(text)) {
      final bracketDigits = m.group(1);
      final superDigits = m.group(2);
      final digits = bracketDigits ?? _digitsOf(superDigits ?? '');
      final fn = _lookupByNumber(digits);
      if (fn == null) continue;

      if (m.start > cursor) {
        _appendPlainOrScriptureSpans(
          text: text.substring(cursor, m.start),
          baseStyle: baseStyle,
          spanStyle: spanStyle,
          out: out,
          recognizer: recognizer,
        );
      }
      out.add(_buildFootnoteSpan(digits, fn, baseStyle));
      cursor = m.end;
    }
    if (cursor < text.length) {
      _appendPlainOrScriptureSpans(
        text: text.substring(cursor),
        baseStyle: baseStyle,
        spanStyle: spanStyle,
        out: out,
        recognizer: recognizer,
      );
    }
  }

  List<InlineSegment> _slicedRichSegments(List<InlineSegment> segments) {
    if (!_isSliced) return segments;
    final out = <InlineSegment>[];
    var pos = 0;
    for (final seg in segments) {
      final segLen = seg.text.length;
      final segStart = pos;
      final segEnd = pos + segLen;
      pos = segEnd;

      if (seg.footnoteId != null) {
        // Giữ lại dấu chú thích nếu vị trí của nó nằm trong lát cắt trang hiện tại
        if (segStart >= _safeStart && segStart <= _safeEnd) {
          out.add(seg);
        }
        continue;
      }

      if (segEnd <= _safeStart || segStart >= _safeEnd) continue;
      final localStart = (_safeStart - segStart).clamp(0, segLen);
      final localEnd = (_safeEnd - segStart).clamp(localStart, segLen);
      if (localEnd > localStart) {
        out.add(
          InlineSegment(
            text: seg.text.substring(localStart, localEnd),
            bold: seg.bold,
            italic: seg.italic,
            footnoteId: seg.footnoteId,
            linkUrl: seg.linkUrl,
          ),
        );
      }
    }
    return out;
  }

  Widget _buildSpokenOrRichText({
    required TextStyle style,
    required TextAlign textAlign,
    required bool indent,
  }) {
    final indentPrefix = indent ? '\u2003\u2003' : '';

    // 1. Khi LaziBook Audio đang đọc đúng đoạn này -> tô sáng chính xác câu & từ đang đọc!
    if (_isAudioActiveHere && activeSentence != null) {
      return Text.rich(
        TextSpan(
          style: style,
          children: _buildAudioHighlightedSpans(
            indentPrefix: indentPrefix,
            visibleText: _visibleText,
            sliceStart: _safeStart,
            sentence: activeSentence!,
            style: style,
          ),
        ),
        textAlign: textAlign,
      );
    }

    // 2. Nếu có richSegments (in đậm, in nghiêng, số chú thích superscript 1, 2, 3)
    if (block.richSegments != null && block.richSegments!.isNotEmpty) {
      final slicedSegs = _slicedRichSegments(block.richSegments!);
      if (slicedSegs.isNotEmpty) {
        final spans = <InlineSpan>[];
        if (indentPrefix.isNotEmpty) {
          spans.add(TextSpan(text: indentPrefix));
        }
        for (final seg in slicedSegs) {
          if (seg.footnoteId != null) {
            final resolved = _resolveFootnote(seg.footnoteId, seg.text) ??
                BookFootnote(
                  id: seg.footnoteId!,
                  numberLabel: seg.text,
                  plainText:
                      'Chú thích mục ${seg.text} (không tìm thấy nội dung chú thích trong tệp sách gốc).',
                );
            spans.add(_buildFootnoteSpan(seg.text, resolved, style));
          } else {
            final segStyle = style.copyWith(
              fontWeight: seg.bold ? FontWeight.w700 : style.fontWeight,
              fontStyle: seg.italic ? FontStyle.italic : style.fontStyle,
              backgroundColor: _matchingHighlightColor(seg.text),
            );
            _appendTextWithInlineFootnotes(
              text: seg.text,
              baseStyle: style,
              spanStyle: segStyle,
              out: spans,
            );
          }
        }
        return Text.rich(
          TextSpan(style: style, children: spans),
          textAlign: textAlign,
        );
      }
    }

    // 3. Đoạn văn chuẩn (hỗ trợ tô sáng highlight Apple Books + nhận diện chú thích [1], ¹²³)
    final visibleText = _visibleText;
    final sentences = TextUtils.splitBlockIntoSentences(
      text: visibleText,
      chapterIndex: chapterIndex,
      blockIndex: blockIndex,
    );
    final blockHighlight = _blockHighlightColor();

    if (sentences.isEmpty) {
      final fallbackSpans = <InlineSpan>[];
      if (indentPrefix.isNotEmpty) {
        fallbackSpans.add(TextSpan(text: indentPrefix));
      }
      _appendTextWithInlineFootnotes(
        text: visibleText,
        baseStyle: style,
        spanStyle: blockHighlight != null
            ? style.copyWith(backgroundColor: blockHighlight)
            : null,
        out: fallbackSpans,
      );
      return Text.rich(
        TextSpan(style: style, children: fallbackSpans),
        textAlign: textAlign,
      );
    }

    final spans = <InlineSpan>[];
    if (indentPrefix.isNotEmpty) {
      spans.add(TextSpan(text: indentPrefix));
    }

    var cursor = 0;
    for (var i = 0; i < sentences.length; i++) {
      final s = sentences[i];
      if (s.startOffset > cursor) {
        _appendTextWithInlineFootnotes(
          text: visibleText.substring(cursor, s.startOffset),
          baseStyle: style,
          spanStyle: null,
          out: spans,
        );
      }
      final recognizer = LongPressGestureRecognizer()
        ..onLongPress = () => onBlockActionTap(block, blockIndex);
      _appendTextWithInlineFootnotes(
        text: visibleText.substring(s.startOffset, s.endOffset),
        baseStyle: style,
        spanStyle: blockHighlight != null
            ? style.copyWith(backgroundColor: blockHighlight)
            : null,
        out: spans,
        recognizer: recognizer,
      );
      cursor = s.endOffset;
    }
    if (cursor < visibleText.length) {
      _appendTextWithInlineFootnotes(
        text: visibleText.substring(cursor),
        baseStyle: style,
        spanStyle: null,
        out: spans,
      );
    }

    return Text.rich(
      TextSpan(style: style, children: spans),
      textAlign: textAlign,
    );
  }

  List<InlineSpan> _buildAudioHighlightedSpans({
    required String indentPrefix,
    required String visibleText,
    required int sliceStart,
    required SpokenSentence sentence,
    required TextStyle style,
  }) {
    final spans = <InlineSpan>[];
    if (indentPrefix.isNotEmpty) {
      spans.add(TextSpan(text: indentPrefix));
    }
    final localStart = (sentence.startOffset - sliceStart).clamp(0, visibleText.length);
    final localEnd = (sentence.endOffset - sliceStart).clamp(localStart, visibleText.length);

    if (localStart > 0) {
      spans.add(TextSpan(text: visibleText.substring(0, localStart)));
    }

    final visibleSentence = visibleText.substring(localStart, localEnd);
    final sentenceTrimOffset = (sliceStart - sentence.startOffset).clamp(0, sentence.text.length);
    final wStart = (activeWordStart - sentenceTrimOffset).clamp(0, visibleSentence.length);
    final wEnd = (activeWordEnd - sentenceTrimOffset).clamp(wStart, visibleSentence.length);

    if (wEnd > wStart) {
      if (wStart > 0) {
        spans.add(
          TextSpan(
            text: visibleSentence.substring(0, wStart),
            style: style.copyWith(backgroundColor: palette.audioHighlightBg),
          ),
        );
      }
      spans.add(
        TextSpan(
          text: visibleSentence.substring(wStart, wEnd),
          style: style.copyWith(
            backgroundColor: palette.audioWordBg,
            fontWeight: FontWeight.w600,
          ),
        ),
      );
      if (wEnd < visibleSentence.length) {
        spans.add(
          TextSpan(
            text: visibleSentence.substring(wEnd),
            style: style.copyWith(backgroundColor: palette.audioHighlightBg),
          ),
        );
      }
    } else if (visibleSentence.isNotEmpty) {
      spans.add(
        TextSpan(
          text: visibleSentence,
          style: style.copyWith(backgroundColor: palette.audioHighlightBg),
        ),
      );
    }

    if (localEnd < visibleText.length) {
      spans.add(TextSpan(text: visibleText.substring(localEnd)));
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
          h.selectedText.contains(segmentText.trim())) {
        return h.color.swatchColor(palette.preset.isDark);
      }
    }
    return null;
  }
}
