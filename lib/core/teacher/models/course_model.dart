enum CourseStatus { draft, published }

enum CourseDifficulty { beginner, intermediate, advanced }

extension CourseDifficultyLabel on CourseDifficulty {
  String get label {
    switch (this) {
      case CourseDifficulty.beginner:
        return 'Beginner';
      case CourseDifficulty.intermediate:
        return 'Intermediate';
      case CourseDifficulty.advanced:
        return 'Advanced';
    }
  }
}

class CourseModel {
  final String id;
  final String teacherId;
  final String name;
  final String category;
  final String description;
  final String? thumbnailUrl;
  final List<String> prerequisites;
  final CourseDifficulty difficulty;
  final CourseStatus status;
  final int enrolledCount;
  final bool requireApproval;
  final DateTime createdAt;

  CourseModel({
    required this.id,
    required this.teacherId,
    required this.name,
    required this.category,
    required this.description,
    this.thumbnailUrl,
    this.prerequisites = const [],
    this.difficulty = CourseDifficulty.beginner,
    this.status = CourseStatus.draft,
    this.enrolledCount = 0,
    this.requireApproval = false,
    required this.createdAt,
  });

  CourseModel copyWith({
    String? name,
    String? category,
    String? description,
    String? thumbnailUrl,
    List<String>? prerequisites,
    CourseDifficulty? difficulty,
    CourseStatus? status,
    int? enrolledCount,
    bool? requireApproval,
  }) {
    return CourseModel(
      id: id,
      teacherId: teacherId,
      name: name ?? this.name,
      category: category ?? this.category,
      description: description ?? this.description,
      thumbnailUrl: thumbnailUrl ?? this.thumbnailUrl,
      prerequisites: prerequisites ?? this.prerequisites,
      difficulty: difficulty ?? this.difficulty,
      status: status ?? this.status,
      enrolledCount: enrolledCount ?? this.enrolledCount,
      requireApproval: requireApproval ?? this.requireApproval,
      createdAt: createdAt,
    );
  }
}
