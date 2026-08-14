class AssignmentModel {
  final String id;
  final String courseId;
  final String title;
  final String instructions;
  final String? fileUrl;
  final DateTime deadline;
  final double totalMarks;
  final DateTime createdAt;

  AssignmentModel({
    required this.id,
    required this.courseId,
    required this.title,
    required this.instructions,
    this.fileUrl,
    required this.deadline,
    required this.totalMarks,
    required this.createdAt,
  });

  AssignmentModel copyWith({
    String? title,
    String? instructions,
    String? fileUrl,
    DateTime? deadline,
    double? totalMarks,
  }) {
    return AssignmentModel(
      id: id,
      courseId: courseId,
      title: title ?? this.title,
      instructions: instructions ?? this.instructions,
      fileUrl: fileUrl ?? this.fileUrl,
      deadline: deadline ?? this.deadline,
      totalMarks: totalMarks ?? this.totalMarks,
      createdAt: createdAt,
    );
  }
}
