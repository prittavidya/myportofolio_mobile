import 'package:json_annotation/json_annotation.dart';

part 'experience.g.dart';

// Pengalaman portofolio yang disinkronkan dengan ExperienceSerializer di
// Django REST Framework (/api/v1/experiences/).
@JsonSerializable(fieldRename: FieldRename.snake)
class Experience {
  const Experience({
    required this.title,
    required this.description,
    required this.startedAt,
    this.category = defaultCategory,
    this.thumbnail,
    this.endedAt,
    this.id,
  });

  factory Experience.fromJson(Map<String, dynamic> json) =>
      _$ExperienceFromJson(json);

  // Sama dengan default dan EXPERIENCE_CHOICES pada model Django.
  static const String defaultCategory = 'full-time';
  static const Map<String, String> categoryLabels = {
    'internship': 'Internship',
    'research': 'Research',
    'volunteer': 'Volunteer',
    'part-time': 'Part-Time',
    'full-time': 'Full-Time',
    'freelance': 'Freelance',
  };

  // UUID dibuat oleh Django, jadi tidak ikut dikirim saat POST.
  @JsonKey(includeToJson: false)
  final String? id;

  final String title;
  final String description;

  @JsonKey(defaultValue: defaultCategory)
  final String category;

  // URLField(blank=True, null=True): null berarti tidak ada thumbnail.
  final String? thumbnail;

  final DateTime startedAt;

  // null berarti pengalaman masih berlangsung (lihat Experience.is_ongoing).
  final DateTime? endedAt;

  bool get isOngoing => endedAt == null;

  String get categoryLabel => categoryLabels[category] ?? category;

  Map<String, dynamic> toJson() => _$ExperienceToJson(this);
}
