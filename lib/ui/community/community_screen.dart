import 'package:church_reading_app/core/constants/app_constants.dart';
import 'package:church_reading_app/core/theme/app_theme.dart';
import 'package:church_reading_app/models/community_models.dart';
import 'package:church_reading_app/services/community_repository.dart';
import 'package:material_ui/material_ui.dart';

/// Cộng đồng Hội Thánh gồm 4 mục theo MVP_SPEC.md:
/// 1. Nhóm nhỏ (tạo, sửa, xóa có xác nhận + tùy biến/chỉ định vai trò theo từng Hội Thánh)
/// 2. Cầu thay
/// 3. Thảo luận
/// 4. Đố Kinh Thánh
class CommunityScreen extends StatefulWidget {
  const CommunityScreen({
    super.key,
    required this.community,
    required this.palette,
  });

  final CommunityRepository community;
  final ReadingPalette palette;

  @override
  State<CommunityScreen> createState() => _CommunityScreenState();
}

class _CommunityScreenState extends State<CommunityScreen> {
  final Map<String, int> _selectedQuizAnswers = {};

  @override
  Widget build(BuildContext context) {
    final palette = widget.palette;
    return DefaultTabController(
      length: 4,
      child: Scaffold(
        backgroundColor: palette.background,
        appBar: AppBar(
          title: const Text('Cộng đồng'),
          bottom: TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            labelColor: palette.accent,
            unselectedLabelColor: palette.textSecondary,
            indicatorColor: palette.accent,
            tabs: const [
              Tab(text: 'Nhóm nhỏ'),
              Tab(text: 'Cầu thay'),
              Tab(text: 'Thảo luận'),
              Tab(text: 'Đố Kinh Thánh'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _buildGroupsTab(),
            _buildPrayersTab(),
            _buildDiscussionsTab(),
            _buildBibleQuizTab(),
          ],
        ),
      ),
    );
  }

  // --- 1. NHÓM NHỎ ---
  Widget _buildGroupsTab() {
    final palette = widget.palette;
    final groups = widget.community.groups;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 110),
      children: [
        Align(
          alignment: Alignment.centerRight,
          child: FilledButton.icon(
            onPressed: () => _openGroupEditorDialog(),
            icon: const Icon(Icons.group_add_rounded),
            label: const Text('Tạo nhóm nhỏ'),
          ),
        ),
        const SizedBox(height: 12),
        ...groups.map((group) {
          return Card(
            margin: const EdgeInsets.only(bottom: 14),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          group.name,
                          style: TextStyle(
                            fontSize: 18.5,
                            fontWeight: FontWeight.w700,
                            color: palette.textPrimary,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Sửa nhóm',
                        onPressed: () => _openGroupEditorDialog(existing: group),
                        icon: Icon(Icons.edit_outlined,
                            color: palette.textSecondary),
                      ),
                      IconButton(
                        tooltip: 'Xóa nhóm',
                        onPressed: () => _confirmDeleteGroup(group),
                        icon: Icon(Icons.delete_outline_rounded,
                            color: Colors.red.shade400),
                      ),
                    ],
                  ),
                  Text(
                    group.description,
                    style: TextStyle(
                      fontSize: 15.5,
                      color: palette.textSecondary,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      Chip(
                        avatar: const Icon(Icons.schedule_rounded, size: 18),
                        label: Text(group.meetingSchedule),
                      ),
                      Chip(
                        avatar: const Icon(Icons.menu_book_rounded, size: 18),
                        label: Text(group.currentBookTitle),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Vai trò & Thành viên (${group.members.length})',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                      color: palette.accent,
                    ),
                  ),
                  const SizedBox(height: 6),
                  ...group.members.map(
                    (m) => Padding(
                      padding: const EdgeInsets.only(bottom: 5),
                      child: Row(
                        children: [
                          Icon(Icons.person_outline_rounded,
                              size: 18, color: palette.textSecondary),
                          const SizedBox(width: 6),
                          Text(
                            m.memberName,
                            style: TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w600,
                              color: palette.textPrimary,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: palette.accentSoft,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              m.roleName,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: palette.accent,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: () => _openAssignRoleDialog(group),
                      icon: const Icon(Icons.badge_outlined, size: 18),
                      label: const Text('Thêm / Chỉ định vai trò'),
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }

  Future<void> _openGroupEditorDialog({SmallGroup? existing}) async {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final descCtrl = TextEditingController(text: existing?.description ?? '');
    final scheduleCtrl = TextEditingController(
      text: existing?.meetingSchedule ?? 'Thứ Năm • 19:30',
    );
    final bookCtrl = TextEditingController(
      text: existing?.currentBookTitle ?? 'Ân Điển Trong Tĩnh Lặng',
    );
    final rolesCtrl = TextEditingController(
      text: (existing?.customRoles ?? AppConstants.defaultChurchRoles)
          .join(', '),
    );

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: widget.palette.elevatedSurface,
        title: Text(existing == null ? 'Tạo nhóm nhỏ mới' : 'Chỉnh sửa nhóm nhỏ'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Tên nhóm nhỏ'),
              ),
              TextField(
                controller: descCtrl,
                decoration: const InputDecoration(labelText: 'Mô tả ngắn'),
                maxLines: 2,
              ),
              TextField(
                controller: scheduleCtrl,
                decoration: const InputDecoration(labelText: 'Lịch sinh hoạt'),
              ),
              TextField(
                controller: bookCtrl,
                decoration: const InputDecoration(labelText: 'Sách đang cùng đọc'),
              ),
              TextField(
                controller: rolesCtrl,
                decoration: const InputDecoration(
                  labelText: 'Danh sách vai trò của Hội Thánh (cách nhau dấu phẩy)',
                ),
                maxLines: 2,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Lưu'),
          ),
        ],
      ),
    );

    if (saved == true && nameCtrl.text.trim().isNotEmpty) {
      final roles = rolesCtrl.text
          .split(',')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();
      final group = SmallGroup(
        id: existing?.id ?? 'grp_${DateTime.now().millisecondsSinceEpoch}',
        name: nameCtrl.text.trim(),
        description: descCtrl.text.trim(),
        meetingSchedule: scheduleCtrl.text.trim(),
        currentBookTitle: bookCtrl.text.trim(),
        customRoles: roles.isEmpty ? AppConstants.defaultChurchRoles : roles,
        members: existing?.members ?? const [],
      );
      if (existing == null) {
        await widget.community.createGroup(group);
      } else {
        await widget.community.updateGroup(group);
      }
    }

    nameCtrl.dispose();
    descCtrl.dispose();
    scheduleCtrl.dispose();
    bookCtrl.dispose();
    rolesCtrl.dispose();
  }

  Future<void> _openAssignRoleDialog(SmallGroup group) async {
    final memberCtrl = TextEditingController();
    var selectedRole = group.customRoles.isNotEmpty
        ? group.customRoles.first
        : 'Thành viên';

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: widget.palette.elevatedSurface,
          title: const Text('Chỉ định vai trò trong nhóm'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: memberCtrl,
                decoration: const InputDecoration(labelText: 'Tên thành viên'),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: selectedRole,
                items: group.customRoles
                    .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setDialogState(() => selectedRole = v);
                },
                decoration: const InputDecoration(labelText: 'Vai trò'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Hủy'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Thêm'),
            ),
          ],
        ),
      ),
    );

    if (ok == true && memberCtrl.text.trim().isNotEmpty) {
      final updated = group.copyWith(
        members: [
          ...group.members,
          GroupMemberRole(
            memberName: memberCtrl.text.trim(),
            roleName: selectedRole,
          ),
        ],
      );
      await widget.community.updateGroup(updated);
    }
    memberCtrl.dispose();
  }

  Future<void> _confirmDeleteGroup(SmallGroup group) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: widget.palette.elevatedSurface,
        title: const Text('Xác nhận xóa nhóm nhỏ?'),
        content: Text('Bạn có chắc muốn xóa "${group.name}" khỏi danh sách?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red.shade700),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Xóa nhóm'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await widget.community.deleteGroup(group.id);
    }
  }

  // --- 2. CẦU THAY ---
  Widget _buildPrayersTab() {
    final palette = widget.palette;
    final prayers = widget.community.prayers;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 110),
      children: [
        Align(
          alignment: Alignment.centerRight,
          child: FilledButton.icon(
            onPressed: _openAddPrayerDialog,
            icon: const Icon(Icons.favorite_border_rounded),
            label: const Text('Gửi lời cầu thay'),
          ),
        ),
        const SizedBox(height: 12),
        ...prayers.map((p) => Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          p.authorName,
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: palette.textPrimary,
                          ),
                        ),
                        const Spacer(),
                        if (p.isAnswered)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.green.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Text(
                              'Chúa đã nhậm lời',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: Colors.green,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      p.content,
                      style: TextStyle(
                        color: palette.textPrimary,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        OutlinedButton.icon(
                          onPressed: () => widget.community.incrementPrayed(p.id),
                          icon: const Icon(Icons.volunteer_activism_outlined,
                              size: 18),
                          label: Text('Đã cầu thay (${p.prayedCount})'),
                        ),
                        const Spacer(),
                        TextButton(
                          onPressed: () =>
                              widget.community.togglePrayerAnswered(p.id),
                          child: Text(
                            p.isAnswered ? 'Mở lại' : 'Đánh dấu tạ ơn',
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            )),
      ],
    );
  }

  Future<void> _openAddPrayerDialog() async {
    final authorCtrl = TextEditingController(text: 'Thành viên Hội Thánh');
    final contentCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: widget.palette.elevatedSurface,
        title: const Text('Chia sẻ nan đề cầu thay'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: authorCtrl,
              decoration: const InputDecoration(labelText: 'Tên của bạn'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: contentCtrl,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: 'Nội dung xin cầu thay',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Đăng'),
          ),
        ],
      ),
    );
    if (ok == true && contentCtrl.text.trim().isNotEmpty) {
      await widget.community.addPrayer(
        PrayerRequest(
          id: 'pr_${DateTime.now().millisecondsSinceEpoch}',
          authorName: authorCtrl.text.trim().isEmpty
              ? 'Thành viên'
              : authorCtrl.text.trim(),
          content: contentCtrl.text.trim(),
          createdAtIso: DateTime.now().toIso8601String(),
        ),
      );
    }
    authorCtrl.dispose();
    contentCtrl.dispose();
  }

  // --- 3. THẢO LUẬN ---
  Widget _buildDiscussionsTab() {
    final palette = widget.palette;
    final posts = widget.community.discussions;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 110),
      children: [
        Align(
          alignment: Alignment.centerRight,
          child: FilledButton.icon(
            onPressed: _openNewDiscussionDialog,
            icon: const Icon(Icons.add_comment_outlined),
            label: const Text('Mở chủ đề mới'),
          ),
        ),
        const SizedBox(height: 12),
        ...posts.map((post) => Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      post.bookReference,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: palette.accent,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      post.title,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: palette.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      post.content,
                      style: TextStyle(color: palette.textPrimary, height: 1.48),
                    ),
                    if (post.replies.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Divider(color: palette.divider),
                      ...post.replies.map(
                        (r) => Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            '• $r',
                            style: TextStyle(
                              fontSize: 13,
                              color: palette.textSecondary,
                            ),
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 8),
                    TextButton.icon(
                      onPressed: () => _openReplyDialog(post.id),
                      icon: const Icon(Icons.reply_rounded, size: 18),
                      label: const Text('Phản hồi'),
                    ),
                  ],
                ),
              ),
            )),
      ],
    );
  }

  Future<void> _openNewDiscussionDialog() async {
    final titleCtrl = TextEditingController();
    final contentCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: widget.palette.elevatedSurface,
        title: const Text('Tạo chủ đề thảo luận'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: titleCtrl,
              decoration: const InputDecoration(labelText: 'Tiêu đề'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: contentCtrl,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: 'Nội dung chia sẻ',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Đăng'),
          ),
        ],
      ),
    );
    if (ok == true && titleCtrl.text.trim().isNotEmpty) {
      await widget.community.addDiscussion(
        DiscussionPost(
          id: 'disc_${DateTime.now().millisecondsSinceEpoch}',
          authorName: 'Thành viên Hội Thánh',
          bookReference: 'Chia sẻ đọc sách',
          title: titleCtrl.text.trim(),
          content: contentCtrl.text.trim(),
          createdAtIso: DateTime.now().toIso8601String(),
        ),
      );
    }
    titleCtrl.dispose();
    contentCtrl.dispose();
  }

  Future<void> _openReplyDialog(String postId) async {
    final ctrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: widget.palette.elevatedSurface,
        title: const Text('Viết phản hồi'),
        content: TextField(
          controller: ctrl,
          maxLines: 3,
          decoration: const InputDecoration(hintText: 'Nhập lời chia sẻ...'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Gửi'),
          ),
        ],
      ),
    );
    if (ok == true && ctrl.text.trim().isNotEmpty) {
      await widget.community.addDiscussionReply(postId, 'Bạn: ${ctrl.text.trim()}');
    }
    ctrl.dispose();
  }

  // --- 4. ĐỐ KINH THÁNH ---
  Widget _buildBibleQuizTab() {
    final palette = widget.palette;
    final questions = widget.community.quizQuestions;
    var score = 0;
    for (final q in questions) {
      if (_selectedQuizAnswers[q.id] == q.correctIndex) score++;
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 110),
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          margin: const EdgeInsets.only(bottom: 14),
          decoration: BoxDecoration(
            color: palette.accentSoft,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              Icon(Icons.emoji_events_outlined, color: palette.accent),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Điểm hiện tại: $score / ${questions.length} câu đúng',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: palette.accent,
                  ),
                ),
              ),
              if (_selectedQuizAnswers.isNotEmpty)
                TextButton(
                  onPressed: () => setState(() => _selectedQuizAnswers.clear()),
                  child: const Text('Làm lại'),
                ),
            ],
          ),
        ),
        ...questions.asMap().entries.map((entry) {
          final idx = entry.key;
          final q = entry.value;
          final chosen = _selectedQuizAnswers[q.id];
          return Card(
            margin: const EdgeInsets.only(bottom: 14),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Câu ${idx + 1}: ${q.question}',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                      color: palette.textPrimary,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ...q.options.asMap().entries.map((opt) {
                    final oIdx = opt.key;
                    final isSelected = chosen == oIdx;
                    final isCorrect = oIdx == q.correctIndex;
                    Color? borderColor;
                    if (chosen != null) {
                      if (isCorrect) {
                        borderColor = Colors.green;
                      } else if (isSelected) {
                        borderColor = Colors.red;
                      }
                    }
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: InkWell(
                        onTap: () =>
                            setState(() => _selectedQuizAnswers[q.id] = oIdx),
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? palette.accentSoft
                                : palette.surface,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: borderColor ?? palette.divider,
                              width: borderColor != null ? 1.8 : 1,
                            ),
                          ),
                          child: Text(
                            opt.value,
                            style: TextStyle(color: palette.textPrimary),
                          ),
                        ),
                      ),
                    );
                  }),
                  if (chosen != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      '${chosen == q.correctIndex ? 'Chính xác!' : 'Đáp án đúng: ${q.options[q.correctIndex]}'} (${q.reference}) — ${q.explanation}',
                      style: TextStyle(
                        fontSize: 13,
                        color: chosen == q.correctIndex
                            ? Colors.green.shade700
                            : palette.accent,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          );
        }),
      ],
    );
  }
}
