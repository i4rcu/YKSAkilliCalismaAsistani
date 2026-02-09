import 'question.dart';

class Exam {
  final String id;
  final String name;
  final DateTime createdAt;
  final List<Question> questions;
  final int duration; // dakika cinsinden
  
  Exam({
    required this.id,
    required this.name,
    required this.createdAt,
    required this.questions,
    required this.duration,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'createdAt': createdAt.toIso8601String(),
      'questions': questions.map((q) => q.toJson()).toList(),
      'duration': duration,
    };
  }

  factory Exam.fromJson(Map<String, dynamic> json) {
    return Exam(
      id: json['id'],
      name: json['name'],
      createdAt: DateTime.parse(json['createdAt']),
      questions: (json['questions'] as List)
          .map((q) => Question.fromJson(q))
          .toList(),
      duration: json['duration'],
    );
  }
}
