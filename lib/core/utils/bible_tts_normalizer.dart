/// Bộ chuẩn hóa văn bản đọc TTS tiếng Việt chuyên sâu cho Kinh Thánh & sách Hội Thánh:
/// 1. Đầy đủ 66 sách Kinh Thánh (39 Cựu Ước + 27 Tân Ước), hỗ trợ tên đầy đủ & viết tắt.
/// 2. Sách đánh số 1/2/3 hoặc I/II/III đọc đảo thành "nhất / nhì / ba" (vd: "1 Các Vua" / "I Các Vua" -> "Các Vua nhất").
/// 3. Địa chỉ Kinh Thánh: số trước `:` đọc là "đoạn", số sau `:` đọc là "câu", dấu `-` giữa hai số đọc là "đến".
///    Ví dụ: "Ma-thi-ơ 5:16-18" -> "Ma thi ơ đoạn năm câu mười sáu đến mười tám".
/// 4. Chữ "Christ" luôn giữ âm "i" (đọc "Cờ rít"), không đọc thành "ai".
/// 5. Số La Mã đọc như số tự nhiên tiếng Việt (vd: "Phần II" -> "Phần hai", "Thế kỷ XIX" -> "Thế kỷ mười chín").
class BibleTtsNormalizer {
  BibleTtsNormalizer._();

  static final RegExp _footnoteInlinePattern = RegExp(
    r'(?:\[\d+\]|[¹²³⁴⁵⁶⁷⁸⁹⁰]+)',
  );

  // --- Bảng 10 cặp/nhóm sách đánh số (1, 2, 3 / I, II, III) -> đọc "<Tên sách> nhất/nhì/ba" ---
  static final List<_NumberedBookSpec> _numberedBooks = [
    const _NumberedBookSpec(
      spokenName: 'Sa mu ên',
      aliases: ['Sa-mu-ên', 'Sa mu ên', 'Samuên', 'Sa-mu-en', 'Sam', 'Sa'],
    ),
    const _NumberedBookSpec(
      spokenName: 'Các Vua',
      aliases: ['Các Vua', 'Các-vua', 'Vua', 'CV'],
    ),
    const _NumberedBookSpec(
      spokenName: 'Sử ký',
      aliases: ['Sử-ký', 'Sử ký', 'Sử Ký', 'Sử-kí', 'Sử kí', 'Sử', 'Sk'],
    ),
    const _NumberedBookSpec(
      spokenName: 'Cô rinh tô',
      aliases: ['Cô-rinh-tô', 'Cô rinh tô', 'Côrintô', 'Cô-rin-tô', 'Cô', 'Cr'],
    ),
    const _NumberedBookSpec(
      spokenName: 'Tê sa lô ni ca',
      aliases: [
        'Tê-sa-lô-ni-ca',
        'Tê sa lô ni ca',
        'Têsalônica',
        'Tê-sa',
        'Tê',
        'Tx',
      ],
    ),
    const _NumberedBookSpec(
      spokenName: 'Ti mô thê',
      aliases: ['Ti-mô-thê', 'Ti mô thê', 'Timôthê', 'Ti-mô', 'Ti', 'Tm'],
    ),
    const _NumberedBookSpec(
      spokenName: 'Phi e rơ',
      aliases: ['Phi-e-rơ', 'Phi e rơ', 'Phierơ', 'Phi-ê-rơ', 'Phi', 'Pr'],
    ),
    const _NumberedBookSpec(
      spokenName: 'Giăng',
      aliases: ['Giăng', 'Giang', 'Gi', 'Ga'],
    ),
  ];

  // --- Toàn bộ các sách còn lại trong 66 sách Kinh Thánh (sắp xếp dài -> ngắn để khớp chính xác) ---
  static final List<_SingleBookSpec> _singleBooks = [
    // Cựu Ước
    const _SingleBookSpec('Phục truyền Luật lệ Ký', [
      'Phục-truyền Luật-lệ Ký',
      'Phục Truyền Luật Lệ Ký',
      'Phục-truyền',
      'Phục Truyền',
      'Phục',
      'Ph',
    ]),
    const _SingleBookSpec('Xuất Ê díp tô Ký', [
      'Xuất Ê-díp-tô Ký',
      'Xuất-ê-díp-tô Ký',
      'Xuất Ai Cập Ký',
      'Xuất Ai-cập Ký',
      'Xuất',
      'Xu',
    ]),
    const _SingleBookSpec('Sáng thế Ký', [
      'Sáng-thế Ký',
      'Sáng Thế Ký',
      'Sáng-thế-ký',
      'Sáng-thế',
      'Sáng Thế',
      'Sáng',
    ]),
    const _SingleBookSpec('Dân số Ký', [
      'Dân-số Ký',
      'Dân Số Ký',
      'Dân-số-ký',
      'Dân-số',
      'Dân Số',
      'Ds',
    ]),
    const _SingleBookSpec('Lê vi Ký', [
      'Lê-vi Ký',
      'Lê Vi Ký',
      'Lê-vi-ký',
      'Lê-vi',
      'Lv',
    ]),
    const _SingleBookSpec('Các Quan Xét', [
      'Các Quan Xét',
      'Các Quan-xét',
      'Quan Xét',
      'Cqx',
      'Qx',
    ]),
    const _SingleBookSpec('Giô suê', ['Giô-suê', 'Giô Suê', 'Giôsuê', 'Gs']),
    const _SingleBookSpec('Ru tơ', ['Ru-tơ', 'Ru Tơ', 'Rutơ']),
    const _SingleBookSpec('Ê xơ ra', ['Ê-xơ-ra', 'E-xơ-ra', 'Êxơra', 'Exr']),
    const _SingleBookSpec('Nê hê mi', ['Nê-hê-mi', 'Nê Hê Mi', 'Nêhêmi']),
    const _SingleBookSpec('Ê xơ tê', ['Ê-xơ-tê', 'E-xơ-tê', 'Êxơtê', 'Êxt']),
    const _SingleBookSpec('Gióp', ['Gióp', 'Gp']),
    const _SingleBookSpec('Thi thiên', ['Thi-thiên', 'Thi Thiên', 'Tv', 'Th']),
    const _SingleBookSpec('Châm ngôn', ['Châm-ngôn', 'Châm Ngôn', 'Châm', 'Cn']),
    const _SingleBookSpec('Truyền đạo', ['Truyền-đạo', 'Truyền Đạo', 'Trđ', 'Tđ']),
    const _SingleBookSpec('Nhã ca', ['Nhã-ca', 'Nhã Ca', 'Nc']),
    const _SingleBookSpec('Ê sai', ['Ê-sai', 'Ê Sai', 'Êsai', 'Ês']),
    const _SingleBookSpec('Giê rê mi', ['Giê-rê-mi', 'Giê Rê Mi', 'Giêrêmi']),
    const _SingleBookSpec('Ca thương', ['Ca-thương', 'Ca Thương', 'Ct']),
    const _SingleBookSpec('Ê xê chi ên', ['Ê-xê-chi-ên', 'Ê Xê Chi Ên', 'Êx']),
    const _SingleBookSpec('Đa ni ên', ['Đa-ni-ên', 'Đa Ni Ên', 'Đaniên']),
    const _SingleBookSpec('Ô sê', ['Ô-sê', 'Ô Sê', 'Ôsê', 'Ôs']),
    const _SingleBookSpec('Giô ên', ['Giô-ên', 'Giô Ên', 'Giôên']),
    const _SingleBookSpec('A mốt', ['A-mốt', 'A Mốt', 'Amốt']),
    const _SingleBookSpec('Áp đia', ['Áp-đia', 'Áp Đia', 'Ápđia']),
    const _SingleBookSpec('Giô na', ['Giô-na', 'Giô Na', 'Giôna', 'Gn']),
    const _SingleBookSpec('Mi chê', ['Mi-chê', 'Mi Chê', 'Michê']),
    const _SingleBookSpec('Na hum', ['Na-hum', 'Na Hum', 'Nahum']),
    const _SingleBookSpec('Ha ba cúc', ['Ha-ba-cúc', 'Ha Ba Cúc', 'Habacúc']),
    const _SingleBookSpec('Sô phô ni', ['Sô-phô-ni', 'Sô Phô Ni', 'Sôphôni']),
    const _SingleBookSpec('A ghê', ['A-ghê', 'A Ghê', 'Aghê']),
    const _SingleBookSpec('Xa cha ri', ['Xa-cha-ri', 'Xa Cha Ri', 'Xachari']),
    const _SingleBookSpec('Ma la chi', ['Ma-la-chi', 'Ma La Chi', 'Malachi', 'Mal']),

    // Tân Ước
    const _SingleBookSpec('Công vụ Các Sứ đồ', [
      'Công-vụ Các Sứ-đồ',
      'Công Vụ Các Sứ Đồ',
    ]),
    const _SingleBookSpec('Công vụ', ['Công-vụ', 'Công Vụ', 'Cv']),
    const _SingleBookSpec('Ma thi ơ', ['Ma-thi-ơ', 'Ma Thi Ơ', 'Mathiơ', 'Mat', 'Mt']),
    const _SingleBookSpec('Mác', ['Mác', 'Mác-cơ', 'Mc', 'Mk']),
    const _SingleBookSpec('Lu ca', ['Lu-ca', 'Lu Ca', 'Luca', 'Lu', 'Lc']),
    const _SingleBookSpec('Giăng', ['Giăng', 'Giang', 'Gi']),
    const _SingleBookSpec('Rô ma', ['Rô-ma', 'Rô Ma', 'Rôma', 'Rô', 'Rm']),
    const _SingleBookSpec('Ga la ti', ['Ga-la-ti', 'Ga La Ti', 'Galati', 'Gl']),
    const _SingleBookSpec('Ê phê sô', ['Ê-phê-sô', 'Ê Phê Sô', 'Êphêsô', 'Êph', 'Ep']),
    const _SingleBookSpec('Phi líp', ['Phi-líp', 'Phi Líp', 'Philíp', 'Phl', 'Pl']),
    const _SingleBookSpec('Cô lô se', ['Cô-lô-se', 'Cô Lô Se', 'Côlôse', 'Côl', 'Cl']),
    const _SingleBookSpec('Tít', ['Tít', 'Tit']),
    const _SingleBookSpec('Phi lê môn', ['Phi-lê-môn', 'Phi Lê Môn', 'Philêmôn', 'Phm']),
    const _SingleBookSpec('Hê bơ rơ', ['Hê-bơ-rơ', 'Hê Bơ Rơ', 'Hêbơrơ', 'Hb']),
    const _SingleBookSpec('Gia cơ', ['Gia-cơ', 'Gia Cơ', 'Giacơ', 'Giac', 'Gc']),
    const _SingleBookSpec('Giu đe', ['Giu-đe', 'Giu Đe', 'Giuđe', 'Gđ']),
    const _SingleBookSpec('Khải huyền', [
      'Khải-huyền',
      'Khải Huyền',
      'Khải-thị',
      'Khải Thị',
      'Kh',
    ]),
  ];

  // RegExp tổng hợp cho phần địa chỉ chương:câu đứng sau tên sách Kinh Thánh:
  // Hỗ trợ:
  // - 5:16-18
  // - 5:16-6:4
  // - 5:16, 18-20
  // - 5:16
  // - 23 (chỉ có số đoạn)
  static const String _refSuffixPattern =
      r'(\d+(?:\s*:\s*\d+(?:\s*[-–—]\s*\d+(?:\s*:\s*\d+)?)?(?:\s*,\s*\d+(?:\s*[-–—]\s*\d+)?)*)?)';

  static final RegExp _numberedBookRegex = _buildNumberedBookRegex();
  static final RegExp _singleBookRegex = _buildSingleBookRegex();

  static final Map<String, String> _numberedAliasToSpoken = _buildNumberedAliasMap();
  static final Map<String, String> _singleAliasToSpoken = _buildSingleAliasMap();

  static RegExp _buildNumberedBookRegex() {
    final allAliases = _numberedBooks
        .expand((b) => b.aliases)
        .toList()
      ..sort((a, b) => b.length.compareTo(a.length));
    final escaped = allAliases.map(RegExp.escape).join('|');
    return RegExp(
      r'(?<![\p{L}\p{N}])(III|II|I|3|2|1)\s*\.?\s*(' +
          escaped +
          r')\.?(?:\s+' +
          _refSuffixPattern +
          r')?(?![\p{L}\p{N}])',
      caseSensitive: false,
      unicode: true,
    );
  }

  static RegExp _buildSingleBookRegex() {
    final allAliases = _singleBooks
        .expand((b) => b.aliases)
        .toList()
      ..sort((a, b) => b.length.compareTo(a.length));
    final escaped = allAliases.map(RegExp.escape).join('|');
    // Chỉ khớp sách đơn khi theo sau là số chương/câu (hoặc dấu chấm + số chương:câu)
    // để tránh đổi nhầm từ thông thường như "Gi", "Lu", "Sáng", "Dân" khi không phải địa chỉ Kinh Thánh.
    return RegExp(
      r'(?<![\p{L}\p{N}])(' +
          escaped +
          r')\.?\s+' +
          _refSuffixPattern +
          r'(?![\p{L}\p{N}])',
      caseSensitive: false,
      unicode: true,
    );
  }

  static Map<String, String> _buildNumberedAliasMap() {
    final map = <String, String>{};
    for (final spec in _numberedBooks) {
      for (final a in spec.aliases) {
        map[a.toLowerCase()] = spec.spokenName;
      }
    }
    return map;
  }

  static Map<String, String> _buildSingleAliasMap() {
    final map = <String, String>{};
    for (final spec in _singleBooks) {
      for (final a in spec.aliases) {
        map[a.toLowerCase()] = spec.spokenName;
      }
    }
    return map;
  }

  /// Chuẩn hóa toàn diện một câu trước khi đưa vào bộ đọc VieNeu ONNX / Device TTS.
  static String normalize(String raw) {
    var text = raw.replaceAll(_footnoteInlinePattern, '');

    // 1. Chuyển đổi các sách Kinh Thánh đánh số (1/2/3 hoặc I/II/III -> nhất/nhì/ba)
    //    kèm địa chỉ đoạn:câu nếu có (vd: "I Các Vua 19:11-12" -> "Các Vua nhất đoạn mười chín câu mười một đến mười hai")
    text = text.replaceAllMapped(_numberedBookRegex, (m) {
      final rawPrefix = (m.group(1) ?? '').toUpperCase();
      final rawBook = (m.group(2) ?? '').trim();
      final rawRef = (m.group(3) ?? '').trim();

      // Với tên viết tắt ngắn hoặc từ "Vua", chỉ khớp khi đi kèm số đoạn/câu
      if ((rawBook.length <= 3 || rawBook.toLowerCase() == 'vua') &&
          rawRef.isEmpty) {
        return m.group(0)!;
      }

      final spokenBook = _numberedAliasToSpoken[rawBook.toLowerCase()] ??
          rawBook.replaceAll('-', ' ');
      final ordinal = _bookOrdinal(rawPrefix);
      if (rawRef.isEmpty) {
        return '$spokenBook $ordinal';
      }
      return '$spokenBook $ordinal ${_speakBibleNumbers(rawRef)}';
    });

    // 2. Chuyển đổi các sách Kinh Thánh còn lại kèm địa chỉ (vd: "Ma-thi-ơ 5:16-18")
    text = text.replaceAllMapped(_singleBookRegex, (m) {
      final rawBook = (m.group(1) ?? '').trim();
      final rawRef = (m.group(2) ?? '').trim();

      // Với viết tắt ngắn <= 2 ký tự (như "Th", "Gi", "Lu", "Ga"), chỉ khớp khi có dấu `:` (chương:câu)
      // để tránh đổi nhầm từ tiếng Việt thông thường.
      if (rawBook.length <= 2 && !rawRef.contains(':')) {
        return m.group(0)!;
      }

      final spokenBook = _singleAliasToSpoken[rawBook.toLowerCase()] ??
          rawBook.replaceAll('-', ' ');
      return '$spokenBook ${_speakBibleNumbers(rawRef)}';
    });

    // 3. Mọi cụm địa chỉ số có dấu `:` còn sót lại (vd: "5:16-18", "12:1-2") -> "đoạn năm câu mười sáu đến mười tám"
    text = text.replaceAllMapped(
      RegExp(
        r'(?<![\p{L}\p{N}:])(\d+)\s*:\s*(\d+(?:\s*[-–—]\s*\d+(?:\s*:\s*\d+)?)?(?:\s*,\s*\d+(?:\s*[-–—]\s*\d+)?)*)(?![\p{L}\p{N}:])',
        unicode: true,
      ),
      (m) => _speakBibleNumbers('${m.group(1)}:${m.group(2)}'),
    );

    // 4. Dấu `-` ở giữa hai số (còn lại trong câu, vd: "câu 16-18", "trang 42-48") -> "đến"
    text = text.replaceAllMapped(
      RegExp(r'(\d+)\s*[-–—]\s*(\d+)'),
      (m) =>
          '${numberToVietnameseWords(int.parse(m.group(1)!))} đến ${numberToVietnameseWords(int.parse(m.group(2)!))}',
    );

    // 5. Chữ "Christ" đọc một âm tiết kiểu tiếng Anh nhưng giữ âm "i" (kɹˈiːst / Krist),
    //    tuyệt đối không đọc thành "ai" và không tách thành "Cờ rít"
    text = text.replaceAllMapped(
      RegExp(r"(?<![\p{L}])Christ(?:'s)?(?![\p{L}])", caseSensitive: false, unicode: true),
      (_) => 'Krist',
    );

    // 6. Số La Mã đọc như số tự nhiên tiếng Việt (vd: "Phần II" -> "Phần hai", "Thế kỷ XIX" -> "Thế kỷ mười chín")
    text = _normalizeRomanNumerals(text);

    // 7. Tên riêng Kinh Thánh có gạch nối còn lại trong mạch văn (vd: Giê-xu -> Giê xu, Ma-thi-ơ -> Ma thi ơ)
    text = text.replaceAllMapped(
      RegExp(r'([\p{L}])-([\p{L}])', unicode: true),
      (m) => '${m.group(1)} ${m.group(2)}',
    );

    return text.replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  static String _bookOrdinal(String prefix) {
    switch (prefix) {
      case '1':
      case 'I':
        return 'nhất';
      case '2':
      case 'II':
        return 'nhì';
      case '3':
      case 'III':
        return 'ba';
      default:
        return prefix;
    }
  }

  /// Chuyển cụm số địa chỉ Kinh Thánh:
  /// - `5:16-18` -> `đoạn năm câu mười sáu đến mười tám`
  /// - `5:16-6:4` -> `đoạn năm câu mười sáu đến đoạn sáu câu bốn`
  /// - `5:16, 18-20` -> `đoạn năm câu mười sáu, mười tám đến hai mươi`
  /// - `23` -> `đoạn hai mươi ba`
  static String _speakBibleNumbers(String ref) {
    final cleaned = ref.trim();
    if (!cleaned.contains(':')) {
      final n = int.tryParse(cleaned);
      if (n != null) return 'đoạn ${numberToVietnameseWords(n)}';
      return cleaned;
    }

    // Trường hợp kéo dài sang đoạn khác: vd `5:16-6:4`
    final crossChapter = RegExp(
      r'^(\d+)\s*:\s*(\d+)\s*[-–—]\s*(\d+)\s*:\s*(\d+)$',
    ).firstMatch(cleaned);
    if (crossChapter != null) {
      final ch1 = numberToVietnameseWords(int.parse(crossChapter.group(1)!));
      final v1 = numberToVietnameseWords(int.parse(crossChapter.group(2)!));
      final ch2 = numberToVietnameseWords(int.parse(crossChapter.group(3)!));
      final v2 = numberToVietnameseWords(int.parse(crossChapter.group(4)!));
      return 'đoạn $ch1 câu $v1 đến đoạn $ch2 câu $v2';
    }

    final colonPos = cleaned.indexOf(':');
    final chapterPart = cleaned.substring(0, colonPos).trim();
    final versePart = cleaned.substring(colonPos + 1).trim();

    final chNum = int.tryParse(chapterPart);
    final spokenChapter =
        chNum != null ? numberToVietnameseWords(chNum) : chapterPart;

    final verseGroups = versePart.split(',').map((g) => g.trim()).where((g) => g.isNotEmpty);
    final spokenGroups = <String>[];
    for (final g in verseGroups) {
      final rangeMatch = RegExp(r'^(\d+)\s*[-–—]\s*(\d+)$').firstMatch(g);
      if (rangeMatch != null) {
        final vStart = numberToVietnameseWords(int.parse(rangeMatch.group(1)!));
        final vEnd = numberToVietnameseWords(int.parse(rangeMatch.group(2)!));
        spokenGroups.add('$vStart đến $vEnd');
      } else {
        final single = int.tryParse(g);
        spokenGroups.add(single != null ? numberToVietnameseWords(single) : g);
      }
    }

    return 'đoạn $spokenChapter câu ${spokenGroups.join(', ')}';
  }

  // --- Đọc số La Mã như số tự nhiên ---
  static final RegExp _contextualRoman = RegExp(
    r'\b(Phần|Chương|Mục|Bài|Tập|Quyển|Thế kỷ|Thế kỉ|Đoạn|Hồi|Kỳ|Cấp|Loại|Bảng|Hình|Phụ lục|Vua|Hoàng đế|Giáo hoàng)\s+([IVXLCDM]+)\b',
    caseSensitive: false,
    unicode: true,
  );

  // Số La Mã độc lập (in hoa, >= 2 ký tự như II, III, IV, VI, IX, XII, XIX, XXI...
  // hoặc I/V/X đứng đầu câu kèm dấu chấm/hai chấm/ngoặc đóng như "I. Mở đầu", "V)")
  static final RegExp _standaloneRomanMulti = RegExp(
    r'(?<![\p{L}\p{N}])(M{0,3}(?:CM|CD|D?C{0,3})(?:XC|XL|L?X{0,3})(?:IX|IV|V?I{0,3}))(?![\p{L}\p{N}])',
    unicode: true,
  );

  static String _normalizeRomanNumerals(String input) {
    // 1. Số La Mã đi sau từ chỉ định (kể cả 1 ký tự như "Phần I", "Chương V", "Mục X")
    var out = input.replaceAllMapped(_contextualRoman, (m) {
      final label = m.group(1)!;
      final roman = m.group(2)!;
      final val = parseRomanNumeral(roman);
      if (val == null) return m.group(0)!;
      return '$label ${numberToVietnameseWords(val)}';
    });

    // 2. Số La Mã ở đầu dòng / đầu mục kèm dấu `.`, `:`, `)` (vd: "I. Khởi đầu", "IV: Tổng kết")
    out = out.replaceAllMapped(
      RegExp(r'(^|[\n(]\s*)([IVXLCDM]{1,7})(?=\s*[.):])'),
      (m) {
        final lead = m.group(1)!;
        final roman = m.group(2)!;
        final val = parseRomanNumeral(roman);
        if (val == null) return m.group(0)!;
        return '$lead${numberToVietnameseWords(val)}';
      },
    );

    // 3. Số La Mã in hoa >= 2 ký tự đứng độc lập trong câu (II, III, IV, VI, IX, XII, XIX, XXI...)
    out = out.replaceAllMapped(_standaloneRomanMulti, (m) {
      final token = m.group(1) ?? '';
      if (token.length < 2) return token;
      // Tránh biến từ viết tắt tiếng Anh/kỹ thuật phổ biến như "CD", "CM", "DC", "ID", "ML", "MD", "DM"
      const skipAcronyms = {'CD', 'CM', 'DC', 'DM', 'MD', 'ML', 'CV', 'MC', 'MV'};
      if (skipAcronyms.contains(token)) return token;
      final val = parseRomanNumeral(token);
      if (val == null) return token;
      return numberToVietnameseWords(val);
    });

    return out;
  }

  /// Giải mã số La Mã hợp lệ (1..3999), trả về null nếu không hợp lệ.
  static int? parseRomanNumeral(String raw) {
    final s = raw.trim();
    if (s.isEmpty) return null;
    if (!RegExp(r'^M{0,3}(CM|CD|D?C{0,3})(XC|XL|L?X{0,3})(IX|IV|V?I{0,3})$')
        .hasMatch(s)) {
      return null;
    }
    const values = {
      'I': 1,
      'V': 5,
      'X': 10,
      'L': 50,
      'C': 100,
      'D': 500,
      'M': 1000,
    };
    var total = 0;
    for (var i = 0; i < s.length; i++) {
      final cur = values[s[i]]!;
      final next = i + 1 < s.length ? values[s[i + 1]]! : 0;
      if (cur < next) {
        total -= cur;
      } else {
        total += cur;
      }
    }
    return total > 0 ? total : null;
  }

  /// Đọc số tự nhiên sang chữ tiếng Việt tự nhiên (0 .. 999999).
  static String numberToVietnameseWords(int n) {
    if (n < 0) return 'âm ${numberToVietnameseWords(-n)}';
    const digits = [
      'không',
      'một',
      'hai',
      'ba',
      'bốn',
      'năm',
      'sáu',
      'bảy',
      'tám',
      'chín',
    ];
    if (n < 10) return digits[n];
    if (n < 20) {
      final ones = n % 10;
      if (ones == 0) return 'mười';
      if (ones == 5) return 'mười lăm';
      return 'mười ${digits[ones]}';
    }
    if (n < 100) {
      final tens = n ~/ 10;
      final ones = n % 10;
      if (ones == 0) return '${digits[tens]} mươi';
      if (ones == 1) return '${digits[tens]} mươi mốt';
      if (ones == 5) return '${digits[tens]} mươi lăm';
      return '${digits[tens]} mươi ${digits[ones]}';
    }
    if (n < 1000) {
      final hundreds = n ~/ 100;
      final rem = n % 100;
      if (rem == 0) return '${digits[hundreds]} trăm';
      if (rem < 10) return '${digits[hundreds]} trăm linh ${digits[rem]}';
      return '${digits[hundreds]} trăm ${numberToVietnameseWords(rem)}';
    }
    if (n < 1000000) {
      final thousands = n ~/ 1000;
      final rem = n % 1000;
      final head = '${numberToVietnameseWords(thousands)} nghìn';
      if (rem == 0) return head;
      if (rem < 10) return '$head không trăm linh ${digits[rem]}';
      if (rem < 100) return '$head không trăm ${numberToVietnameseWords(rem)}';
      return '$head ${numberToVietnameseWords(rem)}';
    }
    return n.toString();
  }
}

class _NumberedBookSpec {
  const _NumberedBookSpec({required this.spokenName, required this.aliases});
  final String spokenName;
  final List<String> aliases;
}

class _SingleBookSpec {
  const _SingleBookSpec(this.spokenName, this.aliases);
  final String spokenName;
  final List<String> aliases;
}
