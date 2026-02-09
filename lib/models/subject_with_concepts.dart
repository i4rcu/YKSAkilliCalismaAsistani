import 'concept.dart';
import 'subject.dart';

class SubjectWithConcepts {
  final Subject subject;
  final List<Concept> concepts;

  SubjectWithConcepts({
    required this.subject,
    required this.concepts,
  });

  Map<String, dynamic> toJson() {
    return {
      'subject': subject.toJson(),
      'concepts': concepts.map((c) => c.toJson()).toList(),
    };
  }

  factory SubjectWithConcepts.fromJson(Map<String, dynamic> json) {
    return SubjectWithConcepts(
      subject: Subject.fromJson(json['subject']),
      concepts: (json['concepts'] as List)
          .map((c) => Concept.fromJson(c))
          .toList(),
    );
  }
}
