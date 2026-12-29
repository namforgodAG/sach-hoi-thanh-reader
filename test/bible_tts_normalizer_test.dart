import 'package:church_reading_app/core/utils/bible_tts_normalizer.dart';
import 'package:church_reading_app/core/utils/text_utils.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('BibleTtsNormalizer — yêu cầu cụ thể của người dùng', () {
    test('Ma-thi-ơ 5:16-18 -> Ma thi ơ đoạn năm câu mười sáu đến mười tám', () {
      expect(
        TextUtils.normalizeForTts('Ma-thi-ơ 5:16-18'),
        'Ma thi ơ đoạn năm câu mười sáu đến mười tám',
      );
    });

    test('Sách Kinh Thánh đánh số 1/2/3 hoặc I/II/III đọc là nhất/nhì/ba', () {
      expect(BibleTtsNormalizer.normalize('1 Các Vua'), 'Các Vua nhất');
      expect(BibleTtsNormalizer.normalize('I Các Vua'), 'Các Vua nhất');
      expect(BibleTtsNormalizer.normalize('2 Các Vua'), 'Các Vua nhì');
      expect(BibleTtsNormalizer.normalize('II Các Vua'), 'Các Vua nhì');
      expect(
        BibleTtsNormalizer.normalize('I Các Vua 19:11-12'),
        'Các Vua nhất đoạn mười chín câu mười một đến mười hai',
      );
      expect(
        BibleTtsNormalizer.normalize('II Cô-rinh-tô 5:17'),
        'Cô rinh tô nhì đoạn năm câu mười bảy',
      );
      expect(
        BibleTtsNormalizer.normalize('1 Sa-mu-ên 17:45'),
        'Sa mu ên nhất đoạn mười bảy câu bốn mươi lăm',
      );
      expect(
        BibleTtsNormalizer.normalize('2 Ti-mô-thê 3:16-17'),
        'Ti mô thê nhì đoạn ba câu mười sáu đến mười bảy',
      );
      expect(
        BibleTtsNormalizer.normalize('3 Giăng 1:4'),
        'Giăng ba đoạn một câu bốn',
      );
    });

    test('Chữ Christ đọc kiểu tiếng Anh 1 âm tiết giữ âm i (Krist / kɹˈiːst)', () {
      expect(BibleTtsNormalizer.normalize('Đấng Christ'), 'Đấng Krist');
      expect(
        BibleTtsNormalizer.normalize('Chúa Giê-xu Christ là Cứu Chúa'),
        'Chúa Giê xu Krist là Cứu Chúa',
      );
    });

    test('Số La Mã đọc như số tự nhiên tiếng Việt', () {
      expect(BibleTtsNormalizer.normalize('Phần I'), 'Phần một');
      expect(BibleTtsNormalizer.normalize('Phần II'), 'Phần hai');
      expect(BibleTtsNormalizer.normalize('Chương IV'), 'Chương bốn');
      expect(
        BibleTtsNormalizer.normalize('Thế kỷ XIX và Thế kỷ XXI'),
        'Thế kỷ mười chín và Thế kỷ hai mươi mốt',
      );
      expect(
        BibleTtsNormalizer.normalize('III. Kết luận'),
        'ba. Kết luận',
      );
      expect(
        BibleTtsNormalizer.normalize('Giai đoạn XII rất quan trọng.'),
        'Giai đoạn mười hai rất quan trọng.',
      );
    });

    test('Đầy đủ cả 66 sách Kinh Thánh (39 Cựu Ước + 27 Tân Ước)', () {
      final all66 = <String, String>{
        // 39 Cựu Ước
        'Sáng-thế Ký 1:1': 'Sáng thế Ký đoạn một câu một',
        'Xuất Ê-díp-tô Ký 20:3': 'Xuất Ê díp tô Ký đoạn hai mươi câu ba',
        'Lê-vi Ký 19:18': 'Lê vi Ký đoạn mười chín câu mười tám',
        'Dân-số Ký 6:24-26':
            'Dân số Ký đoạn sáu câu hai mươi bốn đến hai mươi sáu',
        'Phục-truyền Luật-lệ Ký 6:4':
            'Phục truyền Luật lệ Ký đoạn sáu câu bốn',
        'Giô-suê 1:9': 'Giô suê đoạn một câu chín',
        'Các Quan Xét 2:16': 'Các Quan Xét đoạn hai câu mười sáu',
        'Ru-tơ 1:16': 'Ru tơ đoạn một câu mười sáu',
        '1 Sa-mu-ên 3:10': 'Sa mu ên nhất đoạn ba câu mười',
        '2 Sa-mu-ên 7:22': 'Sa mu ên nhì đoạn bảy câu hai mươi hai',
        '1 Các Vua 8:23': 'Các Vua nhất đoạn tám câu hai mươi ba',
        '2 Các Vua 2:9': 'Các Vua nhì đoạn hai câu chín',
        '1 Sử-ký 16:34': 'Sử ký nhất đoạn mười sáu câu ba mươi bốn',
        '2 Sử-ký 7:14': 'Sử ký nhì đoạn bảy câu mười bốn',
        'E-xơ-ra 7:10': 'Ê xơ ra đoạn bảy câu mười',
        'Nê-hê-mi 8:10': 'Nê hê mi đoạn tám câu mười',
        'Ê-xơ-tê 4:14': 'Ê xơ tê đoạn bốn câu mười bốn',
        'Gióp 19:25': 'Gióp đoạn mười chín câu hai mươi lăm',
        'Thi-thiên 119:105':
            'Thi thiên đoạn một trăm mười chín câu một trăm linh năm',
        'Châm-ngôn 3:5-6': 'Châm ngôn đoạn ba câu năm đến sáu',
        'Truyền-đạo 3:1': 'Truyền đạo đoạn ba câu một',
        'Nhã-ca 2:4': 'Nhã ca đoạn hai câu bốn',
        'Ê-sai 40:31': 'Ê sai đoạn bốn mươi câu ba mươi mốt',
        'Giê-rê-mi 29:11': 'Giê rê mi đoạn hai mươi chín câu mười một',
        'Ca-thương 3:22-23':
            'Ca thương đoạn ba câu hai mươi hai đến hai mươi ba',
        'Ê-xê-chi-ên 36:26': 'Ê xê chi ên đoạn ba mươi sáu câu hai mươi sáu',
        'Đa-ni-ên 6:22': 'Đa ni ên đoạn sáu câu hai mươi hai',
        'Ô-sê 6:6': 'Ô sê đoạn sáu câu sáu',
        'Giô-ên 2:28': 'Giô ên đoạn hai câu hai mươi tám',
        'A-mốt 5:24': 'A mốt đoạn năm câu hai mươi bốn',
        'Áp-đia 1:15': 'Áp đia đoạn một câu mười lăm',
        'Giô-na 2:9': 'Giô na đoạn hai câu chín',
        'Mi-chê 6:8': 'Mi chê đoạn sáu câu tám',
        'Na-hum 1:7': 'Na hum đoạn một câu bảy',
        'Ha-ba-cúc 2:4': 'Ha ba cúc đoạn hai câu bốn',
        'Sô-phô-ni 3:17': 'Sô phô ni đoạn ba câu mười bảy',
        'A-ghê 2:4': 'A ghê đoạn hai câu bốn',
        'Xa-cha-ri 4:6': 'Xa cha ri đoạn bốn câu sáu',
        'Ma-la-chi 3:10': 'Ma la chi đoạn ba câu mười',
        // 27 Tân Ước
        'Ma-thi-ơ 5:16-18': 'Ma thi ơ đoạn năm câu mười sáu đến mười tám',
        'Mác 10:45': 'Mác đoạn mười câu bốn mươi lăm',
        'Lu-ca 2:14': 'Lu ca đoạn hai câu mười bốn',
        'Giăng 3:16': 'Giăng đoạn ba câu mười sáu',
        'Công-vụ 2:42': 'Công vụ đoạn hai câu bốn mươi hai',
        'Rô-ma 8:28': 'Rô ma đoạn tám câu hai mươi tám',
        '1 Cô-rinh-tô 13:4-7': 'Cô rinh tô nhất đoạn mười ba câu bốn đến bảy',
        '2 Cô-rinh-tô 5:17': 'Cô rinh tô nhì đoạn năm câu mười bảy',
        'Ga-la-ti 5:22-23':
            'Ga la ti đoạn năm câu hai mươi hai đến hai mươi ba',
        'Ê-phê-sô 2:8-9': 'Ê phê sô đoạn hai câu tám đến chín',
        'Phi-líp 4:13': 'Phi líp đoạn bốn câu mười ba',
        'Cô-lô-se 3:23': 'Cô lô se đoạn ba câu hai mươi ba',
        '1 Tê-sa-lô-ni-ca 5:16-18':
            'Tê sa lô ni ca nhất đoạn năm câu mười sáu đến mười tám',
        '2 Tê-sa-lô-ni-ca 3:3': 'Tê sa lô ni ca nhì đoạn ba câu ba',
        '1 Ti-mô-thê 4:12': 'Ti mô thê nhất đoạn bốn câu mười hai',
        '2 Ti-mô-thê 1:7': 'Ti mô thê nhì đoạn một câu bảy',
        'Tít 2:11': 'Tít đoạn hai câu mười một',
        'Phi-lê-môn 1:6': 'Phi lê môn đoạn một câu sáu',
        'Hê-bơ-rơ 11:1': 'Hê bơ rơ đoạn mười một câu một',
        'Gia-cơ 1:5': 'Gia cơ đoạn một câu năm',
        '1 Phi-e-rơ 5:7': 'Phi e rơ nhất đoạn năm câu bảy',
        '2 Phi-e-rơ 3:9': 'Phi e rơ nhì đoạn ba câu chín',
        '1 Giăng 4:8': 'Giăng nhất đoạn bốn câu tám',
        '2 Giăng 1:6': 'Giăng nhì đoạn một câu sáu',
        '3 Giăng 1:2': 'Giăng ba đoạn một câu hai',
        'Giu-đe 1:24-25':
            'Giu đe đoạn một câu hai mươi bốn đến hai mươi lăm',
        'Khải-huyền 21:4': 'Khải huyền đoạn hai mươi mốt câu bốn',
      };

      expect(all66.length, 66);
      for (final entry in all66.entries) {
        expect(
          BibleTtsNormalizer.normalize(entry.key),
          entry.value,
          reason: 'Sai khi chuẩn hóa: ${entry.key}',
        );
      }
    });
  });
}
