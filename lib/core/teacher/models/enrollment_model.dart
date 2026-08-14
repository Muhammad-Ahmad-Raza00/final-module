enum EnrollmentStatus { pending, approved, rejected }

class EnrollmentModel {
  final String id;
  final String courseId;
  final String studentId;
  final DateTime enrolledAt;
  final EnrollmentStatus status;

  EnrollmentModel({
    required this.id,
    required this.courseId,
    required this.studentId,
    required this.enrolledAt,
    this.status = EnrollmentStatus.approved,
  });

  EnrollmentModel copyWith({EnrollmentStatus? status}) {
    return EnrollmentModel(
      id: id,
      courseId: courseId,
      studentId: studentId,
      enrolledAt: enrolledAt,
      status: status ?? this.status,
    );
  }
}

/// Result of joining `enrollments` -> `users`, for the T9 roster screen.
class EnrolledStudent {
  final String enrollmentId;
  final String studentId;
  final String name;
  final String email;
  final DateTime enrolledAt;
  final EnrollmentStatus status;

  EnrolledStudent({
    required this.enrollmentId,
    required this.studentId,
    required this.name,
    required this.email,
    required this.enrolledAt,
    required this.status,
  });
}
