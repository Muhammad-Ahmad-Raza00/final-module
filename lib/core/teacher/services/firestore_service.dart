import '../models/course_model.dart';
import '../models/assignment_model.dart';
import '../models/assignment_submission_model.dart';
import '../models/notification_model.dart';
import '../models/enrollment_model.dart';
import '../models/project_model.dart';
import '../models/project_submission_model.dart';
import '../models/lecture_video_model.dart';
import '../models/learning_resource_model.dart';

/// Abstract interface matching the Shared Foundation Firestore schema.
/// Build against this now; swap in a real `FirebaseFirestoreService` once
/// both Teacher and Student sessions are wired together.
abstract class FirestoreService {
  // courses
  Future<List<CourseModel>> getCoursesForTeacher(String teacherId);
  Future<CourseModel?> getCourse(String courseId);
  Future<CourseModel> createCourse(CourseModel course);
  Future<CourseModel> updateCourse(CourseModel course);
  Future<void> deleteCourse(String courseId);

  // enrollments
  Future<List<EnrollmentModel>> getEnrollmentsForCourse(String courseId);

  // assignments
  Future<List<AssignmentModel>> getAssignmentsForCourse(String courseId);
  Future<AssignmentModel> createAssignment(AssignmentModel assignment);
  Future<AssignmentModel> updateAssignment(AssignmentModel assignment);
  Future<void> deleteAssignment(String assignmentId);

  // assignment submissions
  Future<List<AssignmentSubmissionModel>> getSubmissionsForAssignment(
      String assignmentId);
  Future<AssignmentSubmissionModel> gradeSubmission(
      String submissionId, double grade, String feedback);

  // notifications
  Future<void> notifyEnrolledStudents({
    required String courseId,
    required String type,
    required String message,
  });

  // projects (T6)
  Future<List<ProjectModel>> getProjectsForCourse(String courseId);
  Future<ProjectModel> createProject(ProjectModel project);
  Future<ProjectModel> updateProject(ProjectModel project);
  Future<void> deleteProject(String projectId);
  Future<List<ProjectSubmissionModel>> getSubmissionsForProject(String projectId);
  Future<ProjectSubmissionModel> gradeProjectSubmission(
      String submissionId, double grade, String feedback);

  // lecture videos (T7)
  Future<List<LectureVideoModel>> getVideosForCourse(String courseId);
  Future<LectureVideoModel> addVideo(LectureVideoModel video);
  Future<LectureVideoModel> updateVideo(LectureVideoModel video);
  Future<void> deleteVideo(String videoId);

  // learning resources (T8)
  Future<List<LearningResourceModel>> getResourcesForCourse(String courseId);
  Future<LearningResourceModel> uploadResource(LearningResourceModel resource);
  Future<LearningResourceModel> renameResource(String resourceId, String newTitle);
  Future<void> deleteResource(String resourceId);

  // enrolled students (T9)
  Future<List<EnrolledStudent>> getEnrolledStudents(String courseId);
  Future<List<EnrolledStudent>> getPendingRequests(String courseId);
  Future<void> approveEnrollment(String enrollmentId);
  Future<void> rejectEnrollment(String enrollmentId);
}
