/// Firestore collection: `assignments`
/// Fields: { id, courseId, title, instructions, fileUrl, deadline,
///           totalMarks, createdAt }
class Assignment {
  final String id;
  final String courseId;
  final String title;
  final String instructions;
  final String? fileUrl;
  final DateTime deadline;
  final int totalMarks;
  final DateTime createdAt;

  const Assignment({
    required this.id,
    required this.courseId,
    required this.title,
    required this.instructions,
    this.fileUrl,
    required this.deadline,
    required this.totalMarks,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'courseId': courseId,
        'title': title,
        'instructions': instructions,
        'fileUrl': fileUrl,
        'deadline': deadline.toIso8601String(),
        'totalMarks': totalMarks,
        'createdAt': createdAt.toIso8601String(),
      };

  factory Assignment.fromMap(Map<String, dynamic> map) => Assignment(
        id: map['id'] as String,
        courseId: map['courseId'] as String,
        title: map['title'] as String,
        instructions: map['instructions'] as String? ?? '',
        fileUrl: map['fileUrl'] as String?,
        deadline: DateTime.tryParse(map['deadline']?.toString() ?? '') ?? DateTime.now(),
        totalMarks: map['totalMarks'] as int? ?? 100,
        createdAt: DateTime.tryParse(map['createdAt']?.toString() ?? '') ?? DateTime.now(),
      );
}

/// Firestore collection: `assignmentSubmissions`
/// Fields: { id, assignmentId, studentId, fileUrl, submittedAt,
///           status, grade, feedback }
class AssignmentSubmission {
  final String id;
  final String assignmentId;
  final String studentId;
  final String fileUrl;
  final DateTime submittedAt;
  final String status; // 'submitted' | 'graded'
  final num? grade;
  final String? feedback;

  const AssignmentSubmission({
    required this.id,
    required this.assignmentId,
    required this.studentId,
    required this.fileUrl,
    required this.submittedAt,
    this.status = 'submitted',
    this.grade,
    this.feedback,
  });

  AssignmentSubmission copyWith({
    String? fileUrl,
    DateTime? submittedAt,
    String? status,
    num? grade,
    String? feedback,
  }) =>
      AssignmentSubmission(
        id: id,
        assignmentId: assignmentId,
        studentId: studentId,
        fileUrl: fileUrl ?? this.fileUrl,
        submittedAt: submittedAt ?? this.submittedAt,
        status: status ?? this.status,
        grade: grade ?? this.grade,
        feedback: feedback ?? this.feedback,
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'assignmentId': assignmentId,
        'studentId': studentId,
        'fileUrl': fileUrl,
        'submittedAt': submittedAt.toIso8601String(),
        'status': status,
        'grade': grade,
        'feedback': feedback,
      };

  factory AssignmentSubmission.fromMap(Map<String, dynamic> map) => AssignmentSubmission(
        id: map['id'] as String,
        assignmentId: map['assignmentId'] as String,
        studentId: map['studentId'] as String,
        fileUrl: map['fileUrl'] as String,
        submittedAt: DateTime.tryParse(map['submittedAt']?.toString() ?? '') ?? DateTime.now(),
        status: map['status'] as String? ?? 'submitted',
        grade: map['grade'] as num?,
        feedback: map['feedback'] as String?,
      );
}
