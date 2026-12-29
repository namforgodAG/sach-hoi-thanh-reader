import 'package:church_reading_app/models/book.dart';

class SampleBooksData {
  SampleBooksData._();

  static List<Book> buildSampleBooks() {
    return [
      _anDienTrongTinhLang(),
      _buocDiTrongLoi(),
      _nhipSongHoiThanh(),
    ];
  }

  static Book _anDienTrongTinhLang() {
    return Book(
      id: 'sample_an_dien_tinh_lang',
      title: 'Ân Điển Trong Tĩnh Lặng',
      author: 'Mục sư Nguyễn Minh Khải',
      description:
          'Những trang suy ngẫm sâu lắng về đời sống cầu nguyện, sự bình an nội tâm và bước đi bền đỗ cùng Chúa giữa nhịp sống hiện đại.',
      category: 'Suy ngẫm & Tĩnh nguyện',
      coverAssetPath: 'assets/covers/cover_an_dien_tinh_lang.png',
      sourceFormat: 'EPUB',
      isSample: true,
      addedAtIso: '2026-01-10T08:00:00Z',
      footnotes: const {
        'fn1': BookFootnote(
          id: 'fn1',
          numberLabel: '1',
          plainText:
              'Xem thêm Dietrich Bonhoeffer, Đời Sống Chung (Life Together), bản dịch tiếng Việt, Nhà Xuất Bản Tôn Giáo, 2021, tr. 42–48.',
          italicParts: ['Đời Sống Chung', 'Life Together'],
        ),
        'fn2': BookFootnote(
          id: 'fn2',
          numberLabel: '2',
          plainText:
              'Từ tiếng Hê-bơ-rơ “raphah” trong Thi-thiên 46:10 mang nghĩa buông lỏng đôi tay đang gắng sức để đặt trọn lòng tin cậy nơi Đức Chúa Trời.',
          italicParts: ['raphah'],
        ),
        'fn3': BookFootnote(
          id: 'fn3',
          numberLabel: '3',
          plainText:
              'Richard J. Foster, Kỷ Luật Tâm Linh (Celebration of Discipline), HarperOne, ấn bản kỷ niệm, tr. 96.',
          italicParts: ['Kỷ Luật Tâm Linh', 'Celebration of Discipline'],
        ),
      },
      toc: const [
        TocEntry(
          id: 'toc_p1',
          title: 'Phần I: Nghệ thuật lắng nghe trong thinh lặng',
          chapterIndex: 0,
          level: 0,
          children: [
            TocEntry(
              id: 'toc_c1',
              title: 'Chương 1: Khoảng lặng đầu ngày',
              chapterIndex: 0,
              blockIndex: 0,
              level: 1,
              children: [
                TocEntry(
                  id: 'toc_c1_s1',
                  title: '1.1. Đặt điện thoại xuống, mở lòng ra',
                  chapterIndex: 0,
                  blockIndex: 4,
                  level: 2,
                ),
              ],
            ),
            TocEntry(
              id: 'toc_c2',
              title: 'Chương 2: Bình an giữa cơn bão',
              chapterIndex: 1,
              blockIndex: 0,
              level: 1,
            ),
          ],
        ),
        TocEntry(
          id: 'toc_p2',
          title: 'Phần II: Sống ân điển trong cộng đồng',
          chapterIndex: 2,
          level: 0,
          children: [
            TocEntry(
              id: 'toc_c3',
              title: 'Chương 3: Lời nói chữa lành & Tham khảo chọn lọc',
              chapterIndex: 2,
              blockIndex: 0,
              level: 1,
            ),
          ],
        ),
      ],
      chapters: const [
        BookChapter(
          id: 'ch_1',
          partTitle: 'PHẦN I: NGHỆ THUẬT LẮNG NGHE TRONG THINH LẶNG',
          title: 'Chương 1: Khoảng lặng đầu ngày',
          blocks: [
            ContentBlock(
              id: 'b_1_0',
              type: ContentBlockType.heading1,
              text: 'Chương 1: Khoảng lặng đầu ngày',
              centered: true,
              indentFirstLine: false,
            ),
            ContentBlock(
              id: 'b_1_1',
              type: ContentBlockType.scriptureBox,
              text:
                  'Hãy yên lặng và biết rằng Ta là Đức Chúa Trời; Ta sẽ được tôn cao trong các nước, cũng sẽ được tôn cao trên đất.',
              reference: 'Thi-thiên 46:10',
              indentFirstLine: false,
            ),
            ContentBlock(
              id: 'b_1_2',
              type: ContentBlockType.paragraph,
              text:
                  'Giữa thành phố luôn sáng đèn và những dòng tin nhắn nối tiếp nhau không dứt, thinh lặng đôi khi trở thành một điều xa xỉ. Thế nhưng, ngay trong khoảnh khắc sớm mai trước khi nhịp sống ồn ào bắt đầu, tâm hồn con người lại dễ chạm đến sự hiện diện dịu dàng của Đức Chúa Trời nhất.',
              richSegments: [
                InlineSegment(
                  text:
                      'Giữa thành phố luôn sáng đèn và những dòng tin nhắn nối tiếp nhau không dứt, thinh lặng đôi khi trở thành một điều xa xỉ. Thế nhưng, ngay trong khoảnh khắc sớm mai trước khi nhịp sống ồn ào bắt đầu, tâm hồn con người lại dễ chạm đến sự hiện diện dịu dàng của Đức Chúa Trời nhất.',
                ),
                InlineSegment(text: '1', footnoteId: 'fn1'),
                InlineSegment(
                  text:
                      ' Đó không phải là sự trống rỗng lạnh lẽo, mà là một không gian ấm áp để chúng ta thở chậm lại và nhận biết ân điển.',
                ),
              ],
            ),
            ContentBlock(
              id: 'b_1_3',
              type: ContentBlockType.paragraph,
              text:
                  '“Thưa mục sư, mỗi khi con ngồi yên để cầu nguyện, đầu óc con lại nghĩ đến hàng chục công việc dở dang. Con phải làm sao?” — một anh bạn trẻ đã hỏi tôi sau buổi nhóm tối thứ Tư. Tôi mỉm cười đáp: “Con không cần cố xua đuổi những nỗi lo ấy bằng sức riêng. Hãy gọi tên từng điều một, rồi nhẹ nhàng trao vào tay Chúa như đặt xuống một gánh nặng.”',
            ),
            ContentBlock(
              id: 'b_1_4',
              type: ContentBlockType.heading2,
              text: '1.1. Đặt điện thoại xuống, mở lòng ra',
              indentFirstLine: false,
            ),
            ContentBlock(
              id: 'b_1_5',
              type: ContentBlockType.paragraph,
              text:
                  'Khi Kinh Thánh nhắc chúng ta “hãy yên lặng”, nguyên ngữ không đòi hỏi chúng ta phải giấu đi mọi cảm xúc thật. Trái lại, yên lặng nghĩa là buông bỏ sự căng thẳng tự lực để tin cậy hoàn toàn.',
              richSegments: [
                InlineSegment(
                  text:
                      'Khi Kinh Thánh nhắc chúng ta “hãy yên lặng”, nguyên ngữ không đòi hỏi chúng ta phải giấu đi mọi cảm xúc thật.',
                ),
                InlineSegment(text: '2', footnoteId: 'fn2'),
                InlineSegment(
                  text:
                      ' Trái lại, yên lặng nghĩa là buông bỏ sự căng thẳng tự lực để tin cậy hoàn toàn vào Đấng chăn giữ linh hồn mình.',
                ),
              ],
            ),
            ContentBlock(
              id: 'b_1_6',
              type: ContentBlockType.blockquote,
              text:
                  'Người nào biết lắng nghe trong sự tĩnh lặng trước mặt Chúa sẽ nhận được sự khôn ngoan để nói lời đúng lúc giữa anh chị em mình.',
              indentFirstLine: false,
            ),
            ContentBlock(
              id: 'b_1_6b',
              type: ContentBlockType.paragraph,
              text:
                  'Trong Phần I này, chúng ta cùng suy ngẫm gương tiên tri Ê-li trong I Các Vua 19:11-12 khi lắng nghe tiếng êm dịu nhỏ nhẹ của Chúa, đồng thời sống chiếu sáng tình yêu Đấng Christ theo lời dạy trong Ma-thi-ơ 5:16-18.',
            ),
            ContentBlock(
              id: 'b_1_7',
              type: ContentBlockType.poetry,
              text:
                  'Sớm mai sương đọng bên thềm,\nLòng con lắng lại êm đềm trước Cha.\nMọi lo toan chợt lùi xa,\nChỉ còn tiếng Chúa thiết tha gọi mời.',
              indentFirstLine: false,
            ),
          ],
        ),
        BookChapter(
          id: 'ch_2',
          partTitle: 'PHẦN I: NGHỆ THUẬT LẮNG NGHE TRONG THINH LẶNG',
          title: 'Chương 2: Bình an giữa cơn bão',
          blocks: [
            ContentBlock(
              id: 'b_2_0',
              type: ContentBlockType.heading1,
              text: 'Chương 2: Bình an giữa cơn bão',
              centered: true,
              indentFirstLine: false,
            ),
            ContentBlock(
              id: 'b_2_1',
              type: ContentBlockType.paragraph,
              text:
                  'Sự bình an mà Chúa Giê-xu ban cho không lệ thuộc vào việc sóng gió bên ngoài có lập tức dừng lại hay không. Trên biển Ga-li-lê năm xưa, con thuyền của các môn đồ vẫn chao đảo giữa những ngọn sóng lớn, nhưng chính sự hiện diện của Thầy ở trên thuyền đã đổi thay hoàn toàn câu chuyện.',
            ),
            ContentBlock(
              id: 'b_2_2',
              type: ContentBlockType.paragraph,
              text:
                  '“Thầy ơi, chúng ta chết mất sao?” — tiếng kêu đầy hốt hoảng của các môn đồ cũng giống như tiếng lòng của chúng ta trước những biến cố bất ngờ. Chúa không trách móc sự yếu đuối của họ một cách cay nghiệt; Ngài đứng dậy, quở gió cùng sóng biển và hỏi bằng ánh mắt đầy thương xót: “Đức tin các ngươi ở đâu?”',
            ),
            ContentBlock(
              id: 'b_2_3',
              type: ContentBlockType.scriptureBox,
              text:
                  'Ta để sự bình an lại cho các ngươi; Ta ban sự bình an Ta cho các ngươi; Ta cho các ngươi sự bình an chẳng phải như thế gian cho. Lòng các ngươi chớ bối rối và đừng sợ hãi.',
              reference: 'Giăng 14:27',
              indentFirstLine: false,
            ),
            ContentBlock(
              id: 'b_2_4',
              type: ContentBlockType.paragraph,
              text:
                  'Thực hành kỷ luật tâm linh mỗi ngày giống như việc neo sâu con thuyền đức tin vào nền đá vững chắc trước khi mùa bão tới. Khi chúng ta đều đặn đọc Lời Chúa, nghe sách bồi linh và chia sẻ cùng nhóm nhỏ, tâm trí sẽ được rèn luyện để nhận ra tiếng Chúa ngay giữa những ngày giông tố.',
              richSegments: [
                InlineSegment(
                  text:
                      'Thực hành kỷ luật tâm linh mỗi ngày giống như việc neo sâu con thuyền đức tin vào nền đá vững chắc trước khi mùa bão tới.',
                ),
                InlineSegment(text: '3', footnoteId: 'fn3'),
                InlineSegment(
                  text:
                      ' Khi chúng ta đều đặn đọc Lời Chúa, nghe sách bồi linh và chia sẻ cùng nhóm nhỏ, tâm trí sẽ được rèn luyện để nhận ra tiếng Chúa ngay giữa những ngày giông tố.',
                ),
              ],
            ),
          ],
        ),
        BookChapter(
          id: 'ch_3',
          partTitle: 'PHẦN II: SỐNG ÂN ĐIỂN TRONG CỘNG ĐỒNG',
          title: 'Chương 3: Lời nói chữa lành & Tham khảo chọn lọc',
          blocks: [
            ContentBlock(
              id: 'b_3_0',
              type: ContentBlockType.heading1,
              text: 'Chương 3: Lời nói chữa lành',
              centered: true,
              indentFirstLine: false,
            ),
            ContentBlock(
              id: 'b_3_1',
              type: ContentBlockType.paragraph,
              text:
                  'Hội Thánh không phải là bảo tàng của những con người hoàn hảo, mà là mái nhà của những tấm lòng đang được ân điển biến đổi từng ngày. Một lời khích lệ chân thành, một tin nhắn hỏi thăm hay vài phút cầu thay cho nhau có thể nâng đỡ một người anh em đang chùn bước.',
            ),
            ContentBlock(
              id: 'b_3_2',
              type: ContentBlockType.divider,
              text: '',
              indentFirstLine: false,
            ),
            ContentBlock(
              id: 'b_3_3',
              type: ContentBlockType.heading2,
              text: 'Tham khảo chọn lọc',
              indentFirstLine: false,
            ),
            ContentBlock(
              id: 'b_3_4',
              type: ContentBlockType.bibliography,
              text:
                  'Bonhoeffer, Dietrich. Đời Sống Chung (Life Together). Dịch giả Lê Hoàng Phúc. Hà Nội: Nhà Xuất Bản Tôn Giáo, 2021.',
              richSegments: [
                InlineSegment(text: 'Bonhoeffer, Dietrich. '),
                InlineSegment(
                  text: 'Đời Sống Chung (Life Together)',
                  italic: true,
                ),
                InlineSegment(
                  text: '. Dịch giả Lê Hoàng Phúc. Hà Nội: Nhà Xuất Bản Tôn Giáo, 2021.',
                ),
              ],
              indentFirstLine: false,
            ),
            ContentBlock(
              id: 'b_3_5',
              type: ContentBlockType.bibliography,
              text:
                  'Foster, Richard J. Celebration of Discipline: The Path to Spiritual Growth. Ấn bản kỷ niệm 40 năm. New York: HarperOne, 2018.',
              richSegments: [
                InlineSegment(text: 'Foster, Richard J. '),
                InlineSegment(
                  text: 'Celebration of Discipline: The Path to Spiritual Growth',
                  italic: true,
                ),
                InlineSegment(
                  text: '. Ấn bản kỷ niệm 40 năm. New York: HarperOne, 2018.',
                ),
              ],
              indentFirstLine: false,
            ),
            ContentBlock(
              id: 'b_3_6',
              type: ContentBlockType.bibliography,
              text:
                  'Nouwen, Henri J. M. The Way of the Heart: Connecting with God Through Prayer, Wisdom, and Silence. New York: Ballantine Books, 1991.',
              richSegments: [
                InlineSegment(text: 'Nouwen, Henri J. M. '),
                InlineSegment(
                  text:
                      'The Way of the Heart: Connecting with God Through Prayer, Wisdom, and Silence',
                  italic: true,
                ),
                InlineSegment(text: '. New York: Ballantine Books, 1991.'),
              ],
              indentFirstLine: false,
            ),
          ],
        ),
      ],
    );
  }

  static Book _buocDiTrongLoi() {
    return Book(
      id: 'sample_buoc_di_trong_loi',
      title: 'Bước Đi Trong Lời Hằng Sống',
      author: 'Ban Nghiên Cứu Kinh Thánh',
      description:
          'Hướng dẫn phương pháp học Kinh Thánh quy nạp cho cá nhân và nhóm nhỏ, kết hợp đối chiếu mạch văn và ứng dụng thực tiễn.',
      category: 'Học Kinh Thánh',
      coverAssetPath: 'assets/covers/cover_buoc_di_trong_loi.png',
      sourceFormat: 'EPUB',
      isSample: true,
      addedAtIso: '2026-01-12T08:00:00Z',
      footnotes: const {
        'fn_w1': BookFootnote(
          id: 'fn_w1',
          numberLabel: '1',
          plainText:
              'Phương pháp quy nạp (Inductive Bible Study) gồm ba bước căn bản: Quan sát (Observation), Giải nghĩa (Interpretation) và Áp dụng (Application).',
          italicParts: [
            'Inductive Bible Study',
            'Observation',
            'Interpretation',
            'Application',
          ],
        ),
      },
      toc: const [
        TocEntry(
          id: 'w_toc_1',
          title: 'Chương 1: Ba bước đọc Lời Chúa sâu sắc',
          chapterIndex: 0,
          level: 0,
        ),
        TocEntry(
          id: 'w_toc_2',
          title: 'Chương 2: Đọc Kinh Thánh trong nhóm nhỏ',
          chapterIndex: 1,
          level: 0,
        ),
      ],
      chapters: const [
        BookChapter(
          id: 'w_ch_1',
          title: 'Chương 1: Ba bước đọc Lời Chúa sâu sắc',
          blocks: [
            ContentBlock(
              id: 'wb_1_0',
              type: ContentBlockType.heading1,
              text: 'Chương 1: Ba bước đọc Lời Chúa sâu sắc',
              centered: true,
              indentFirstLine: false,
            ),
            ContentBlock(
              id: 'wb_1_1',
              type: ContentBlockType.scriptureBox,
              text:
                  'Lời Chúa là ngọn đèn cho chơn tôi, ánh sáng cho đường lối tôi.',
              reference: 'Thi-thiên 119:105',
              indentFirstLine: false,
            ),
            ContentBlock(
              id: 'wb_1_2',
              type: ContentBlockType.paragraph,
              text:
                  'Đọc Kinh Thánh không giống như đọc lướt một bản tin buổi sáng. Để Lời Chúa thấm sâu vào nếp nghĩ, phương pháp học Kinh Thánh quy nạp giúp người đọc dừng lại đủ lâu để quan sát từng chi tiết nhỏ trong phân đoạn.',
              richSegments: [
                InlineSegment(
                  text:
                      'Đọc Kinh Thánh không giống như đọc lướt một bản tin buổi sáng. Để Lời Chúa thấm sâu vào nếp nghĩ, phương pháp học Kinh Thánh quy nạp',
                ),
                InlineSegment(text: '1', footnoteId: 'fn_w1'),
                InlineSegment(
                  text:
                      ' giúp người đọc dừng lại đủ lâu để quan sát từng chi tiết nhỏ trong phân đoạn.',
                ),
              ],
            ),
            ContentBlock(
              id: 'wb_1_3',
              type: ContentBlockType.paragraph,
              text:
                  'Trước hết, hãy hỏi: “Phân đoạn này nói gì?” Kế đến mới đặt câu hỏi: “Điều này có ý nghĩa gì với độc giả ban đầu?” Và sau cùng, hãy cầu nguyện: “Lạy Chúa, hôm nay con cần thay đổi điều gì để sống theo Lời Ngài?”',
            ),
          ],
        ),
        BookChapter(
          id: 'w_ch_2',
          title: 'Chương 2: Đọc Kinh Thánh trong nhóm nhỏ',
          blocks: [
            ContentBlock(
              id: 'wb_2_0',
              type: ContentBlockType.heading1,
              text: 'Chương 2: Đọc Kinh Thánh trong nhóm nhỏ',
              centered: true,
              indentFirstLine: false,
            ),
            ContentBlock(
              id: 'wb_2_1',
              type: ContentBlockType.paragraph,
              text:
                  'Khi nhiều anh chị em cùng đọc chung một phân đoạn, mỗi người mang theo một trải nghiệm đời sống khác nhau. Người lớn tuổi nhìn thấy sự thành tín bền lâu của Chúa; bạn trẻ lại nhận ra lời kêu gọi dấn thân mạnh mẽ. Chính sự lắng nghe lẫn nhau làm phong phú đời sống thuộc linh của cả Hội Thánh.',
            ),
          ],
        ),
      ],
    );
  }

  static Book _nhipSongHoiThanh() {
    return Book(
      id: 'sample_nhip_song_hoi_thanh',
      title: 'Nhịp Sống Cộng Đồng Yêu Thương',
      author: 'Thầy Truyền Đạo Trần Gia Bảo',
      description:
          'Cẩm nang xây dựng nhóm nhỏ ấm áp, nuôi dưỡng văn hóa cầu thay, phục vụ âm thầm và nâng đỡ thế hệ kế tiếp.',
      category: 'Hội Thánh & Nhóm nhỏ',
      coverAssetPath: 'assets/covers/cover_nhip_song_hoi_thanh.png',
      sourceFormat: 'EPUB',
      isSample: true,
      addedAtIso: '2026-01-15T08:00:00Z',
      toc: const [
        TocEntry(
          id: 'n_toc_1',
          title: 'Chương 1: Từ những buổi nhóm đầu tiên',
          chapterIndex: 0,
          level: 0,
        ),
      ],
      chapters: const [
        BookChapter(
          id: 'n_ch_1',
          title: 'Chương 1: Từ những buổi nhóm đầu tiên',
          blocks: [
            ContentBlock(
              id: 'nb_1_0',
              type: ContentBlockType.heading1,
              text: 'Chương 1: Từ những buổi nhóm đầu tiên',
              centered: true,
              indentFirstLine: false,
            ),
            ContentBlock(
              id: 'nb_1_1',
              type: ContentBlockType.scriptureBox,
              text:
                  'Vả, những người ấy bền lòng giữ lời dạy của các sứ đồ, sự thông công của anh em, lễ bẻ bánh, và sự cầu nguyện.',
              reference: 'Công-vụ 2:42',
              indentFirstLine: false,
            ),
            ContentBlock(
              id: 'nb_1_2',
              type: ContentBlockType.paragraph,
              text:
                  'Một nhóm nhỏ khỏe mạnh không nhất thiết phải có chương trình cầu kỳ. Điều khiến người mới cảm thấy được đón tiếp chính là ánh mắt chân thành, tách trà ấm và một không gian an toàn để ai cũng có thể chia sẻ gánh nặng thật của mình.',
            ),
            ContentBlock(
              id: 'nb_1_3',
              type: ContentBlockType.blockquote,
              text:
                  'Cộng đồng đức tin lớn lên bằng tốc độ của sự tin cậy và lòng kiên nhẫn yêu thương.',
              indentFirstLine: false,
            ),
          ],
        ),
      ],
    );
  }
}
