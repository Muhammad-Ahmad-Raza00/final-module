import 'package:uuid/uuid.dart';

import '../models/user_model.dart';
import '../models/course_model.dart';
import '../models/enrollment_model.dart';
import '../models/assignment_model.dart';
import '../models/project_model.dart';
import '../models/course_content_models.dart';
import 'firestore_service.dart';

/// In-memory fake implementation of [FirestoreService].
///
/// Per the Shared Foundation: "If a real Firebase project isn't connected
/// in this session yet, build against a FirestoreService interface first
/// with an in-memory fake implementation — swap the real Firestore calls
/// in once both sides are wired together."
///
/// All reads/writes here are plain Dart collections held in memory; nothing
/// is persisted across app restarts. Every method returns a Future and
/// calls notifyListeners() after a mutation so widgets using
/// context.watch<FirestoreService>() rebuild, mirroring how a real
/// Firestore stream/snapshot would behave.
class FakeFirestoreService extends FirestoreService {
  final _uuid = const Uuid();

  final Map<String, AppUser> _users = {};
  final Map<String, Course> _courses = {};
  final Map<String, Enrollment> _enrollments = {};
  final Map<String, Assignment> _assignments = {};
  final Map<String, AssignmentSubmission> _assignmentSubmissions = {};
  final Map<String, Project> _projects = {};
  final Map<String, ProjectSubmission> _projectSubmissions = {};
  final Map<String, LectureVideo> _lectureVideos = {};
  final Map<String, LearningResource> _learningResources = {};
  final Map<String, Announcement> _announcements = {};
  final Map<String, AppNotification> _notifications = {};

  FakeFirestoreService() {
    _seed();
  }

  Future<void> _delay() => Future.delayed(const Duration(milliseconds: 250));

  void _seed() {
    const teacherId = 'demo-teacher-uid';

    _users[teacherId] = AppUser(
      uid: teacherId,
      name: 'Demo Teacher',
      email: 'teacher.demo@campusai.test',
      role: 'teacher',
      createdAt: DateTime.now().subtract(const Duration(days: 120)),
      onboardingComplete: true,
    );

    final courseSeeds = <Map<String, dynamic>>[
      {
        'name': 'Intro to Web Development',
        'category': 'Web Dev',
        'description':
            'Learn HTML, CSS, and JavaScript fundamentals to build responsive, modern websites from scratch.',
        'difficulty': 'Beginner',
        'prerequisites': <String>[],
      },
      {
        'name': 'Machine Learning Foundations',
        'category': 'AI/ML',
        'description':
            'A hands-on introduction to supervised learning, model evaluation, and basic neural networks.',
        'difficulty': 'Intermediate',
        'prerequisites': ['Basic Python', 'Linear Algebra'],
      },
      {
        'name': 'Computer Networks',
        'category': 'Networking',
        'description':
            'Covers the OSI model, TCP/IP, routing, and network security fundamentals.',
        'difficulty': 'Intermediate',
        'prerequisites': ['Intro to CS'],
      },
      {
        'name': 'Database Systems',
        'category': 'Databases',
        'description':
            'Relational modeling, SQL, normalization, indexing, and an introduction to NoSQL stores.',
        'difficulty': 'Beginner',
        'prerequisites': <String>[],
      },
      {
        'name': 'Flutter Mobile Development',
        'category': 'Mobile Dev',
        'description':
            'Build cross-platform mobile apps with Flutter and Dart, from widgets to state management.',
        'difficulty': 'Intermediate',
        'prerequisites': ['Intro to Programming'],
      },
      {
        'name': 'Advanced React & State Management',
        'category': 'Web Dev',
        'description':
            'Deep dive into React hooks, context, and popular state management patterns for large apps.',
        'difficulty': 'Advanced',
        'prerequisites': ['Intro to Web Development'],
      },
    ];

    for (final c in courseSeeds) {
      final id = _uuid.v4();
      _courses[id] = Course(
        id: id,
        teacherId: teacherId,
        name: c['name'] as String,
        category: c['category'] as String,
        description: c['description'] as String,
        thumbnailUrl: null,
        prerequisites: List<String>.from(c['prerequisites'] as List),
        difficulty: c['difficulty'] as String,
        status: 'published',
        enrolledCount: 12,
        createdAt: DateTime.now().subtract(const Duration(days: 30)),
      );
    }

    // Seed course content (assignments/projects/videos/resources/
    // announcements) for the first course so S4-S7 have something to show
    // as soon as a student enrolls in it.
    final firstCourseId = _courses.keys.first;

    final assignmentId = _uuid.v4();
    _assignments[assignmentId] = Assignment(
      id: assignmentId,
      courseId: firstCourseId,
      title: 'Build a Responsive Landing Page',
      instructions:
          'Create a single-page responsive landing page using semantic HTML and CSS Flexbox/Grid. '
          'Submit your solution as a .zip or .pdf writeup.',
      fileUrl: 'https://example.com/files/assignment1-brief.pdf',
      deadline: DateTime.now().add(const Duration(days: 5)),
      totalMarks: 100,
      createdAt: DateTime.now().subtract(const Duration(days: 3)),
    );

    final projectId = _uuid.v4();
    _projects[projectId] = Project(
      id: projectId,
      courseId: firstCourseId,
      title: 'Personal Portfolio Website',
      requirementsFileUrl: 'https://example.com/files/project1-requirements.pdf',
      supportingFiles: ['https://example.com/files/starter-template.zip'],
      deadline: DateTime.now().add(const Duration(days: 14)),
      createdAt: DateTime.now().subtract(const Duration(days: 2)),
    );

    final videoId = _uuid.v4();
    _lectureVideos[videoId] = LectureVideo(
      id: videoId,
      courseId: firstCourseId,
      title: 'Lecture 1 — HTML Fundamentals',
      url: 'https://example.com/lectures/lecture1',
      addedAt: DateTime.now().subtract(const Duration(days: 6)),
    );

    final resourceId = _uuid.v4();
    _learningResources[resourceId] = LearningResource(
      id: resourceId,
      courseId: firstCourseId,
      title: 'Week 1 Slides — Intro to HTML/CSS',
      type: 'ppt',
      fileUrl: 'https://example.com/files/week1-slides.pptx',
      uploadedAt: DateTime.now().subtract(const Duration(days: 6)),
    );

    final announcementId = _uuid.v4();
    _announcements[announcementId] = Announcement(
      id: announcementId,
      courseId: firstCourseId,
      message: 'Welcome to the course! Please check the Learning Resources tab for Week 1 slides.',
      createdAt: DateTime.now().subtract(const Duration(days: 6)),
    );

    // Demo notifications for the demo student account, so S9's screen has
    // something to show out of the box. In production the Teacher-track
    // session writes these docs when assignments/announcements are created
    // (per S9: "you don't need to generate notifications on real events").
    const demoStudentId = 'demo-student-uid';
    final notif1 = _uuid.v4();
    _notifications[notif1] = AppNotification(
      id: notif1,
      userId: demoStudentId,
      courseId: firstCourseId,
      type: 'announcement',
      message: 'New announcement posted in Intro to Web Development.',
      isRead: false,
      createdAt: DateTime.now().subtract(const Duration(hours: 5)),
    );
    final notif2 = _uuid.v4();
    _notifications[notif2] = AppNotification(
      id: notif2,
      userId: demoStudentId,
      courseId: firstCourseId,
      type: 'assignment',
      message: 'New assignment "Build a Responsive Landing Page" is due soon.',
      isRead: true,
      createdAt: DateTime.now().subtract(const Duration(days: 1)),
    );
  }

  // ---------------------------------------------------------------------
  // users
  // ---------------------------------------------------------------------
  @override
  Future<AppUser?> getUser(String uid) async {
    await _delay();
    return _users[uid];
  }

  @override
  Future<void> upsertUser(AppUser user) async {
    await _delay();
    _users[user.uid] = user;
    notifyListeners();
  }

  // ---------------------------------------------------------------------
  // courses
  // ---------------------------------------------------------------------
  @override
  Future<List<Course>> getCourses({String? status}) async {
    await _delay();
    final all = _courses.values.toList()..sort((a, b) => a.name.compareTo(b.name));
    if (status == null) return all;
    return all.where((c) => c.status == status).toList();
  }

  @override
  Future<Course?> getCourse(String courseId) async {
    await _delay();
    return _courses[courseId];
  }

  @override
  Future<void> incrementEnrolledCount(String courseId) async {
    final course = _courses[courseId];
    if (course == null) return;
    _courses[courseId] = course.copyWith(enrolledCount: course.enrolledCount + 1);
    notifyListeners();
  }

  // ---------------------------------------------------------------------
  // enrollments
  // ---------------------------------------------------------------------
  @override
  Future<List<Enrollment>> getEnrollmentsForStudent(String studentId) async {
    await _delay();
    return _enrollments.values.where((e) => e.studentId == studentId).toList();
  }

  @override
  Future<bool> isEnrolled(String courseId, String studentId) async {
    return _enrollments.values.any((e) => e.courseId == courseId && e.studentId == studentId);
  }

  @override
  Future<Enrollment> enrollStudent(String courseId, String studentId) async {
    await _delay();
    final existing = _enrollments.values.where(
      (e) => e.courseId == courseId && e.studentId == studentId,
    );
    if (existing.isNotEmpty) return existing.first;

    final id = _uuid.v4();
    final enrollment = Enrollment(
      id: id,
      courseId: courseId,
      studentId: studentId,
      enrolledAt: DateTime.now(),
      status: 'active',
    );
    _enrollments[id] = enrollment;
    await incrementEnrolledCount(courseId);
    notifyListeners();
    return enrollment;
  }

  // ---------------------------------------------------------------------
  // assignments
  // ---------------------------------------------------------------------
  @override
  Future<List<Assignment>> getAssignments(String courseId) async {
    await _delay();
    return _assignments.values.where((a) => a.courseId == courseId).toList()
      ..sort((a, b) => a.deadline.compareTo(b.deadline));
  }

  @override
  Future<AssignmentSubmission?> getAssignmentSubmission(
    String assignmentId,
    String studentId,
  ) async {
    await _delay();
    final matches = _assignmentSubmissions.values.where(
      (s) => s.assignmentId == assignmentId && s.studentId == studentId,
    );
    return matches.isEmpty ? null : matches.first;
  }

  @override
  Future<AssignmentSubmission> submitAssignment({
    required String assignmentId,
    required String studentId,
    required String fileUrl,
  }) async {
    await _delay();
    final existing = await getAssignmentSubmission(assignmentId, studentId);

    final submission = (existing ?? AssignmentSubmission(
      id: _uuid.v4(),
      assignmentId: assignmentId,
      studentId: studentId,
      fileUrl: fileUrl,
      submittedAt: DateTime.now(),
      status: 'submitted',
    ))
        .copyWith(fileUrl: fileUrl, submittedAt: DateTime.now(), status: 'submitted');

    _assignmentSubmissions[submission.id] = submission;
    notifyListeners();
    return submission;
  }

  // ---------------------------------------------------------------------
  // projects
  // ---------------------------------------------------------------------
  @override
  Future<List<Project>> getProjects(String courseId) async {
    await _delay();
    return _projects.values.where((p) => p.courseId == courseId).toList()
      ..sort((a, b) => a.deadline.compareTo(b.deadline));
  }

  @override
  Future<ProjectSubmission?> getProjectSubmission(String projectId, String studentId) async {
    await _delay();
    final matches = _projectSubmissions.values.where(
      (s) => s.projectId == projectId && s.studentId == studentId,
    );
    return matches.isEmpty ? null : matches.first;
  }

  @override
  Future<ProjectSubmission> submitProject({
    required String projectId,
    required String studentId,
    required String zipFileUrl,
  }) async {
    await _delay();
    final existing = await getProjectSubmission(projectId, studentId);

    final submission = (existing ?? ProjectSubmission(
      id: _uuid.v4(),
      projectId: projectId,
      studentId: studentId,
      zipFileUrl: zipFileUrl,
      submittedAt: DateTime.now(),
    ))
        .copyWith(zipFileUrl: zipFileUrl, submittedAt: DateTime.now());

    _projectSubmissions[submission.id] = submission;
    notifyListeners();
    return submission;
  }

  // ---------------------------------------------------------------------
  // lecture videos / learning resources
  // ---------------------------------------------------------------------
  @override
  Future<List<LectureVideo>> getLectureVideos(String courseId) async {
    await _delay();
    return _lectureVideos.values.where((v) => v.courseId == courseId).toList()
      ..sort((a, b) => a.addedAt.compareTo(b.addedAt));
  }

  @override
  Future<List<LearningResource>> getLearningResources(String courseId) async {
    await _delay();
    return _learningResources.values.where((r) => r.courseId == courseId).toList()
      ..sort((a, b) => a.uploadedAt.compareTo(b.uploadedAt));
  }

  // ---------------------------------------------------------------------
  // announcements
  // ---------------------------------------------------------------------
  @override
  Future<List<Announcement>> getAnnouncements(String courseId) async {
    await _delay();
    return _announcements.values.where((a) => a.courseId == courseId).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt)); // newest first
  }

  // ---------------------------------------------------------------------
  // notifications
  // ---------------------------------------------------------------------
  @override
  Future<List<AppNotification>> getNotifications(String userId) async {
    await _delay();
    return _notifications.values.where((n) => n.userId == userId).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt)); // newest first
  }

  @override
  Future<void> markNotificationRead(String notificationId) async {
    final n = _notifications[notificationId];
    if (n == null) return;
    _notifications[notificationId] = n.copyWith(isRead: true);
    notifyListeners();
  }
}
