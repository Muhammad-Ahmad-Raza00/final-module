/// Firestore collection: `projects`
/// Fields: { id, courseId, title, requirementsFileUrl,
///           supportingFiles: [], deadline, createdAt }
class Project {
  final String id;
  final String courseId;
  final String title;
  final String? requirementsFileUrl;
  final List<String> supportingFiles;
  final DateTime deadline;
  final DateTime createdAt;

  const Project({
    required this.id,
    required this.courseId,
    required this.title,
    this.requirementsFileUrl,
    this.supportingFiles = const [],
    required this.deadline,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'courseId': courseId,
        'title': title,
        'requirementsFileUrl': requirementsFileUrl,
        'supportingFiles': supportingFiles,
        'deadline': deadline.toIso8601String(),
        'createdAt': createdAt.toIso8601String(),
      };

  factory Project.fromMap(Map<String, dynamic> map) => Project(
        id: map['id'] as String,
        courseId: map['courseId'] as String,
        title: map['title'] as String,
        requirementsFileUrl: map['requirementsFileUrl'] as String?,
        supportingFiles: List<String>.from(map['supportingFiles'] as List? ?? const []),
        deadline: DateTime.tryParse(map['deadline']?.toString() ?? '') ?? DateTime.now(),
        createdAt: DateTime.tryParse(map['createdAt']?.toString() ?? '') ?? DateTime.now(),
      );
}

/// Firestore collection: `projectSubmissions`
/// Fields: { id, projectId, studentId, zipFileUrl, submittedAt, grade, feedback }
class ProjectSubmission {
  final String id;
  final String projectId;
  final String studentId;
  final String zipFileUrl;
  final DateTime submittedAt;
  final num? grade;
  final String? feedback;

  const ProjectSubmission({
    required this.id,
    required this.projectId,
    required this.studentId,
    required this.zipFileUrl,
    required this.submittedAt,
    this.grade,
    this.feedback,
  });

  ProjectSubmission copyWith({
    String? zipFileUrl,
    DateTime? submittedAt,
    num? grade,
    String? feedback,
  }) =>
      ProjectSubmission(
        id: id,
        projectId: projectId,
        studentId: studentId,
        zipFileUrl: zipFileUrl ?? this.zipFileUrl,
        submittedAt: submittedAt ?? this.submittedAt,
        grade: grade ?? this.grade,
        feedback: feedback ?? this.feedback,
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'projectId': projectId,
        'studentId': studentId,
        'zipFileUrl': zipFileUrl,
        'submittedAt': submittedAt.toIso8601String(),
        'grade': grade,
        'feedback': feedback,
      };

  factory ProjectSubmission.fromMap(Map<String, dynamic> map) => ProjectSubmission(
        id: map['id'] as String,
        projectId: map['projectId'] as String,
        studentId: map['studentId'] as String,
        zipFileUrl: map['zipFileUrl'] as String,
        submittedAt: DateTime.tryParse(map['submittedAt']?.toString() ?? '') ?? DateTime.now(),
        grade: map['grade'] as num?,
        feedback: map['feedback'] as String?,
      );
}
