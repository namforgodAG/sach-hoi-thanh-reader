/// Dịch vụ nhận diện và tra cứu câu Kinh Thánh tiếng Việt 100% ngoại tuyến (Offline-first).
/// Cho phép chạm vào bất kỳ địa chỉ Kinh Thánh nào trong trang sách (ví dụ: "Thi Thiên 46:10",
/// "Tv. 23:1", "Ma-thi-ơ 5:16", "Gi. 14:27", "Rô-ma 8:28", "1 Cô-rinh-tô 13:4-7")
/// để xem ngay nội dung câu Kinh Thánh trong thẻ nổi mà không cần rời trang sách hay có Internet.
class BibleReferenceMatch {
  const BibleReferenceMatch({
    required this.start,
    required this.end,
    required this.rawText,
    required this.canonicalBook,
    required this.chapter,
    required this.startVerse,
    this.endVerse,
  });

  final int start;
  final int end;
  final String rawText;
  final String canonicalBook;
  final int chapter;
  final int startVerse;
  final int? endVerse;

  String get displayReference => endVerse != null && endVerse != startVerse
      ? '$canonicalBook $chapter:$startVerse-$endVerse'
      : '$canonicalBook $chapter:$startVerse';
}

class OfflineBibleEntry {
  const OfflineBibleEntry({
    required this.reference,
    required this.canonicalBook,
    required this.chapter,
    required this.startVerse,
    this.endVerse,
    required this.verseText,
    required this.isExactOfflineMatch,
    required this.bookSummary,
  });

  final String reference;
  final String canonicalBook;
  final int chapter;
  final int startVerse;
  final int? endVerse;
  final String verseText;
  final bool isExactOfflineMatch;
  final String bookSummary;
}

class OfflineBibleService {
  OfflineBibleService._();

  /// Bản đồ tên đầy đủ & viết tắt phổ biến của 66 sách Kinh Thánh -> tên chuẩn tiếng Việt.
  static const Map<String, String> _bookAliases = {
    // Cựu Ước
    'sáng thế ký': 'Sáng Thế Ký',
    'sáng-thế-ký': 'Sáng Thế Ký',
    'sáng thế': 'Sáng Thế Ký',
    'sáng': 'Sáng Thế Ký',
    'sa': 'Sáng Thế Ký',
    'xuất ê-díp-tô ký': 'Xuất Ê-díp-tô Ký',
    'xuất hành': 'Xuất Ê-díp-tô Ký',
    'xuất': 'Xuất Ê-díp-tô Ký',
    'lê-vi ký': 'Lê-vi Ký',
    'dân số ký': 'Dân Số Ký',
    'phục truyền luật lệ ký': 'Phục Truyền Luật Lệ Ký',
    'phục truyền': 'Phục Truyền Luật Lệ Ký',
    'phục': 'Phục Truyền Luật Lệ Ký',
    'giô-suê': 'Giô-suê',
    'các quan xét': 'Các Quan Xét',
    'ru-tơ': 'Ru-tơ',
    '1 sa-mu-ên': '1 Sa-mu-ên',
    '2 sa-mu-ên': '2 Sa-mu-ên',
    '1 các vua': '1 Các Vua',
    '2 các vua': '2 Các Vua',
    '1 sử ký': '1 Sử Ký',
    '2 sử ký': '2 Sử Ký',
    'e-xơ-ra': 'E-xơ-ra',
    'nê-hê-mi': 'Nê-hê-mi',
    'ê-xơ-tê': 'Ê-xơ-tê',
    'gióp': 'Gióp',
    'thi thiên': 'Thi Thiên',
    'thi-thiên': 'Thi Thiên',
    'thánh vịnh': 'Thi Thiên',
    'tv': 'Thi Thiên',
    'thi': 'Thi Thiên',
    'châm ngôn': 'Châm Ngôn',
    'châm-ngôn': 'Châm Ngôn',
    'cn': 'Châm Ngôn',
    'châm': 'Châm Ngôn',
    'truyền đạo': 'Truyền Đạo',
    'nhã ca': 'Nhã Ca',
    'ê-sai': 'Ê-sai',
    'ês': 'Ê-sai',
    'giê-rê-mi': 'Giê-rê-mi',
    'giê': 'Giê-rê-mi',
    'ca thương': 'Ca Thương',
    'ê-xê-chi-ên': 'Ê-xê-chi-ên',
    'đa-ni-ên': 'Đa-ni-ên',
    'ô-sê': 'Ô-sê',
    'giô-ên': 'Giô-ên',
    'a-mốt': 'A-mốt',
    'áp-đia': 'Áp-đia',
    'giô-na': 'Giô-na',
    'mi-chê': 'Mi-chê',
    'na-hum': 'Na-hum',
    'ha-ba-cúc': 'Ha-ba-cúc',
    'sô-phô-ni': 'Sô-phô-ni',
    'a-ghê': 'A-ghê',
    'xa-cha-ri': 'Xa-cha-ri',
    'ma-la-chi': 'Ma-la-chi',

    // Tân Ước
    'ma-thi-ơ': 'Ma-thi-ơ',
    'mat': 'Ma-thi-ơ',
    'mt': 'Ma-thi-ơ',
    'mác': 'Mác',
    'mc': 'Mác',
    'lu-ca': 'Lu-ca',
    'lu': 'Lu-ca',
    'lc': 'Lu-ca',
    'giăng': 'Giăng',
    'gi': 'Giăng',
    'ga': 'Giăng',
    'công vụ các sứ đồ': 'Công Vụ',
    'công vụ': 'Công Vụ',
    'công-vụ': 'Công Vụ',
    'cv': 'Công Vụ',
    'rô-ma': 'Rô-ma',
    'rô': 'Rô-ma',
    'rm': 'Rô-ma',
    '1 cô-rinh-tô': '1 Cô-rinh-tô',
    'i cô-rinh-tô': '1 Cô-rinh-tô',
    '1 cô': '1 Cô-rinh-tô',
    '1cr': '1 Cô-rinh-tô',
    '2 cô-rinh-tô': '2 Cô-rinh-tô',
    'ii cô-rinh-tô': '2 Cô-rinh-tô',
    '2 cô': '2 Cô-rinh-tô',
    '2cr': '2 Cô-rinh-tô',
    'ga-la-ti': 'Ga-la-ti',
    'gl': 'Ga-la-ti',
    'ê-phê-sô': 'Ê-phê-sô',
    'êph': 'Ê-phê-sô',
    'ep': 'Ê-phê-sô',
    'phi-líp': 'Phi-líp',
    'ph': 'Phi-líp',
    'pl': 'Phi-líp',
    'cô-lô-se': 'Cô-lô-se',
    'côl': 'Cô-lô-se',
    'cl': 'Cô-lô-se',
    '1 tê-sa-lô-ni-ca': '1 Tê-sa-lô-ni-ca',
    '2 tê-sa-lô-ni-ca': '2 Tê-sa-lô-ni-ca',
    '1 ti-mô-thê': '1 Ti-mô-thê',
    '2 ti-mô-thê': '2 Ti-mô-thê',
    '2 ti': '2 Ti-mô-thê',
    'tít': 'Tít',
    'phi-lê-môn': 'Phi-lê-môn',
    'hê-bơ-rơ': 'Hê-bơ-rơ',
    'hê': 'Hê-bơ-rơ',
    'hb': 'Hê-bơ-rơ',
    'gia-cơ': 'Gia-cơ',
    'gc': 'Gia-cơ',
    '1 phi-e-rơ': '1 Phi-e-rơ',
    '1 phi': '1 Phi-e-rơ',
    '2 phi-e-rơ': '2 Phi-e-rơ',
    '1 giăng': '1 Giăng',
    '1 gi': '1 Giăng',
    '2 giăng': '2 Giăng',
    '3 giăng': '3 Giăng',
    'giu-đe': 'Giu-đe',
    'khải huyền': 'Khải Huyền',
    'khải-huyền': 'Khải Huyền',
    'kh': 'Khải Huyền',
  };

  static final RegExp _referenceRegex = _buildReferenceRegex();

  static RegExp _buildReferenceRegex() {
    final keys = _bookAliases.keys.toList()
      ..sort((a, b) => b.length.compareTo(a.length));
    final escaped = keys.map(RegExp.escape).join('|');
    return RegExp(
      '(?<![\\p{L}\\p{N}])($escaped)\\.?\\s+(\\d{1,3}):(\\d{1,3})(?:\\s*[-–—]\\s*(\\d{1,3}))?',
      caseSensitive: false,
      unicode: true,
    );
  }

  /// Tìm mọi địa chỉ Kinh Thánh hợp lệ trong đoạn văn bản.
  static List<BibleReferenceMatch> findReferences(String text) {
    if (text.isEmpty || !text.contains(':')) return const [];
    final results = <BibleReferenceMatch>[];
    for (final m in _referenceRegex.allMatches(text)) {
      final bookRaw = (m.group(1) ?? '').trim().toLowerCase();
      final canonical = _bookAliases[bookRaw];
      if (canonical == null) continue;
      final chapter = int.tryParse(m.group(2) ?? '');
      final startVerse = int.tryParse(m.group(3) ?? '');
      final endVerse =
          m.group(4) != null ? int.tryParse(m.group(4)!) : null;
      if (chapter == null || startVerse == null) continue;
      results.add(
        BibleReferenceMatch(
          start: m.start,
          end: m.end,
          rawText: m.group(0) ?? '',
          canonicalBook: canonical,
          chapter: chapter,
          startVerse: startVerse,
          endVerse: endVerse,
        ),
      );
    }
    return results;
  }

  /// Tra cứu câu Kinh Thánh 100% offline từ địa chỉ đã bắt được.
  static OfflineBibleEntry lookup(BibleReferenceMatch match) {
    final canonical = match.canonicalBook;
    final ch = match.chapter;
    final vStart = match.startVerse;
    final vEnd = match.endVerse ?? vStart;

    // 1. Thử khớp nguyên khoảng câu trước (ví dụ "Thi Thiên 23:1-3")
    if (vEnd > vStart) {
      final rangeKey = '$canonical $ch:$vStart-$vEnd';
      final directRange = _verses[rangeKey];
      if (directRange != null) {
        return OfflineBibleEntry(
          reference: match.displayReference,
          canonicalBook: canonical,
          chapter: ch,
          startVerse: vStart,
          endVerse: vEnd,
          verseText: directRange,
          isExactOfflineMatch: true,
          bookSummary: _summaryFor(canonical),
        );
      }

      // 2. Ghép các câu lẻ liên tiếp nếu có sẵn trong kho offline
      final buffer = StringBuffer();
      var foundCount = 0;
      for (var v = vStart; v <= vEnd && v <= vStart + 12; v++) {
        final single = _verses['$canonical $ch:$v'];
        if (single != null) {
          if (buffer.isNotEmpty) buffer.write(' ');
          buffer.write('($v) $single');
          foundCount++;
        }
      }
      if (foundCount > 0) {
        return OfflineBibleEntry(
          reference: match.displayReference,
          canonicalBook: canonical,
          chapter: ch,
          startVerse: vStart,
          endVerse: vEnd,
          verseText: buffer.toString(),
          isExactOfflineMatch: true,
          bookSummary: _summaryFor(canonical),
        );
      }
    }

    // 3. Khớp câu đơn
    final singleKey = '$canonical $ch:$vStart';
    final singleText = _verses[singleKey];
    if (singleText != null) {
      return OfflineBibleEntry(
        reference: match.displayReference,
        canonicalBook: canonical,
        chapter: ch,
        startVerse: vStart,
        endVerse: match.endVerse,
        verseText: singleText,
        isExactOfflineMatch: true,
        bookSummary: _summaryFor(canonical),
      );
    }

    // 4. Fallback lịch sự khi câu chưa nằm trong kho cốt lõi offline
    return OfflineBibleEntry(
      reference: match.displayReference,
      canonicalBook: canonical,
      chapter: ch,
      startVerse: vStart,
      endVerse: match.endVerse,
      verseText:
          'Câu ${match.displayReference} chưa có trong kho trích dẫn nhanh ngoại tuyến. Bạn có thể lưu địa chỉ này vào sổ tay để tra cứu chi tiết trong Kinh Thánh trọn bộ.',
      isExactOfflineMatch: false,
      bookSummary: _summaryFor(canonical),
    );
  }

  static String _summaryFor(String book) =>
      _bookSummaries[book] ??
      'Một sách trong bộ 66 sách Kinh Thánh Cựu Ước & Tân Ước.';

  static const Map<String, String> _bookSummaries = {
    'Sáng Thế Ký': 'Cựu Ước • Sách khởi nguồn về sự sáng tạo, giao ước và đức tin các tổ phụ.',
    'Xuất Ê-díp-tô Ký': 'Cựu Ước • Sự giải cứu dân Chúa và giao ước tại núi Si-na-i.',
    'Phục Truyền Luật Lệ Ký': 'Cựu Ước • Lời nhắc nhớ giao ước yêu mến Đức Chúa Trời hết lòng.',
    'Giô-suê': 'Cựu Ước • Lời khích lệ mạnh mẽ, can đảm bước vào đất hứa.',
    'Thi Thiên': 'Cựu Ước • Tập thánh ca cầu nguyện, thờ phượng và tìm sự bình an nơi Chúa.',
    'Châm Ngôn': 'Cựu Ước • Lời khôn ngoan thực tiễn cho đời sống kính sợ Đức Chúa Trời.',
    'Truyền Đạo': 'Cựu Ước • Suy ngẫm ý nghĩa cuộc đời và sự vĩnh cửu.',
    'Ê-sai': 'Cựu Ước • Sách tiên tri về sự an ủi, sức mới và Đấng Mê-si-a.',
    'Giê-rê-mi': 'Cựu Ước • Lời hứa bình an, tương lai và giao ước mới.',
    'Ca Thương': 'Cựu Ước • Sự thành tín và thương xót mới luôn mỗi buổi sáng.',
    'Mi-chê': 'Cựu Ước • Sống công bình, ưa sự nhân từ và bước đi cách khiêm nhường với Chúa.',
    'Ma-thi-ơ': 'Tân Ước • Phúc Âm về Nước Thiên Đàng và Bài giảng trên núi của Chúa Giê-xu.',
    'Mác': 'Tân Ước • Phúc Âm về Chúa Giê-xu — Đấng đến để phục vụ và cứu chuộc.',
    'Lu-ca': 'Tân Ước • Phúc Âm nhấn mạnh ân điển, sự cầu nguyện và lòng thương xót.',
    'Giăng': 'Tân Ước • Phúc Âm về Ngôi Lời, sự sống đời đời, tình yêu và sự bình an.',
    'Công Vụ': 'Tân Ước • Công việc của Đức Thánh Linh và sự lớn lên của Hội Thánh đầu tiên.',
    'Rô-ma': 'Tân Ước • Nền tảng giáo lý ân điển, đức tin và đời sống mới trong Đấng Christ.',
    '1 Cô-rinh-tô': 'Tân Ước • Sự hiệp nhất trong Hội Thánh và bài ca về tình yêu thương.',
    '2 Cô-rinh-tô': 'Tân Ước • Ân điển đủ dùng trong sự yếu đuối và chức vụ hòa giải.',
    'Ga-la-ti': 'Tân Ước • Sự tự do trong ân điển và bông trái của Đức Thánh Linh.',
    'Ê-phê-sô': 'Tân Ước • Phước hạnh thuộc linh, ân điển cứu rỗi và Hội Thánh hiệp một.',
    'Phi-líp': 'Tân Ước • Thư tín của niềm vui, sự bình an và lòng biết ơn trong mọi hoàn cảnh.',
    'Cô-lô-se': 'Tân Ước • Quyền tể trị tuyệt đối của Đấng Christ trên muôn vật.',
    '1 Tê-sa-lô-ni-ca': 'Tân Ước • Vui mừng mãi mãi, cầu nguyện không thôi và tạ ơn trong mọi sự.',
    '2 Ti-mô-thê': 'Tân Ước • Lời khuyên trung tín với Lời Chúa và chức vụ.',
    'Hê-bơ-rơ': 'Tân Ước • Đức tin vững chắc và ánh mắt hướng về Chúa Giê-xu.',
    'Gia-cơ': 'Tân Ước • Đức tin sống động thể hiện qua việc làm và sự khôn ngoan từ trên.',
    '1 Phi-e-rơ': 'Tân Ước • Hy vọng sống và trao mọi lo lắng cho Chúa.',
    '1 Giăng': 'Tân Ước • Đức Chúa Trời là sự yêu thương và sự thông công trong ánh sáng.',
    'Khải Huyền': 'Tân Ước • Hy vọng vinh hiển về trời mới đất mới nơi Chúa ở cùng dân Ngài.',
  };

  /// Kho câu Kinh Thánh tiếng Việt cốt lõi 100% offline (phủ rộng các câu bồi linh & Hội Thánh).
  static const Map<String, String> _verses = {
    // Sáng Thế Ký & Cựu Ước nền tảng
    'Sáng Thế Ký 1:1': 'Ban đầu Đức Chúa Trời dựng nên trời đất.',
    'Sáng Thế Ký 1:27':
        'Đức Chúa Trời dựng nên loài người như hình Ngài; Ngài dựng nên loài người giống như hình Đức Chúa Trời; Ngài dựng nên người nam cùng người nữ.',
    'Phục Truyền Luật Lệ Ký 6:5':
        'Ngươi phải hết lòng, hết ý, hết sức kính mến Giê-hô-va Đức Chúa Trời ngươi.',
    'Phục Truyền Luật Lệ Ký 31:6':
        'Hãy vững lòng bền chí, chớ sợ chi, chớ kinh khủng trước mặt chúng nó; vì Giê-hô-va Đức Chúa Trời ngươi đi cùng ngươi; Ngài chẳng lìa khỏi ngươi, chẳng từ bỏ ngươi đâu.',
    'Giô-suê 1:8':
        'Quyển sách luật pháp này chớ xa miệng ngươi, hãy suy ngẫm ngày và đêm, hầu cho cẩn thận làm theo mọi điều đã chép ở trong; vì như vậy ngươi mới được may mắn trong con đường mình, và mới được phước.',
    'Giô-suê 1:9':
        'Ta há chẳng có phán dặn ngươi sao? Hãy vững lòng bền chí, chớ run sợ, chớ kinh hãi; vì Giê-hô-va Đức Chúa Trời ngươi vẫn ở cùng ngươi trong mọi nơi ngươi đi.',

    // Thi Thiên
    'Thi Thiên 1:1':
        'Phước cho người nào chẳng theo mưu kế của kẻ dữ, chẳng đứng trong đường tội nhân, không ngồi chỗ của kẻ nhạo báng;',
    'Thi Thiên 1:2':
        'Song lấy làm vui vẻ về luật pháp của Đức Giê-hô-va, và suy ngẫm luật pháp ấy ngày và đêm.',
    'Thi Thiên 1:3':
        'Người ấy sẽ như cây trồng gần dòng nước, sanh bông trái theo thì tiết, lá nó cũng chẳng tàn héo; mọi sự người làm đều sẽ thạnh vượng.',
    'Thi Thiên 19:1':
        'Các tầng trời rao truyền sự vinh hiển của Đức Chúa Trời, bầu trời giãi tỏ công việc tay Ngài làm.',
    'Thi Thiên 23:1': 'Đức Giê-hô-va là Đấng chăn giữ tôi: tôi sẽ chẳng thiếu thốn gì.',
    'Thi Thiên 23:2':
        'Ngài khiến tôi an nghỉ nơi đồng cỏ xanh tươi, dẫn tôi đến mé nước bình tịnh.',
    'Thi Thiên 23:3':
        'Ngài bổ lại linh hồn tôi, dẫn tôi vào các lối công bình, vì cớ danh Ngài.',
    'Thi Thiên 23:4':
        'Dầu khi tôi đi trong trũng bóng chết, tôi sẽ chẳng sợ tai họa nào; vì Chúa ở cùng tôi; cây trượng và cây gậy của Chúa an ủi tôi.',
    'Thi Thiên 23:6':
        'Thật vậy, trọn đời tôi phước hạnh và sự thương xót sẽ theo tôi; tôi sẽ ở trong nhà Đức Giê-hô-va cho đến lâu dài.',
    'Thi Thiên 27:1':
        'Đức Giê-hô-va là ánh sáng và là sự cứu rỗi tôi: tôi sẽ sợ ai? Đức Giê-hô-va là đồn lũy của mạng sống tôi: tôi sẽ hãi hùng ai?',
    'Thi Thiên 34:8':
        'Khá nếm thử xem Đức Giê-hô-va tốt lành dường bao! Phước cho người nào nương náu mình nơi Ngài!',
    'Thi Thiên 37:4':
        'Hãy khoái lạc nơi Đức Giê-hô-va, thì Ngài sẽ ban cho ngươi điều lòng mình ao ước.',
    'Thi Thiên 37:5':
        'Hãy phó thác đường lối mình cho Đức Giê-hô-va, và nhờ cậy nơi Ngài, thì Ngài sẽ làm thành việc ấy.',
    'Thi Thiên 42:1':
        'Đức Chúa Trời ôi! Linh hồn tôi mơ ước Chúa, như con nai cái thèm khát khe nước.',
    'Thi Thiên 46:1':
        'Đức Chúa Trời là nơi nương náu và sức lực của chúng tôi, Ngài sẵn giúp đỡ trong cơn gian truân.',
    'Thi Thiên 46:10':
        'Hãy yên lặng và biết rằng Ta là Đức Chúa Trời; Ta sẽ được tôn cao trong các nước, cũng sẽ được tôn cao trên đất.',
    'Thi Thiên 51:10':
        'Đức Chúa Trời ôi! Xin hãy dựng nên trong tôi một lòng trong sạch, và làm cho mới lại trong tôi một thần linh ngay thẳng.',
    'Thi Thiên 91:1':
        'Người nào ở nơi kín đáo của Đấng Chí Cao, sẽ được hằng ở dưới bóng của Đấng Toàn Năng.',
    'Thi Thiên 91:2':
        'Tôi thưa với Đức Giê-hô-va rằng: Ngài là nơi nương náu tôi, và là đồn lũy tôi; cũng là Đức Chúa Trời tôi, tôi tin cậy nơi Ngài.',
    'Thi Thiên 100:4':
        'Hãy cảm tạ mà vào các cửa Ngài, hãy ngợi khen mà vào hành lang Ngài. Khá cảm tạ Ngài, chúc tụng danh của Ngài.',
    'Thi Thiên 103:1':
        'Hỡi linh hồn ta, hãy ngợi khen Đức Giê-hô-va! Mọi điều gì ở trong ta hãy ca tụng danh thánh của Ngài!',
    'Thi Thiên 103:2':
        'Hỡi linh hồn ta, hãy ngợi khen Đức Giê-hô-va, chớ quên các ân huệ của Ngài.',
    'Thi Thiên 118:24':
        'Này là ngày Đức Giê-hô-va làm nên, chúng tôi sẽ mừng rỡ và vui vẻ trong ngày ấy.',
    'Thi Thiên 119:11':
        'Tôi đã giấu lời Chúa trong lòng tôi, để tôi không phạm tội cùng Chúa.',
    'Thi Thiên 119:105':
        'Lời Chúa là ngọn đèn cho chân tôi, ánh sáng cho đường lối tôi.',
    'Thi Thiên 121:1':
        'Tôi ngước mắt lên trên núi: Sự tiếp trợ tôi đến từ đâu?',
    'Thi Thiên 121:2':
        'Sự tiếp trợ tôi đến từ Đức Giê-hô-va, là Đấng đã dựng nên trời và đất.',
    'Thi Thiên 133:1':
        'Kìa, anh em ăn ở hòa thuận nhau thật tốt đẹp thay!',
    'Thi Thiên 139:14':
        'Tôi cảm tạ Chúa, vì tôi được dựng nên cách đáng sợ lạ lùng. Công việc Chúa thật kỳ diệu, lòng tôi biết rõ lắm.',

    // Châm Ngôn & Tiên tri
    'Châm Ngôn 3:5':
        'Hãy hết lòng tin cậy Đức Giê-hô-va, chớ nương cậy nơi sự thông sáng của con;',
    'Châm Ngôn 3:6':
        'Phàm trong các việc làm của con, khá nhận biết Ngài, thì Ngài sẽ chỉ dẫn các nẻo của con.',
    'Châm Ngôn 4:23':
        'Khá cẩn thận giữ tấm lòng của con hơn hết, vì các nguồn sự sống do nơi nó mà ra.',
    'Châm Ngôn 16:3':
        'Hãy phó các việc mình cho Đức Giê-hô-va, thì những mưu ý mình sẽ được thành công.',
    'Châm Ngôn 17:22':
        'Lòng vui mừng vốn một phương thuốc hay; còn trí nao sờn làm xương cốt khô héo.',
    'Ê-sai 26:3':
        'Người nào để trí mình nương dựa nơi Ngài, thì Ngài sẽ gìn giữ người trong sự bình yên trọn vẹn, vì người nhờ cậy Ngài.',
    'Ê-sai 40:8':
        'Cỏ khô, hoa rụng; nhưng lời của Đức Chúa Trời chúng ta còn mãi đời đời.',
    'Ê-sai 40:31':
        'Nhưng ai trông đợi Đức Giê-hô-va thì chắc được sức mới, cất cánh bay cao như chim ưng; chạy mà không mệt nhọc, đi mà không mòn mỏi.',
    'Ê-sai 41:10':
        'Đừng sợ, vì Ta ở với ngươi; chớ kinh khiếp, vì Ta là Đức Chúa Trời ngươi! Ta sẽ bổ sức cho ngươi; phải, Ta sẽ giúp đỡ ngươi, lấy tay hữu công bình Ta mà nâng đỡ ngươi.',
    'Ê-sai 53:5':
        'Nhưng người đã vì tội lỗi chúng ta mà bị vết, vì sự gian ác chúng ta mà bị thương. Bởi sự sửa phạt người chịu chúng ta được bình an, bởi lằn roi người chúng ta được lành bịnh.',
    'Giê-rê-mi 29:11':
        'Đức Giê-hô-va phán: Vì Ta biết ý tưởng Ta nghĩ đối cùng các ngươi, là ý tưởng bình an, không phải tai họa, để cho các ngươi được sự trông cậy trong lúc cuối cùng của mình.',
    'Giê-rê-mi 33:3':
        'Hãy kêu cầu Ta, Ta sẽ trả lời cho; Ta sẽ tỏ cho ngươi những việc lớn và khó, là những việc ngươi chưa từng biết.',
    'Ca Thương 3:22':
        'Ấy là nhờ sự nhân từ Đức Giê-hô-va mà chúng ta chưa tuyệt. Vì sự thương xót của Ngài chẳng dứt;',
    'Ca Thương 3:23':
        'Mỗi buổi sáng thì lại mới luôn, sự thành tín Ngài là lớn lắm.',
    'Mi-chê 6:8':
        'Hỡi người! Ngài đã tỏ cho ngươi điều gì là thiện; cái điều mà Đức Giê-hô-va đòi ngươi há chẳng phải là làm sự công bình, ưa sự nhân từ và bước đi cách khiêm nhường với Đức Chúa Trời ngươi sao?',

    // Phúc Âm
    'Ma-thi-ơ 5:3':
        'Phước cho những kẻ có lòng khó khăn, vì nước thiên đàng là của những kẻ ấy!',
    'Ma-thi-ơ 5:14':
        'Các ngươi là sự sáng của thế gian; một cái thành ở trên núi thì không khi nào bị khuất được:',
    'Ma-thi-ơ 5:16':
        'Sự sáng các ngươi hãy soi trước mặt người ta như vậy, đặng họ thấy những việc lành của các ngươi, và ngợi khen Cha các ngươi ở trên trời.',
    'Ma-thi-ơ 5:17':
        'Các ngươi đừng tưởng Ta đến đặng phá luật pháp hay là lời tiên tri; Ta đến, không phải để phá, song để làm cho trọn.',
    'Ma-thi-ơ 5:18':
        'Vì Ta nói thật cùng các ngươi, đương khi trời đất chưa qua đi, thì một chấm một nét trong luật pháp cũng không qua đi được cho đến khi mọi sự được trọn.',
    'Ma-thi-ơ 6:33':
        'Nhưng trước hết, hãy tìm kiếm nước Đức Chúa Trời và sự công bình của Ngài, thì Ngài sẽ cho thêm các ngươi mọi điều ấy nữa.',
    'Ma-thi-ơ 7:7':
        'Hãy xin, sẽ được; hãy tìm, sẽ gặp; hãy gõ cửa, sẽ mở cho.',
    'Ma-thi-ơ 11:28':
        'Hỡi những kẻ mệt mỏi và gánh nặng, hãy đến cùng Ta, Ta sẽ cho các ngươi được yên nghỉ.',
    'Ma-thi-ơ 11:29':
        'Ta có lòng nhu mì, khiêm nhường; nên hãy gánh lấy ách của Ta, và học theo Ta; thì linh hồn các ngươi sẽ được yên nghỉ.',
    'Ma-thi-ơ 18:20':
        'Vì nơi nào có hai ba người nhân danh Ta nhóm nhau lại, thì Ta ở giữa họ.',
    'Ma-thi-ơ 22:37':
        'Đức Chúa Giê-xu đáp rằng: Ngươi hãy hết lòng, hết linh hồn, hết ý mà yêu mến Chúa, là Đức Chúa Trời ngươi.',
    'Ma-thi-ơ 28:19':
        'Vậy, hãy đi dạy dỗ muôn dân, hãy nhân danh Đức Cha, Đức Con, và Đức Thánh Linh mà làm phép báp-têm cho họ,',
    'Ma-thi-ơ 28:20':
        'Và dạy họ giữ hết cả mọi điều mà Ta đã truyền cho các ngươi. Và này, Ta thường ở cùng các ngươi luôn cho đến tận thế.',
    'Mác 10:45':
        'Vì Con người đã đến không phải để người ta hầu việc mình, song để hầu việc người ta, và phó sự sống mình làm giá chuộc cho nhiều người.',
    'Lu-ca 1:37': 'Bởi vì không việc gì Đức Chúa Trời chẳng làm được.',
    'Lu-ca 6:31':
        'Các ngươi muốn người ta làm cho mình thể nào, hãy làm cho người ta thể ấy.',
    'Giăng 1:1':
        'Ban đầu có Ngôi Lời, Ngôi Lời ở cùng Đức Chúa Trời, và Ngôi Lời là Đức Chúa Trời.',
    'Giăng 3:16':
        'Vì Đức Chúa Trời yêu thương thế gian, đến nỗi đã ban Con một của Ngài, hầu cho hễ ai tin Con ấy không bị hư mất mà được sự sống đời đời.',
    'Giăng 8:12':
        'Đức Chúa Giê-xu lại phán cùng chúng rằng: Ta là sự sáng của thế gian; người nào theo Ta, chẳng đi trong nơi tối tăm, nhưng có ánh sáng của sự sống.',
    'Giăng 8:32': 'Các ngươi sẽ biết lẽ thật, và lẽ thật sẽ buông tha các ngươi.',
    'Giăng 10:10':
        'Kẻ trộm chỉ đến để cướp giết và hủy diệt; còn Ta đã đến, hầu cho chiên được sự sống, và được sự sống dư dật.',
    'Giăng 13:34':
        'Ta ban cho các ngươi một điều răn mới, nghĩa là các ngươi phải yêu nhau; như Ta đã yêu các ngươi thể nào, thì các ngươi cũng hãy yêu nhau thể ấy.',
    'Giăng 14:6':
        'Đức Chúa Giê-xu đáp rằng: Ta là đường đi, lẽ thật, và sự sống; chẳng bởi Ta thì không ai được đến cùng Cha.',
    'Giăng 14:27':
        'Ta để sự bình an lại cho các ngươi; Ta ban sự bình an Ta cho các ngươi; Ta cho các ngươi sự bình an chẳng phải như thế gian cho. Lòng các ngươi chớ bối rối và đừng sợ hãi.',
    'Giăng 15:5':
        'Ta là gốc nho, các ngươi là nhánh. Ai cứ ở trong Ta và Ta trong họ thì sinh ra lắm trái; vì ngoài Ta, các ngươi chẳng làm chi được.',
    'Giăng 16:33':
        'Ta đã bảo các ngươi những điều đó, hầu cho các ngươi có lòng bình yên trong Ta. Các ngươi sẽ có sự hoạn nạn trong thế gian, nhưng hãy cứ vững lòng, Ta đã thắng thế gian rồi!',

    // Công Vụ & Các Thư tín
    'Công Vụ 1:8':
        'Nhưng khi Đức Thánh Linh giáng trên các ngươi, thì các ngươi sẽ nhận lấy quyền phép, và làm chứng về Ta tại thành Giê-ru-sa-lem, cả xứ Giu-đê, xứ Sa-ma-ri, cho đến cùng trái đất.',
    'Công Vụ 2:42':
        'Vả, những người ấy bền lòng giữ lời dạy của các sứ đồ, sự thông công của anh em, lễ bẻ bánh, và sự cầu nguyện.',
    'Rô-ma 5:8':
        'Nhưng Đức Chúa Trời tỏ lòng yêu thương Ngài đối với chúng ta, khi chúng ta còn là người có tội, thì Đấng Christ vì chúng ta chịu chết.',
    'Rô-ma 8:1':
        'Cho nên hiện nay chẳng còn có sự đoán phạt nào cho những kẻ ở trong Đức Chúa Giê-xu Christ;',
    'Rô-ma 8:28':
        'Vả, chúng ta biết rằng mọi sự hiệp lại làm ích cho kẻ yêu mến Đức Chúa Trời, tức là cho kẻ được gọi theo ý muốn Ngài đã định.',
    'Rô-ma 8:38':
        'Vì tôi chắc rằng bất kỳ sự chết, sự sống, các thiên sứ, các kẻ cầm quyền, việc bây giờ, việc hầu đến, quyền phép,',
    'Rô-ma 8:39':
        'Bề cao, hay là bề sâu, hoặc một vật nào, chẳng có thể phân rẽ chúng ta khỏi sự yêu thương mà Đức Chúa Trời đã chứng cho chúng ta trong Đức Chúa Giê-xu Christ, là Chúa chúng ta.',
    'Rô-ma 12:2':
        'Đừng làm theo đời này, nhưng hãy biến hóa bởi sự đổi mới của tâm thần mình, để thử cho biết ý muốn tốt lành, đẹp lòng và trọn vẹn của Đức Chúa Trời là thể nào.',
    'Rô-ma 15:13':
        'Xin Đức Chúa Trời của sự trông cậy làm cho anh em đầy dẫy mọi điều vui vẻ và mọi điều bình an trong đức tin, hầu cho anh em nhờ quyền phép Đức Thánh Linh được dư dật sự trông cậy!',
    '1 Cô-rinh-tô 10:13':
        'Những sự cám dỗ đến cho anh em, chẳng có sự nào quá sức loài người. Đức Chúa Trời là thành tín, Ngài chẳng hề cho anh em bị cám dỗ quá sức mình đâu; nhưng trong sự cám dỗ, Ngài cũng mở đàng cho ra khỏi, để anh em có thể chịu được.',
    '1 Cô-rinh-tô 13:4':
        'Tình yêu thương hay nhịn nhục; tình yêu thương hay nhân từ; tình yêu thương chẳng ghen tị, chẳng khoe mình, chẳng lên mình kiêu ngạo,',
    '1 Cô-rinh-tô 13:5':
        'Chẳng làm điều trái phép, chẳng kiếm tư lợi, chẳng nóng giận, chẳng nghi ngờ sự dữ,',
    '1 Cô-rinh-tô 13:6': 'Chẳng vui về điều bất công, nhưng vui trong lẽ thật.',
    '1 Cô-rinh-tô 13:7':
        'Tình yêu thương hay dung thứ mọi sự, tin mọi sự, trông cậy mọi sự, nín chịu mọi sự.',
    '1 Cô-rinh-tô 13:13':
        'Nên bây giờ còn có ba điều này: đức tin, sự trông cậy, tình yêu thương; nhưng điều trọng hơn trong ba điều ấy là tình yêu thương.',
    '1 Cô-rinh-tô 16:14': 'Mọi điều anh em làm, hãy lấy lòng yêu thương mà làm.',
    '2 Cô-rinh-tô 5:7': 'Vì chúng ta bước đi bởi đức tin, chớ chẳng phải bởi mắt thấy.',
    '2 Cô-rinh-tô 5:17':
        'Vậy, nếu ai ở trong Đấng Christ, thì nấy là người dựng nên mới; những sự cũ đã qua đi, này mọi sự đều trở nên mới.',
    '2 Cô-rinh-tô 12:9':
        'Nhưng Chúa phán rằng: Ân điển Ta đủ cho ngươi rồi, vì sức mạnh của Ta nên trọn vẹn trong sự yếu đuối.',
    'Ga-la-ti 2:20':
        'Tôi đã bị đóng đinh vào thập tự giá với Đấng Christ, mà tôi sống, không phải là tôi sống nữa, nhưng Đấng Christ sống trong tôi.',
    'Ga-la-ti 5:22':
        'Nhưng trái của Thánh Linh, ấy là lòng yêu thương, sự vui mừng, bình an, nhịn nhục, nhân từ, hiền lành, trung tín,',
    'Ga-la-ti 5:23': 'Mềm mại, tiết độ: không có luật pháp nào cấm các sự đó.',
    'Ê-phê-sô 2:8':
        'Vả, ấy là nhờ ân điển, bởi đức tin, mà anh em được cứu, điều đó không phải đến từ anh em, bèn là sự ban cho của Đức Chúa Trời.',
    'Ê-phê-sô 2:9': 'Ấy chẳng phải bởi việc làm đâu, hầu cho không ai khoe mình;',
    'Ê-phê-sô 2:10':
        'Vì chúng ta là việc Ngài làm ra, đã được dựng nên trong Đức Chúa Giê-xu Christ để làm việc lành mà Đức Chúa Trời đã sắm sẵn trước cho chúng ta làm theo.',
    'Ê-phê-sô 4:2':
        'Phải ăn ở cách rất khiêm nhường và mềm mại, phải nhịn nhục, lấy lòng yêu thương mà chìu nhau,',
    'Ê-phê-sô 4:3': 'Dùng dây hòa bình mà giữ gìn sự hiệp một của Thánh Linh.',
    'Phi-líp 4:4': 'Hãy vui mừng trong Chúa luôn luôn. Tôi lại còn nói nữa: hãy vui mừng đi.',
    'Phi-líp 4:6':
        'Chớ lo phiền chi hết, nhưng trong mọi sự hãy dùng lời cầu nguyện, nài xin, và sự tạ ơn mà trình các sự cầu xin của mình cho Đức Chúa Trời.',
    'Phi-líp 4:7':
        'Sự bình an của Đức Chúa Trời vượt quá mọi sự hiểu biết, sẽ giữ gìn lòng và ý tưởng anh em trong Đức Chúa Giê-xu Christ.',
    'Phi-líp 4:8':
        'Rốt lại, hỡi anh em, phàm điều chi chân thật, điều chi đáng tôn, điều chi công bình, điều chi thanh sạch, điều chi đáng yêu chuộng, điều chi có tiếng tốt, điều chi có nhân đức đáng khen, thì anh em phải nghĩ đến.',
    'Phi-líp 4:13': 'Tôi làm được mọi sự nhờ Đấng ban thêm sức cho tôi.',
    'Cô-lô-se 3:16':
        'Nguyền xin lời của Đấng Christ ở đầy trong lòng anh em, và anh em dư dật mọi sự khôn ngoan.',
    'Cô-lô-se 3:23':
        'Hễ làm việc gì, hãy hết lòng mà làm, như làm cho Chúa, chớ không phải làm cho người ta.',
    '1 Tê-sa-lô-ni-ca 5:16': 'Hãy vui mừng mãi mãi,',
    '1 Tê-sa-lô-ni-ca 5:17': 'Cầu nguyện không thôi,',
    '1 Tê-sa-lô-ni-ca 5:18':
        'Phàm việc gì cũng phải tạ ơn Chúa; vì ý muốn của Đức Chúa Trời trong Đức Chúa Giê-xu Christ đối với anh em là như vậy.',
    '2 Ti-mô-thê 1:7':
        'Vì Đức Chúa Trời chẳng ban cho chúng ta tâm thần nhút nhát, bèn là tâm thần mạnh mẽ, có tình thương yêu và dè giữ.',
    '2 Ti-mô-thê 3:16':
        'Cả Kinh Thánh đều là bởi Đức Chúa Trời soi dẫn, có ích cho sự dạy dỗ, bẻ trách, sửa trị, dạy người trong sự công bình.',
    'Hê-bơ-rơ 4:12':
        'Vì lời của Đức Chúa Trời là lời sống và linh nghiệm, sắc hơn gươm hai lưỡi, thấu vào đến đỗi chia hồn, linh, cốt, tủy, xem xét tư tưởng và ý định trong lòng.',
    'Hê-bơ-rơ 10:24':
        'Ai nấy hãy coi sóc nhau để khuyên giục về lòng yêu thương và việc tốt lành;',
    'Hê-bơ-rơ 10:25':
        'Chớ bỏ sự nhóm lại như mấy kẻ quen làm, nhưng phải khuyên bảo nhau, và hễ anh em thấy ngày ấy hầu gần chừng nào, thì càng phải làm như vậy chừng nấy.',
    'Hê-bơ-rơ 11:1':
        'Vả, đức tin là sự biết chắc vững vàng của những điều mình đương trông mong, là bằng cớ của những điều mình chẳng xem thấy.',
    'Hê-bơ-rơ 12:2':
        'Nhìn xem Đức Chúa Giê-xu, là cội rễ và cuối cùng của đức tin.',
    'Hê-bơ-rơ 13:8':
        'Đức Chúa Giê-xu Christ hôm qua, ngày nay, và cho đến đời đời không hề thay đổi.',
    'Gia-cơ 1:5':
        'Ví bằng trong anh em có kẻ kém khôn ngoan, hãy cầu xin Đức Chúa Trời, là Đấng ban cho mọi người cách rộng rãi, không trách móc ai, thì kẻ ấy sẽ được ban cho.',
    'Gia-cơ 1:19':
        'Hỡi anh em yêu dấu, anh em biết điều đó: người nào cũng phải mau nghe mà chậm nói, chậm giận.',
    '1 Phi-e-rơ 5:7':
        'Hãy trao mọi điều lo lắng mình cho Ngài, vì Ngài hay săn sóc anh em.',
    '1 Giăng 4:8':
        'Ai chẳng yêu, thì không biết Đức Chúa Trời; vì Đức Chúa Trời là sự yêu thương.',
    '1 Giăng 4:19': 'Chúng ta yêu, vì Chúa đã yêu chúng ta trước.',
    'Khải Huyền 3:20':
        'Này, Ta đứng ngoài cửa mà gõ; nếu ai nghe tiếng Ta mà mở cửa cho, thì Ta sẽ vào cùng người ấy, ăn bữa tối với người, và người với Ta.',
    'Khải Huyền 21:4':
        'Ngài sẽ lau ráo hết nước mắt khỏi mắt chúng, sẽ không có sự chết, cũng không có than khóc, kêu ca, hay là đau đớn nữa; vì những sự thứ nhất đã qua rồi.',
  };
}
