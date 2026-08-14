import 'package:uuid/uuid.dart';
import '../models/course_model.dart';
import '../models/assignment_model.dart';
import '../models/assignment_submission_model.dart';
import '../models/notification_model.dart';
import '../models/enrollment_model.dart';
import '../models/project_model.dart';
import '../models/project_submission_model.dart';
import '../models/lecture_video_model.dart';
import '../models/learning_resource_model.dart';
import 'firestore_service.dart';

/// In-memory fake so the Teacher track runs standalone before a real
/// Firebase project is connected. Seeded with demo data so T2-T5 have
/// something to show immediately.
class InMemoryFirestoreService extends FirestoreService {
  static const _teacherId = 'teacher-demo-uid';
  final _uuid = const Uuid();

  final List<CourseModel> _courses = [];
  final List<EnrollmentModel> _enrollments = [];
  final List<AssignmentModel> _assignments = [];
  final List<AssignmentSubmissionModel> _submissions = [];
  final List<NotificationModel> _notifications = [];
  final List<ProjectModel> _projects = [];
  final List<ProjectSubmissionModel> _projectSubmissions = [];
  final List<LectureVideoModel> _videos = [];
  final List<LearningResourceModel> _resources = [];

  // studentId -> (name, email) — stands in for the `users` collection join.
  final Map<String, (String, String)> _studentDirectory = {
    'student-1': ('Ali Hassan', 'ali.hassan@campusai.test'),
    'student-2': ('Fatima Noor', 'fatima.noor@campusai.test'),
    'student-3': ('Bilal Ahmed', 'bilal.ahmed@campusai.test'),
    'student-4': ('Sara Khan', 'sara.khan@campusai.test'),
  };

  InMemoryFirestoreService() {
    _seed();
  }

  void _seed() {
    final course1 = CourseModel(
      id: 'course-1',
      teacherId: _teacherId,
      name: 'Data Structures & Algorithms',
      category: 'Computer Science',
      description:
          'Core DSA concepts: arrays, trees, graphs, and algorithmic complexity.',
      prerequisites: const ['Intro to Programming'],
      difficulty: CourseDifficulty.intermediate,
      status: CourseStatus.published,
      enrolledCount: 3,
      createdAt: DateTime.now().subtract(const Duration(days: 40)),
    );
    final course2 = CourseModel(
      id: 'course-2',
      teacherId: _teacherId,
      name: 'Mobile App Development',
      category: 'Software Engineering',
      description: 'Building cross-platform apps with Flutter.',
      prerequisites: const [],
      difficulty: CourseDifficulty.beginner,
      status: CourseStatus.draft,
      enrolledCount: 0,
      createdAt: DateTime.now().subtract(const Duration(days: 10)),
    );
    _courses.addAll([course1, course2]);

    final students = [
      ('student-1', 'Ali Hassan'),
      ('student-2', 'Fatima Noor'),
      ('student-3', 'Bilal Ahmed'),
    ];
    for (final s in students) {
      _enrollments.add(EnrollmentModel(
        id: _uuid.v4(),
        courseId: course1.id,
        studentId: s.$1,
        enrolledAt: DateTime.now().subtract(const Duration(days: 30)),
        status: EnrollmentStatus.approved,
      ));
    }

    final assignment1 = AssignmentModel(
      id: 'assign-1',
      courseId: course1.id,
      title: 'Assignment 1: Sorting Algorithms',
      instructions:
          'Implement merge sort and quick sort, compare their runtimes on random arrays.',
      deadline: DateTime.now().subtract(const Duration(days: 2)),
      totalMarks: 100,
      createdAt: DateTime.now().subtract(const Duration(days: 14)),
    );
    final assignment2 = AssignmentModel(
      id: 'assign-2',
      courseId: course1.id,
      title: 'Assignment 2: Binary Trees',
      instructions: 'Implement a BST with insert, delete, and traversal methods.',
      deadline: DateTime.now().add(const Duration(days: 5)),
      totalMarks: 50,
      createdAt: DateTime.now().subtract(const Duration(days: 3)),
    );
    _assignments.addAll([assignment1, assignment2]);

    _submissions.addAll([
      AssignmentSubmissionModel(
        id: _uuid.v4(),
        assignmentId: assignment1.id,
        studentId: 'student-1',
        studentName: 'Ali Hassan',
        fileUrl: 'mock://submissions/ali_sorting.pdf',
        submittedAt: DateTime.now().subtract(const Duration(days: 3)),
        status: SubmissionStatus.onTime,
        grade: 92,
        feedback: 'Great analysis, minor edge-case bug in quicksort.',
      ),
      AssignmentSubmissionModel(
        id: _uuid.v4(),
        assignmentId: assignment1.id,
        studentId: 'student-2',
        studentName: 'Fatima Noor',
        fileUrl: 'mock://submissions/fatima_sorting.pdf',
        submittedAt: DateTime.now().subtract(const Duration(days: 1)),
        status: SubmissionStatus.late,
      ),
      AssignmentSubmissionModel(
        id: _uuid.v4(),
        assignmentId: assignment1.id,
        studentId: 'student-3',
        studentName: 'Bilal Ahmed',
        status: SubmissionStatus.notSubmitted,
      ),
    ]);

    // course1 requires manual approval — one pending request for T9 demo.
    final courseIdx = _courses.indexWhere((c) => c.id == course1.id);
    _courses[courseIdx] = course1.copyWith(requireApproval: true);
    _enrollments.add(EnrollmentModel(
      id: _uuid.v4(),
      courseId: course1.id,
      studentId: 'student-4',
      enrolledAt: DateTime.now().subtract(const Duration(hours: 6)),
      status: EnrollmentStatus.pending,
    ));

    final project1 = ProjectModel(
      id: 'project-1',
      courseId: course1.id,
      title: 'Final Project: Graph Visualizer',
      requirementsFileUrl: 'mock://requirements/graph_visualizer.pdf',
      supportingFiles: const ['mock://support/starter_kit.zip'],
      deadline: DateTime.now().add(const Duration(days: 12)),
      createdAt: DateTime.now().subtract(const Duration(days: 5)),
    );
    _projects.add(project1);

    _projectSubmissions.addAll([
      ProjectSubmissionModel(
        id: _uuid.v4(),
        projectId: project1.id,
        studentId: 'student-1',
        studentName: 'Ali Hassan',
        zipFileUrl: 'mock://submissions/ali_graph_viz.zip',
        submittedAt: DateTime.now().subtract(const Duration(days: 1)),
        grade: 88,
        feedback: 'Solid traversal implementation, UI could use polish.',
      ),
      ProjectSubmissionModel(
        id: _uuid.v4(),
        projectId: project1.id,
        studentId: 'student-2',
        studentName: 'Fatima Noor',
      ),
      ProjectSubmissionModel(
        id: _uuid.v4(),
        projectId: project1.id,
        studentId: 'student-3',
        studentName: 'Bilal Ahmed',
      ),
    ]);

    _videos.addAll([
      LectureVideoModel(
        id: _uuid.v4(),
        courseId: course1.id,
        title: 'Lecture 1: Big-O Notation',
        url: 'https://youtube.com/watch?v=example1',
        addedAt: DateTime.now().subtract(const Duration(days: 35)),
      ),
      LectureVideoModel(
        id: _uuid.v4(),
        courseId: course1.id,
        title: 'Lecture 2: Arrays & Linked Lists',
        url: 'https://youtube.com/watch?v=example2',
        addedAt: DateTime.now().subtract(const Duration(days: 28)),
      ),
    ]);

    _resources.addAll([
      LearningResourceModel(
        id: _uuid.v4(),
        courseId: course1.id,
        title: 'Week 1 Slides',
        type: ResourceType.ppt,
        fileUrl: 'mock://resources/week1_slides.pptx',
        uploadedAt: DateTime.now().subtract(const Duration(days: 34)),
      ),
      LearningResourceModel(
        id: _uuid.v4(),
        courseId: course1.id,
        title: 'DSA Course Handbook',
        type: ResourceType.pdf,
        fileUrl: 'mock://resources/handbook.pdf',
        uploadedAt: DateTime.now().subtract(const Duration(days: 30)),
      ),
    ]);
  }

  // ---- courses ----

  @override
  Future<List<CourseModel>> getCoursesForTeacher(String teacherId) async {
    await _delay();
    return _courses.where((c) => c.teacherId == teacherId).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  @override
  Future<CourseModel?> getCourse(String courseId) async {
    await _delay();
    try {
      return _courses.firstWhere((c) => c.id == courseId);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<CourseModel> createCourse(CourseModel course) async {
    await _delay();
    final withId = CourseModel(
      id: _uuid.v4(),
      teacherId: course.teacherId,
      name: course.name,
      category: course.category,
      description: course.description,
      thumbnailUrl: course.thumbnailUrl,
      prerequisites: course.prerequisites,
      difficulty: course.difficulty,
      status: course.status,
      enrolledCount: 0,
      requireApproval: course.requireApproval,
      createdAt: DateTime.now(),
    );
    _courses.add(withId);
    return withId;
  }

  @override
  Future<CourseModel> updateCourse(CourseModel course) async {
    await _delay();
    final idx = _courses.indexWhere((c) => c.id == course.id);
    if (idx == -1) throw Exception('Course not found');
    _courses[idx] = course;
    return course;
  }

  @override
  Future<void> deleteCourse(String courseId) async {
    await _delay();
    _courses.removeWhere((c) => c.id == courseId);
    _assignments.removeWhere((a) => a.courseId == courseId);
  }

  // ---- enrollments ----

  @override
  Future<List<EnrollmentModel>> getEnrollmentsForCourse(String courseId) async {
    await _delay();
    return _enrollments.where((e) => e.courseId == courseId).toList();
  }

  // ---- assignments ----

  @override
  Future<List<AssignmentModel>> getAssignmentsForCourse(String courseId) async {
    await _delay();
    return _assignments.where((a) => a.courseId == courseId).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  @override
  Future<AssignmentModel> createAssignment(AssignmentModel assignment) async {
    await _delay();
    final withId = AssignmentModel(
      id: _uuid.v4(),
      courseId: assignment.courseId,
      title: assignment.title,
      instructions: assignment.instructions,
      fileUrl: assignment.fileUrl,
      deadline: assignment.deadline,
      totalMarks: assignment.totalMarks,
      createdAt: DateTime.now(),
    );
    _assignments.add(withId);
    await notifyEnrolledStudents(
      courseId: assignment.courseId,
      type: 'assignment_created',
      message: 'New assignment posted: ${withId.title}',
    );
    return withId;
  }

  @override
  Future<AssignmentModel> updateAssignment(AssignmentModel assignment) async {
    await _delay();
    final idx = _assignments.indexWhere((a) => a.id == assignment.id);
    if (idx == -1) throw Exception('Assignment not found');
    _assignments[idx] = assignment;
    return assignment;
  }

  @override
  Future<void> deleteAssignment(String assignmentId) async {
    await _delay();
    _assignments.removeWhere((a) => a.id == assignmentId);
    _submissions.removeWhere((s) => s.assignmentId == assignmentId);
  }

  // ---- assignment submissions ----

  @override
  Future<List<AssignmentSubmissionModel>> getSubmissionsForAssignment(
      String assignmentId) async {
    await _delay();
    return _submissions.where((s) => s.assignmentId == assignmentId).toList();
  }

  @override
  Future<AssignmentSubmissionModel> gradeSubmission(
      String submissionId, double grade, String feedback) async {
    await _delay();
    final idx = _submissions.indexWhere((s) => s.id == submissionId);
    if (idx == -1) throw Exception('Submission not found');
    final updated = _submissions[idx].copyWith(grade: grade, feedback: feedback);
    _submissions[idx] = updated;
    return updated;
  }

  // ---- notifications ----

  @override
  Future<void> notifyEnrolledStudents({
    required String courseId,
    required String type,
    required String message,
  }) async {
    final enrolled = _enrollments.where((e) => e.courseId == courseId);
    for (final e in enrolled) {
      _notifications.add(NotificationModel(
        id: _uuid.v4(),
        userId: e.studentId,
        courseId: courseId,
        type: type,
        message: message,
        createdAt: DateTime.now(),
      ));
    }
  }

  // ---- projects (T6) ----

  @override
  Future<List<ProjectModel>> getProjectsForCourse(String courseId) async {
    await _delay();
    return _projects.where((p) => p.courseId == courseId).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  @override
  Future<ProjectModel> createProject(ProjectModel project) async {
    await _delay();
    final withId = ProjectModel(
      id: _uuid.v4(),
      courseId: project.courseId,
      title: project.title,
      requirementsFileUrl: project.requirementsFileUrl,
      supportingFiles: project.supportingFiles,
      deadline: project.deadline,
      createdAt: DateTime.now(),
    );
    _projects.add(withId);
    await notifyEnrolledStudents(
      courseId: project.courseId,
      type: 'project_created',
      message: 'New project posted: ${withId.title}',
    );
    return withId;
  }

  @override
  Future<ProjectModel> updateProject(ProjectModel project) async {
    await _delay();
    final idx = _projects.indexWhere((p) => p.id == project.id);
    if (idx == -1) throw Exception('Project not found');
    _projects[idx] = project;
    return project;
  }

  @override
  Future<void> deleteProject(String projectId) async {
    await _delay();
    _projects.removeWhere((p) => p.id == projectId);
    _projectSubmissions.removeWhere((s) => s.projectId == projectId);
  }

  @override
  Future<List<ProjectSubmissionModel>> getSubmissionsForProject(String projectId) async {
    await _delay();
    return _projectSubmissions.where((s) => s.projectId == projectId).toList();
  }

  @override
  Future<ProjectSubmissionModel> gradeProjectSubmission(
      String submissionId, double grade, String feedback) async {
    await _delay();
    final idx = _projectSubmissions.indexWhere((s) => s.id == submissionId);
    if (idx == -1) throw Exception('Submission not found');
    final updated = _projectSubmissions[idx].copyWith(grade: grade, feedback: feedback);
    _projectSubmissions[idx] = updated;
    return updated;
  }

  // ---- lecture videos (T7) ----

  @override
  Future<List<LectureVideoModel>> getVideosForCourse(String courseId) async {
    await _delay();
    return _videos.where((v) => v.courseId == courseId).toList()
      ..sort((a, b) => a.addedAt.compareTo(b.addedAt));
  }

  @override
  Future<LectureVideoModel> addVideo(LectureVideoModel video) async {
    await _delay();
    final withId = LectureVideoModel(
      id: _uuid.v4(),
      courseId: video.courseId,
      title: video.title,
      url: video.url,
      addedAt: DateTime.now(),
    );
    _videos.add(withId);
    return withId;
  }

  @override
  Future<LectureVideoModel> updateVideo(LectureVideoModel video) async {
    await _delay();
    final idx = _videos.indexWhere((v) => v.id == video.id);
    if (idx == -1) throw Exception('Video not found');
    _videos[idx] = video;
    return video;
  }

  @override
  Future<void> deleteVideo(String videoId) async {
    await _delay();
    _videos.removeWhere((v) => v.id == videoId);
  }

  // ---- learning resources (T8) ----

  @override
  Future<List<LearningResourceModel>> getResourcesForCourse(String courseId) async {
    await _delay();
    return _resources.where((r) => r.courseId == courseId).toList()
      ..sort((a, b) => b.uploadedAt.compareTo(a.uploadedAt));
  }

  @override
  Future<LearningResourceModel> uploadResource(LearningResourceModel resource) async {
    await _delay();
    final withId = LearningResourceModel(
      id: _uuid.v4(),
      courseId: resource.courseId,
      title: resource.title,
      type: resource.type,
      fileUrl: resource.fileUrl,
      uploadedAt: DateTime.now(),
    );
    _resources.add(withId);
    return withId;
  }

  @override
  Future<LearningResourceModel> renameResource(String resourceId, String newTitle) async {
    await _delay();
    final idx = _resources.indexWhere((r) => r.id == resourceId);
    if (idx == -1) throw Exception('Resource not found');
    final old = _resources[idx];
    final updated = LearningResourceModel(
      id: old.id,
      courseId: old.courseId,
      title: newTitle,
      type: old.type,
      fileUrl: old.fileUrl,
      uploadedAt: old.uploadedAt,
    );
    _resources[idx] = updated;
    return updated;
  }

  @override
  Future<void> deleteResource(String resourceId) async {
    await _delay();
    _resources.removeWhere((r) => r.id == resourceId);
  }

  // ---- enrolled students (T9) ----

  EnrolledStudent _joinStudent(EnrollmentModel e) {
    final dir = _studentDirectory[e.studentId];
    return EnrolledStudent(
      enrollmentId: e.id,
      studentId: e.studentId,
      name: dir?.$1 ?? 'Unknown Student',
      email: dir?.$2 ?? '',
      enrolledAt: e.enrolledAt,
      status: e.status,
    );
  }

  @override
  Future<List<EnrolledStudent>> getEnrolledStudents(String courseId) async {
    await _delay();
    return _enrollments
        .where((e) => e.courseId == courseId && e.status == EnrollmentStatus.approved)
        .map(_joinStudent)
        .toList();
  }

  @override
  Future<List<EnrolledStudent>> getPendingRequests(String courseId) async {
    await _delay();
    return _enrollments
        .where((e) => e.courseId == courseId && e.status == EnrollmentStatus.pending)
        .map(_joinStudent)
        .toList();
  }

  @override
  Future<void> approveEnrollment(String enrollmentId) async {
    await _delay();
    final idx = _enrollments.indexWhere((e) => e.id == enrollmentId);
    if (idx == -1) return;
    _enrollments[idx] = _enrollments[idx].copyWith(status: EnrollmentStatus.approved);
    final courseId = _enrollments[idx].courseId;
    final courseIdx = _courses.indexWhere((c) => c.id == courseId);
    if (courseIdx != -1) {
      _courses[courseIdx] =
          _courses[courseIdx].copyWith(enrolledCount: _courses[courseIdx].enrolledCount + 1);
    }
  }

  @override
  Future<void> rejectEnrollment(String enrollmentId) async {
    await _delay();
    final idx = _enrollments.indexWhere((e) => e.id == enrollmentId);
    if (idx == -1) return;
    _enrollments[idx] = _enrollments[idx].copyWith(status: EnrollmentStatus.rejected);
  }

  Future<void> _delay() => Future.delayed(const Duration(milliseconds: 250));
}
