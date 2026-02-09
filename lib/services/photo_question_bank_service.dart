import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

class PhotoQuestionBankService {
  static const Set<String> photoEnabledSubjectIds = {
    'mat',
    'fiz',
    'kim',
    'biy',
    'cog',
  };

  static const Map<String, String> _subjectIdToAssetPath = {
    'mat': 'lib/question_with_photo/Matematik.json',
    'fiz': 'lib/question_with_photo/Fizik.json',
    'kim': 'lib/question_with_photo/Kimya.json',
    'biy': 'lib/question_with_photo/Biyoloji.json',
    'cog': 'lib/question_with_photo/Coğrafya.json',
  };

  const PhotoQuestionBankService();

  bool isPhotoEnabledSubject(String subjectId) =>
      photoEnabledSubjectIds.contains(subjectId);

  String? assetPathForSubject(String subjectId) =>
      _subjectIdToAssetPath[subjectId];

  Future<List<PhotoQuestionRef>> loadAllForSubject(String subjectId) async {
    final assetPath = assetPathForSubject(subjectId);
    if (assetPath == null) return const [];

    final jsonString = await rootBundle.loadString(assetPath);
    final decoded = jsonDecode(jsonString);
    if (decoded is! List) return const [];

    final refs = <PhotoQuestionRef>[];
    for (final item in decoded) {
      if (item is Map) {
        final map = item.cast<String, dynamic>();
        final id = (map['id'] ?? '').toString().trim();
        if (id.isEmpty) continue;

        final answer = map['answer'];
        final answerIndex = _parseAnswerIndex(answer);
        if (answerIndex == null) continue;

        refs.add(
          PhotoQuestionRef(
            id: id,
            correctAnswer: answerIndex,
            topic: (map['topic'] ?? '').toString(),
          ),
        );
      }
    }

    return refs;
  }

  int? _parseAnswerIndex(dynamic value) {
    if (value == null) return null;
    if (value is int) {
      return (value >= 0 && value <= 4) ? value : null;
    }
    final s = value.toString().trim();
    final asInt = int.tryParse(s);
    if (asInt != null) return (asInt >= 0 && asInt <= 4) ? asInt : null;

    if (s.length == 1) {
      switch (s.toUpperCase()) {
        case 'A':
          return 0;
        case 'B':
          return 1;
        case 'C':
          return 2;
        case 'D':
          return 3;
        case 'E':
          return 4;
      }
    }

    return null;
  }
}

class PhotoQuestionRef {
  final String id;
  final int correctAnswer;
  final String topic;

  const PhotoQuestionRef({
    required this.id,
    required this.correctAnswer,
    required this.topic,
  });
}
