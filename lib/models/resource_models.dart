class VideoResource {
  const VideoResource({
    required this.id,
    required this.title,
    required this.speaker,
    required this.url,
    required this.durationLabel,
    required this.category,
    this.notes = '',
  });

  final String id;
  final String title;
  final String speaker;
  final String url;
  final String durationLabel;
  final String category;
  final String notes;

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'speaker': speaker,
        'url': url,
        'durationLabel': durationLabel,
        'category': category,
        'notes': notes,
      };

  factory VideoResource.fromJson(Map<String, dynamic> json) => VideoResource(
        id: json['id'] as String? ?? '',
        title: json['title'] as String? ?? '',
        speaker: json['speaker'] as String? ?? '',
        url: json['url'] as String? ?? '',
        durationLabel: json['durationLabel'] as String? ?? '',
        category: json['category'] as String? ?? 'Bài giảng',
        notes: json['notes'] as String? ?? '',
      );
}

class CrossReferenceItem {
  const CrossReferenceItem({
    required this.keyword,
    required this.bookId,
    required this.bookTitle,
    required this.chapterIndex,
    required this.blockIndex,
    required this.chapterTitle,
    required this.snippet,
    this.wikipediaTitle,
  });

  final String keyword;
  final String bookId;
  final String bookTitle;
  final int chapterIndex;
  final int blockIndex;
  final String chapterTitle;
  final String snippet;
  final String? wikipediaTitle;
}

class UserProfile {
  const UserProfile({
    this.displayName = 'Thành viên Hội Thánh',
    this.churchName = 'Hội Thánh Tin Lành Lời Sống',
    this.role = 'Thành viên',
    this.email = '',
  });

  final String displayName;
  final String churchName;
  final String role;
  final String email;

  UserProfile copyWith({
    String? displayName,
    String? churchName,
    String? role,
    String? email,
  }) =>
      UserProfile(
        displayName: displayName ?? this.displayName,
        churchName: churchName ?? this.churchName,
        role: role ?? this.role,
        email: email ?? this.email,
      );

  Map<String, dynamic> toJson() => {
        'displayName': displayName,
        'churchName': churchName,
        'role': role,
        'email': email,
      };

  factory UserProfile.fromJson(Map<String, dynamic> json) => UserProfile(
        displayName: json['displayName'] as String? ?? 'Thành viên Hội Thánh',
        churchName:
            json['churchName'] as String? ?? 'Hội Thánh Tin Lành Lời Sống',
        role: json['role'] as String? ?? 'Thành viên',
        email: json['email'] as String? ?? '',
      );
}

enum SyncStateStatus {
  synced,
  syncing,
  pendingOffline,
  error,
}

class SyncStatusInfo {
  const SyncStatusInfo({
    this.status = SyncStateStatus.synced,
    this.lastSyncedIso,
    this.pendingChanges = 0,
    this.message = 'Dữ liệu đã lưu an toàn trên thiết bị',
  });

  final SyncStateStatus status;
  final String? lastSyncedIso;
  final int pendingChanges;
  final String message;
}
