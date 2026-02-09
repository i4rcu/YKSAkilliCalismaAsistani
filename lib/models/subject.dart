class Subject {
  final String id;
  final String name;
  final String category; // Matematik, Türkçe, Fen, Sosyal

  Subject({
    required this.id,
    required this.name,
    required this.category,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'category': category,
    };
  }

  factory Subject.fromJson(Map<String, dynamic> json) {
    return Subject(
      id: json['id'],
      name: json['name'],
      category: json['category'],
    );
  }
}
