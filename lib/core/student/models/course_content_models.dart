/// Firestore collection: `lectureVideos`
/// Fields: { id, courseId, title, url, addedAt }
class LectureVideo {
  final String id;
  final String courseId;
  final String title;
  final String url;
  final DateTime addedAt;

  const LectureVideo({
    required this.id,
    required this.courseId,
    required this.title,
    required this.url,
    required this.addedAt,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'courseId': courseId,
        'title': title,
        'url': url,
        'addedAt': addedAt.toIso8601String(),
      };

  factory LectureVideo.fromMap(Map<String, dynamic> map) => LectureVideo(
        id: map['id'] as String,
        courseId: map['courseId'] as String,
        title: map['title'] as String,
        url: map['url'] as String,
        addedAt: DateTime.tryParse(map['addedAt']?.toString() ?? '') ?? DateTime.now(),
      );
}

/// Firestore collection: `learningResources`
/// Fields: { id, courseId, title, type: 'pdf'|'ppt'|'docx'|'notes',
///           fileUrl, uploadedAt }
class LearningResource {
  final String id;
  final String courseId;
  final String title;
  final String type; // 'pdf' | 'ppt' | 'docx' | 'notes'
  final String fileUrl;
  final DateTime uploadedAt;

  const LearningResource({
    required this.id,
    required this.courseId,
    required this.title,
    required this.type,
    required this.fileUrl,
    required this.uploadedAt,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'courseId': courseId,
        'title': title,
        'type': type,
        'fileUrl': fileUrl,
        'uploadedAt': uploadedAt.toIso8601String(),
      };

  factory LearningResource.fromMap(Map<String, dynamic> map) => LearningResource(
        id: map['id'] as String,
        courseId: map['courseId'] as String,
        title: map['title'] as String,
        type: map['type'] as String,
        fileUrl: map['fileUrl'] as String,
        uploadedAt: DateTime.tryParse(map['uploadedAt']?.toString() ?? '') ?? DateTime.now(),
      );
}

/// Firestore collection: `notifications`
/// Fields: { id, userId, courseId, type, message, isRead, createdAt }
class AppNotification {
  final String id;
  final String userId;
  final String? courseId;
  final String type; // e.g. 'grade' | 'announcement' | 'assignment'
  final String message;
  final bool isRead;
  final DateTime createdAt;

  const AppNotification({
    required this.id,
    required this.userId,
    this.courseId,
    required this.type,
    required this.message,
    this.isRead = false,
    required this.createdAt,
  });

  AppNotification copyWith({bool? isRead}) => AppNotification(
        id: id,
        userId: userId,
        courseId: courseId,
        type: type,
        message: message,
        isRead: isRead ?? this.isRead,
        createdAt: createdAt,
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'userId': userId,
        'courseId': courseId,
        'type': type,
        'message': message,
        'isRead': isRead,
        'createdAt': createdAt.toIso8601String(),
      };

  factory AppNotification.fromMap(Map<String, dynamic> map) => AppNotification(
        id: map['id'] as String,
        userId: map['userId'] as String,
        courseId: map['courseId'] as String?,
        type: map['type'] as String,
        message: map['message'] as String,
        isRead: map['isRead'] as bool? ?? false,
        createdAt: DateTime.tryParse(map['createdAt']?.toString() ?? '') ?? DateTime.now(),
      );
}

/// Firestore collection: `announcements`
/// Fields: { id, courseId, message, createdAt }
class Announcement {
  final String id;
  final String courseId;
  final String message;
  final DateTime createdAt;

  const Announcement({
    required this.id,
    required this.courseId,
    required this.message,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'courseId': courseId,
        'message': message,
        'createdAt': createdAt.toIso8601String(),
      };

  factory Announcement.fromMap(Map<String, dynamic> map) => Announcement(
        id: map['id'] as String,
        courseId: map['courseId'] as String,
        message: map['message'] as String,
        createdAt: DateTime.tryParse(map['createdAt']?.toString() ?? '') ?? DateTime.now(),
      );
}
