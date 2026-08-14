import 'package:flutter/foundation.dart';

import '../models/user_model.dart';
import '../models/course_model.dart';
import '../models/enrollment_model.dart';
import '../models/assignment_model.dart';
import '../models/project_model.dart';
import '../models/course_content_models.dart';

/// Firestore collection names — kept identical to the Shared Foundation spec
/// so both the Student and Teacher tracks read/write compatible data once a
/// real Firebase project is wired in.
class FirestoreCollections {
  static const users = 'users';
  static const courses = 'courses';
  static const enrollments = 'enrollments';
  static const assignments = 'assignments';
  static const assignmentSubmissions = 'assignmentSubmissions';
  static const projects = 'projects';
  static const projectSubmissions = 'projectSubmissions';
  static const lectureVideos = 'lectureVideos';
  static const learningResources = 'learningResources';
  static const notifications = 'notifications';
  static const announcements = 'announcements';
}

/// Abstract data-access contract for everything the Student track needs.
///
/// This is intentionally Firestore-shaped (collection-style reads/writes,
/// doc-id based lookups) so a real `FirebaseFirestoreService` can implement
/// this same interface later — swap the provider binding in `main.dart`
/// and no UI code needs to change.
abstract class FirestoreService extends ChangeNotifier {
  // -- users --------------------------------------------------------------
  Future<AppUser?> getUser(String uid);
  Future<void> upsertUser(AppUser user);

  // -- courses --------------------------------------------------------------
  Future<List<Course>> getCourses({String? status});
  Future<Course?> getCourse(String courseId);
  Future<void> incrementEnrolledCount(String courseId);

  // -- enrollments ----------------------------------------------------------
  Future<List<Enrollment>> getEnrollmentsForStudent(String studentId);
  Future<bool> isEnrolled(String courseId, String studentId);
  Future<Enrollment> enrollStudent(String courseId, String studentId);

  // -- assignments ------------------------------------------------------------
  Future<List<Assignment>> getAssignments(String courseId);
  Future<AssignmentSubmission?> getAssignmentSubmission(String assignmentId, String studentId);
  Future<AssignmentSubmission> submitAssignment({
    required String assignmentId,
    required String studentId,
    required String fileUrl,
  });

  // -- projects ---------------------------------------------------------------
  Future<List<Project>> getProjects(String courseId);
  Future<ProjectSubmission?> getProjectSubmission(String projectId, String studentId);
  Future<ProjectSubmission> submitProject({
    required String projectId,
    required String studentId,
    required String zipFileUrl,
  });

  // -- lecture videos / learning resources -------------------------------------
  Future<List<LectureVideo>> getLectureVideos(String courseId);
  Future<List<LearningResource>> getLearningResources(String courseId);

  // -- announcements ------------------------------------------------------------
  Future<List<Announcement>> getAnnouncements(String courseId);

  // -- notifications ------------------------------------------------------------
  Future<List<AppNotification>> getNotifications(String userId);
  Future<void> markNotificationRead(String notificationId);
}
