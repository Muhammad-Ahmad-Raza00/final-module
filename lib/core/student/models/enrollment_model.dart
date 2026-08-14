/// Firestore collection: `enrollments`
/// Fields: { id, courseId, studentId, enrolledAt, status }
class Enrollment {
  final String id;
  final String courseId;
  final String studentId;
  final DateTime enrolledAt;
  final String status; // e.g. 'active'

  const Enrollment({
    required this.id,
    required this.courseId,
    required this.studentId,
    required this.enrolledAt,
    this.status = 'active',
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'courseId': courseId,
        'studentId': studentId,
        'enrolledAt': enrolledAt.toIso8601String(),
        'status': status,
      };

  factory Enrollment.fromMap(Map<String, dynamic> map) => Enrollment(
        id: map['id'] as String,
        courseId: map['courseId'] as String,
        studentId: map['studentId'] as String,
        enrolledAt: DateTime.tryParse(map['enrolledAt']?.toString() ?? '') ?? DateTime.now(),
        status: map['status'] as String? ?? 'active',
      );
}
