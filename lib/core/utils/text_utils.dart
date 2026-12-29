/// Tiện ích tách câu tiếng Việt, phát hiện lời thoại trong ngoặc kép (giống LaziBook)
/// và xử lý ký hiệu chú thích.
class SpokenSentence {
  const SpokenSentence({
    required this.id,
    required this.chapterIndex,
    required this.blockIndex,
    required this.sentenceIndexInBlock,
    required this.startOffset,
    required this.endOffset,
    required this.text,
    required this.isDialogue,
  });

  final String id;
  final int chapterIndex;
  final int blockIndex;
  final int sentenceIndexInBlock;
  final int startOffset;
  final int endOffset;
  final String text;
  final bool isDialogue;
}

class TextUtils {
  TextUtils._();

  static final RegExp _sentenceBoundary = RegExp(
    r'[^.!?…\n]+(?:[.!?…]+["”»’)]*|\n+|$)',
    multiLine: true,
  );

  static final RegExp _dialoguePattern = RegExp(
    r'^\s*(?:["“«—–-].+|.+["”»])\s*$',
  );

  static final RegExp _footnoteInlinePattern = RegExp(
    r'(?:\[(\d+)\]|([¹²³⁴⁵⁶⁷⁸⁹⁰]+))',
  );

  static const Map<String, String> _superscriptToDigit = {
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

  /// Tách đoạn văn thành các câu kèm vị trí ký tự chính xác để tô sáng theo thời gian thực.
  static List<SpokenSentence> splitBlockIntoSentences({
    required String text,
    required int chapterIndex,
    required int blockIndex,
  }) {
    final result = <SpokenSentence>[];
    if (text.trim().isEmpty) return result;

    var idx = 0;
    for (final match in _sentenceBoundary.allMatches(text)) {
      final raw = match.group(0) ?? '';
      final trimmed = raw.trim();
      if (trimmed.isEmpty) continue;
      final leadingSpaces = raw.indexOf(trimmed);
      final start = match.start + (leadingSpaces >= 0 ? leadingSpaces : 0);
      final end = start + trimmed.length;
      final isDialogue = _isLikelyDialogue(trimmed);
      result.add(
        SpokenSentence(
          id: '$chapterIndex:$blockIndex:$idx',
          chapterIndex: chapterIndex,
          blockIndex: blockIndex,
          sentenceIndexInBlock: idx,
          startOffset: start,
          endOffset: end,
          text: trimmed,
          isDialogue: isDialogue,
        ),
      );
      idx++;
    }
    return result;
  }

  static bool _isLikelyDialogue(String sentence) {
    final s = sentence.trim();
    if (s.startsWith('“') ||
        s.startsWith('"') ||
        s.startsWith('«') ||
        s.startsWith('— ') ||
        s.startsWith('- ')) {
      return true;
    }
    final openQuotes = '“'.allMatches(s).length + '"'.allMatches(s).length;
    if (openQuotes >= 1 && _dialoguePattern.hasMatch(s)) {
      return s.contains('“') && s.contains('”');
    }
    return false;
  }

  /// Làm sạch câu trước khi đọc TTS: bỏ số chú thích `[1]`, số mũ `¹²³` và mở rộng viết tắt Kinh Thánh.
  static String normalizeForTts(String raw) {
    var cleaned = raw.replaceAll(_footnoteInlinePattern, '');
    cleaned = cleaned.replaceAll(RegExp(r'\s+'), ' ').trim();
    cleaned = cleaned.replaceAll('Tv.', 'Thi-thiên ');
    cleaned = cleaned.replaceAll('Gi.', 'Giăng ');
    cleaned = cleaned.replaceAll('Mat.', 'Ma-thi-ơ ');
    cleaned = cleaned.replaceAll('Rô.', 'Rô-ma ');
    cleaned = cleaned.replaceAll('Châm.', 'Châm-ngôn ');
    return cleaned;
  }

  /// Chuyển ký hiệu số mũ Unicode (`¹²`) về số thường (`12`).
  static String decodeSuperscriptNumber(String raw) {
    final buffer = StringBuffer();
    for (final rune in raw.runes) {
      final ch = String.fromCharCode(rune);
      buffer.write(_superscriptToDigit[ch] ?? ch);
    }
    return buffer.toString();
  }

  /// Tìm vị trí câu chứa vị trí ký tự `charOffset` trong một khối văn bản.
  static int findSentenceIndexAtOffset(
    List<SpokenSentence> sentences,
    int charOffset,
  ) {
    for (var i = 0; i < sentences.length; i++) {
      if (charOffset >= sentences[i].startOffset &&
          charOffset <= sentences[i].endOffset) {
        return i;
      }
    }
    return 0;
  }
}
