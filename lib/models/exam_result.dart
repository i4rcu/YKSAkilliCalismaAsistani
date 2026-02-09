class ExamResult {
  final String id;
  final String examId;
  final DateTime completedAt;
  final Map<String, int?> answers; // questionId -> cevap (0-4 arası, null = boş)
  final int correctCount;
  final int wrongCount;
  final int emptyCount;
  final double netScore; // Doğru - (Yanlış/4)
  final Map<String, TopicPerformance> topicPerformances; // konu bazlı performans

  ExamResult({
    required this.id,
    required this.examId,
    required this.completedAt,
    required this.answers,
    required this.correctCount,
    required this.wrongCount,
    required this.emptyCount,
    required this.netScore,
    required this.topicPerformances,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'examId': examId,
      'completedAt': completedAt.toIso8601String(),
      'answers': answers,
      'correctCount': correctCount,
      'wrongCount': wrongCount,
      'emptyCount': emptyCount,
      'netScore': netScore,
      'topicPerformances': topicPerformances.map((k, v) => MapEntry(k, v.toJson())),
    };
  }

  factory ExamResult.fromJson(Map<String, dynamic> json) {
    return ExamResult(
      id: json['id'],
      examId: json['examId'],
      completedAt: DateTime.parse(json['completedAt']),
      answers: Map<String, int?>.from(json['answers']),
      correctCount: json['correctCount'],
      wrongCount: json['wrongCount'],
      emptyCount: json['emptyCount'],
      netScore: json['netScore'].toDouble(),
      topicPerformances: (json['topicPerformances'] as Map<String, dynamic>)
          .map((k, v) => MapEntry(k, TopicPerformance.fromJson(v))),
    );
  }
}

class TopicPerformance {
  final String topic;
  final int totalQuestions;
  final int correctAnswers;
  final int wrongAnswers;
  final int emptyAnswers;
  final double successRate; // Başarı oranı %

  TopicPerformance({
    required this.topic,
    required this.totalQuestions,
    required this.correctAnswers,
    required this.wrongAnswers,
    required this.emptyAnswers,
    required this.successRate,
  });

  Map<String, dynamic> toJson() {
    return {
      'topic': topic,
      'totalQuestions': totalQuestions,
      'correctAnswers': correctAnswers,
      'wrongAnswers': wrongAnswers,
      'emptyAnswers': emptyAnswers,
      'successRate': successRate,
    };
  }

  factory TopicPerformance.fromJson(Map<String, dynamic> json) {
    return TopicPerformance(
      topic: json['topic'],
      totalQuestions: json['totalQuestions'],
      correctAnswers: json['correctAnswers'],
      wrongAnswers: json['wrongAnswers'],
      emptyAnswers: json['emptyAnswers'],
      successRate: json['successRate'].toDouble(),
    );
  }
}
