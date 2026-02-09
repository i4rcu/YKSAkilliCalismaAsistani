class Concept {
  final String id;
  final String name;
  final String subjectId;

  Concept({
    required this.id,
    required this.name,
    required this.subjectId,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'subjectId': subjectId,
    };
  }

  factory Concept.fromJson(Map<String, dynamic> json) {
    return Concept(
      id: json['id'],
      name: json['name'],
      subjectId: json['subjectId'],
    );
  }
}
