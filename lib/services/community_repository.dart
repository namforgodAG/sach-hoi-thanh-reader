import 'package:church_reading_app/core/constants/app_constants.dart';
import 'package:church_reading_app/models/community_models.dart';
import 'package:church_reading_app/services/local_storage_service.dart';
import 'package:flutter/foundation.dart';

abstract class CommunityRepository extends ChangeNotifier {
  List<SmallGroup> get groups;
  List<PrayerRequest> get prayers;
  List<DiscussionPost> get discussions;
  List<BibleQuizQuestion> get quizQuestions;

  Future<void> init();
  Future<void> createGroup(SmallGroup group);
  Future<void> updateGroup(SmallGroup group);
  Future<void> deleteGroup(String groupId);
  Future<void> addPrayer(PrayerRequest prayer);
  Future<void> incrementPrayed(String prayerId);
  Future<void> togglePrayerAnswered(String prayerId);
  Future<void> addDiscussion(DiscussionPost post);
  Future<void> addDiscussionReply(String postId, String reply);
}

class OfflineCommunityRepository extends CommunityRepository {
  OfflineCommunityRepository({
    required LocalStorageService storage,
    this.onDataChanged,
  }) : _storage = storage;

  final LocalStorageService _storage;
  final VoidCallback? onDataChanged;

  List<SmallGroup> _groups = [];
  List<PrayerRequest> _prayers = [];
  List<DiscussionPost> _discussions = [];

  @override
  List<SmallGroup> get groups => List.unmodifiable(_groups);

  @override
  List<PrayerRequest> get prayers => List.unmodifiable(_prayers);

  @override
  List<DiscussionPost> get discussions => List.unmodifiable(_discussions);

  @override
  List<BibleQuizQuestion> get quizQuestions => const [
        BibleQuizQuestion(
          id: 'q1',
          question: 'Câu Kinh Thánh “Hãy yên lặng và biết rằng Ta là Đức Chúa Trời” nằm ở sách nào?',
          options: ['Thi-thiên 46:10', 'Châm-ngôn 3:5', 'Ê-sai 40:31', 'Giăng 14:27'],
          correctIndex: 0,
          reference: 'Thi-thiên 46:10',
          explanation: 'Thi-thiên 46 nhắc nhớ Đức Chúa Trời là nơi nương náu và sức lực giữa hoạn nạn.',
        ),
        BibleQuizQuestion(
          id: 'q2',
          question: '“Lời Chúa là ngọn đèn cho chơn tôi, ánh sáng cho đường lối tôi” được chép ở đâu?',
          options: ['Thi-thiên 23:1', 'Thi-thiên 119:105', 'Rô-ma 8:28', 'Ma-thi-ơ 5:14'],
          correctIndex: 1,
          reference: 'Thi-thiên 119:105',
          explanation: 'Thi-thiên 119 là bài thơ dài nhất trong Kinh Thánh ca ngợi Lời Đức Chúa Trời.',
        ),
        BibleQuizQuestion(
          id: 'q3',
          question: 'Theo Công-vụ 2:42, Hội Thánh đầu tiên bền lòng giữ bốn điều nào?',
          options: [
            'Lời dạy các sứ đồ, thông công, lễ bẻ bánh và cầu nguyện',
            'Kiêng ăn, hành hương, xây đền thờ và dâng hiến',
            'Tranh luận, đọc luật pháp, ca hát và giữ lễ',
            'Truyền giáo, lập trường học, viết sách và nghỉ ngơi',
          ],
          correctIndex: 0,
          reference: 'Công-vụ 2:42',
          explanation: 'Bốn trụ cột thuộc linh tạo nên sức sống của cộng đồng Hội Thánh đầu tiên.',
        ),
        BibleQuizQuestion(
          id: 'q4',
          question: 'Chúa Giê-xu phán: “Ta để sự bình an lại cho các ngươi...” trong sách Phúc Âm nào?',
          options: ['Ma-thi-ơ', 'Mác', 'Lu-ca', 'Giăng'],
          correctIndex: 3,
          reference: 'Giăng 14:27',
          explanation: 'Lời hứa bình an của Chúa Giê-xu trong phòng cao trước khi Ngài chịu thương khó.',
        ),
      ];

  @override
  Future<void> init() async {
    _groups = await _storage.loadGroups() ??
        [
          SmallGroup(
            id: 'grp_1',
            name: 'Nhóm Nhỏ Bình An (Khu vực Quận 3)',
            description:
                'Cùng đọc sách bồi linh và cầu thay mỗi tối thứ Năm lúc 19:30.',
            meetingSchedule: 'Thứ Năm • 19:30 – 21:00',
            currentBookTitle: 'Ân Điển Trong Tĩnh Lặng',
            customRoles: AppConstants.defaultChurchRoles,
            members: const [
              GroupMemberRole(memberName: 'Nguyễn Minh Quân', roleName: 'Trưởng nhóm nhỏ'),
              GroupMemberRole(memberName: 'Lê Thảo Nguyên', roleName: 'Thư ký nhóm'),
              GroupMemberRole(memberName: 'Trần Hữu Phước', roleName: 'Hướng dẫn thờ phượng'),
              GroupMemberRole(memberName: 'Phạm Hồng Ngọc', roleName: 'Thành viên'),
            ],
          ),
          SmallGroup(
            id: 'grp_2',
            name: 'Nhóm Gia Đình Trẻ & Suy Ngẫm Lời Chúa',
            description:
                'Học Kinh Thánh quy nạp và chia sẻ nuôi dạy con cái theo Lời Chúa.',
            meetingSchedule: 'Chủ Nhật • 15:00 – 16:30',
            currentBookTitle: 'Bước Đi Trong Lời Hằng Sống',
            customRoles: const [
              'Mục sư cố vấn',
              'Nhóm trưởng',
              'Phụ trách cầu thay',
              'Thành viên',
            ],
            members: const [
              GroupMemberRole(memberName: 'Võ Thành Tâm', roleName: 'Nhóm trưởng'),
              GroupMemberRole(memberName: 'Đặng Mỹ Linh', roleName: 'Phụ trách cầu thay'),
            ],
          ),
        ];

    _prayers = await _storage.loadPrayers() ??
        [
          PrayerRequest(
            id: 'pr_1',
            authorName: 'Chị Ngọc Hân',
            content:
                'Xin Hội Thánh cầu thay cho ba tôi chuẩn bị phẫu thuật tim vào sáng thứ Sáu được bình an và hồi phục sớm.',
            createdAtIso: DateTime.now().subtract(const Duration(hours: 3)).toIso8601String(),
            prayedCount: 14,
          ),
          PrayerRequest(
            id: 'pr_2',
            authorName: 'Anh Quốc Huy',
            content:
                'Tạ ơn Chúa cho buổi truyền giảng thanh niên tối qua có 8 bạn mới lần đầu đến dự. Xin cầu nguyện cho sự chăm sóc tiếp theo.',
            createdAtIso: DateTime.now().subtract(const Duration(days: 1)).toIso8601String(),
            prayedCount: 22,
            isAnswered: true,
          ),
        ];

    _discussions = await _storage.loadDiscussions() ??
        [
          DiscussionPost(
            id: 'disc_1',
            authorName: 'Minh Quân',
            bookReference: 'Ân Điển Trong Tĩnh Lặng • Chương 1',
            title: 'Cách anh chị em giữ 15 phút tĩnh lặng mỗi sáng?',
            content:
                'Mình thử để điện thoại ở chế độ máy bay và nghe 10 phút sách nói kèm tiếng mưa nhẹ trước khi đi làm, thấy tâm trí bình an hơn hẳn.',
            createdAtIso: DateTime.now().subtract(const Duration(hours: 5)).toIso8601String(),
            replies: const [
              'Thảo Nguyên: Mình cũng thích đặt hẹn giờ ngủ 15 phút tối trước khi ngủ để nghe lại chương vừa đọc!',
            ],
          ),
        ];
    notifyListeners();
  }

  @override
  Future<void> createGroup(SmallGroup group) async {
    _groups.insert(0, group);
    await _storage.saveGroups(_groups);
    onDataChanged?.call();
    notifyListeners();
  }

  @override
  Future<void> updateGroup(SmallGroup group) async {
    final idx = _groups.indexWhere((g) => g.id == group.id);
    if (idx >= 0) {
      _groups[idx] = group;
      await _storage.saveGroups(_groups);
      onDataChanged?.call();
      notifyListeners();
    }
  }

  @override
  Future<void> deleteGroup(String groupId) async {
    _groups.removeWhere((g) => g.id == groupId);
    await _storage.saveGroups(_groups);
    onDataChanged?.call();
    notifyListeners();
  }

  @override
  Future<void> addPrayer(PrayerRequest prayer) async {
    _prayers.insert(0, prayer);
    await _storage.savePrayers(_prayers);
    onDataChanged?.call();
    notifyListeners();
  }

  @override
  Future<void> incrementPrayed(String prayerId) async {
    final idx = _prayers.indexWhere((p) => p.id == prayerId);
    if (idx < 0) return;
    _prayers[idx] = _prayers[idx].copyWith(prayedCount: _prayers[idx].prayedCount + 1);
    await _storage.savePrayers(_prayers);
    onDataChanged?.call();
    notifyListeners();
  }

  @override
  Future<void> togglePrayerAnswered(String prayerId) async {
    final idx = _prayers.indexWhere((p) => p.id == prayerId);
    if (idx < 0) return;
    _prayers[idx] = _prayers[idx].copyWith(isAnswered: !_prayers[idx].isAnswered);
    await _storage.savePrayers(_prayers);
    onDataChanged?.call();
    notifyListeners();
  }

  @override
  Future<void> addDiscussion(DiscussionPost post) async {
    _discussions.insert(0, post);
    await _storage.saveDiscussions(_discussions);
    onDataChanged?.call();
    notifyListeners();
  }

  @override
  Future<void> addDiscussionReply(String postId, String reply) async {
    final idx = _discussions.indexWhere((d) => d.id == postId);
    if (idx < 0) return;
    _discussions[idx] = _discussions[idx].copyWith(
      replies: [..._discussions[idx].replies, reply],
    );
    await _storage.saveDiscussions(_discussions);
    onDataChanged?.call();
    notifyListeners();
  }
}
