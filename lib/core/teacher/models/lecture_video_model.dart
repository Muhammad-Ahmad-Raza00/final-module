class LectureVideoModel {
  final String id;
  final String courseId;
  final String title;
  final String url;
  final DateTime addedAt;

  LectureVideoModel({
    required this.id,
    required this.courseId,
    required this.title,
    required this.url,
    required this.addedAt,
  });
}
