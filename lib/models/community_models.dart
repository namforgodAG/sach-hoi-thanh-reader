class GroupMemberRole {
  const GroupMemberRole({
    required this.memberName,
    required this.roleName,
  });

  final String memberName;
  final String roleName;

  Map<String, dynamic> toJson() => {
        'memberName': memberName,
        'roleName': roleName,
      };

  factory GroupMemberRole.fromJson(Map<String, dynamic> json) =>
      GroupMemberRole(
        memberName: json['memberName'] as String? ?? '',
        roleName: json['roleName'] as String? ?? 'Thành viên',
      );
}

class SmallGroup {
  const SmallGroup({
    required this.id,
    required this.name,
    required this.description,
    required this.meetingSchedule,
    required this.currentBookTitle,
    required this.customRoles,
    required this.members,
  });

  final String id;
  final String name;
  final String description;
  final String meetingSchedule;
  final String currentBookTitle;
  final List<String> customRoles;
  final List<GroupMemberRole> members;

  SmallGroup copyWith({
    String? name,
    String? description,
    String? meetingSchedule,
    String? currentBookTitle,
    List<String>? customRoles,
    List<GroupMemberRole>? members,
  }) =>
      SmallGroup(
        id: id,
        name: name ?? this.name,
        description: description ?? this.description,
        meetingSchedule: meetingSchedule ?? this.meetingSchedule,
        currentBookTitle: currentBookTitle ?? this.currentBookTitle,
        customRoles: customRoles ?? this.customRoles,
        members: members ?? this.members,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'description': description,
        'meetingSchedule': meetingSchedule,
        'currentBookTitle': currentBookTitle,
        'customRoles': customRoles,
        'members': members.map((e) => e.toJson()).toList(),
      };

  factory SmallGroup.fromJson(Map<String, dynamic> json) => SmallGroup(
        id: json['id'] as String? ?? '',
        name: json['name'] as String? ?? '',
        description: json['description'] as String? ?? '',
        meetingSchedule: json['meetingSchedule'] as String? ?? '',
        currentBookTitle: json['currentBookTitle'] as String? ?? '',
        customRoles: (json['customRoles'] as List<dynamic>?)
                ?.map((e) => e.toString())
                .toList() ??
            const [],
        members: (json['members'] as List<dynamic>?)
                ?.map(
                  (e) => GroupMemberRole.fromJson(e as Map<String, dynamic>),
                )
                .toList() ??
            const [],
      );
}

class PrayerRequest {
  const PrayerRequest({
    required this.id,
    required this.authorName,
    required this.content,
    required this.createdAtIso,
    this.prayedCount = 0,
    this.isAnswered = false,
  });

  final String id;
  final String authorName;
  final String content;
  final String createdAtIso;
  final int prayedCount;
  final bool isAnswered;

  PrayerRequest copyWith({
    int? prayedCount,
    bool? isAnswered,
  }) =>
      PrayerRequest(
        id: id,
        authorName: authorName,
        content: content,
        createdAtIso: createdAtIso,
        prayedCount: prayedCount ?? this.prayedCount,
        isAnswered: isAnswered ?? this.isAnswered,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'authorName': authorName,
        'content': content,
        'createdAtIso': createdAtIso,
        'prayedCount': prayedCount,
        'isAnswered': isAnswered,
      };

  factory PrayerRequest.fromJson(Map<String, dynamic> json) => PrayerRequest(
        id: json['id'] as String? ?? '',
        authorName: json['authorName'] as String? ?? '',
        content: json['content'] as String? ?? '',
        createdAtIso: json['createdAtIso'] as String? ?? '',
        prayedCount: json['prayedCount'] as int? ?? 0,
        isAnswered: json['isAnswered'] as bool? ?? false,
      );
}

class DiscussionPost {
  const DiscussionPost({
    required this.id,
    required this.authorName,
    required this.bookReference,
    required this.title,
    required this.content,
    required this.createdAtIso,
    this.replies = const [],
  });

  final String id;
  final String authorName;
  final String bookReference;
  final String title;
  final String content;
  final String createdAtIso;
  final List<String> replies;

  DiscussionPost copyWith({List<String>? replies}) => DiscussionPost(
        id: id,
        authorName: authorName,
        bookReference: bookReference,
        title: title,
        content: content,
        createdAtIso: createdAtIso,
        replies: replies ?? this.replies,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'authorName': authorName,
        'bookReference': bookReference,
        'title': title,
        'content': content,
        'createdAtIso': createdAtIso,
        'replies': replies,
      };

  factory DiscussionPost.fromJson(Map<String, dynamic> json) => DiscussionPost(
        id: json['id'] as String? ?? '',
        authorName: json['authorName'] as String? ?? '',
        bookReference: json['bookReference'] as String? ?? '',
        title: json['title'] as String? ?? '',
        content: json['content'] as String? ?? '',
        createdAtIso: json['createdAtIso'] as String? ?? '',
        replies: (json['replies'] as List<dynamic>?)
                ?.map((e) => e.toString())
                .toList() ??
            const [],
      );
}

class BibleQuizQuestion {
  const BibleQuizQuestion({
    required this.id,
    required this.question,
    required this.options,
    required this.correctIndex,
    required this.reference,
    required this.explanation,
  });

  final String id;
  final String question;
  final List<String> options;
  final int correctIndex;
  final String reference;
  final String explanation;
}
