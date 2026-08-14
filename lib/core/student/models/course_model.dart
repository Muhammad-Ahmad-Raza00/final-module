/// Firestore collection: `courses`
/// Fields: { id, teacherId, name, category, description, thumbnailUrl,
///           prerequisites: [], difficulty, status: 'draft'|'published',
///           enrolledCount, createdAt }
class Course {
  final String id;
  final String teacherId;
  final String name;
  final String category;
  final String description;
  final String? thumbnailUrl;
  final List<String> prerequisites;
  final String difficulty;
  final String status; // 'draft' | 'published'
  final int enrolledCount;
  final DateTime createdAt;

  const Course({
    required this.id,
    required this.teacherId,
    required this.name,
    required this.category,
    required this.description,
    this.thumbnailUrl,
    this.prerequisites = const [],
    required this.difficulty,
    required this.status,
    this.enrolledCount = 0,
    required this.createdAt,
  });

  Course copyWith({int? enrolledCount, String? status}) => Course(
        id: id,
        teacherId: teacherId,
        name: name,
        category: category,
        description: description,
        thumbnailUrl: thumbnailUrl,
        prerequisites: prerequisites,
        difficulty: difficulty,
        status: status ?? this.status,
        enrolledCount: enrolledCount ?? this.enrolledCount,
        createdAt: createdAt,
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'teacherId': teacherId,
        'name': name,
        'category': category,
        'description': description,
        'thumbnailUrl': thumbnailUrl,
        'prerequisites': prerequisites,
        'difficulty': difficulty,
        'status': status,
        'enrolledCount': enrolledCount,
        'createdAt': createdAt.toIso8601String(),
      };

  factory Course.fromMap(Map<String, dynamic> map) => Course(
        id: map['id'] as String,
        teacherId: map['teacherId'] as String,
        name: map['name'] as String,
        category: map['category'] as String,
        description: map['description'] as String? ?? '',
        thumbnailUrl: map['thumbnailUrl'] as String?,
        prerequisites: List<String>.from(map['prerequisites'] as List? ?? const []),
        difficulty: map['difficulty'] as String? ?? 'Beginner',
        status: map['status'] as String? ?? 'draft',
        enrolledCount: map['enrolledCount'] as int? ?? 0,
        createdAt: DateTime.tryParse(map['createdAt']?.toString() ?? '') ?? DateTime.now(),
      );
}
