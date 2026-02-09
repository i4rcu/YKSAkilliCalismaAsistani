import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../models/exam_result.dart';

class StorageService {
  static const String _examResultsKey = 'exam_results';

  // Sınav sonuçlarını kaydet
  Future<void> saveExamResult(ExamResult result) async {
    final prefs = await SharedPreferences.getInstance();
    final results = await getAllExamResults();
    results.add(result);
    
    final jsonList = results.map((r) => r.toJson()).toList();
    await prefs.setString(_examResultsKey, jsonEncode(jsonList));
  }

  // Tüm sınav sonuçlarını getir
  Future<List<ExamResult>> getAllExamResults() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonString = prefs.getString(_examResultsKey);
    
    if (jsonString == null) {
      return [];
    }

    final List<dynamic> jsonList = jsonDecode(jsonString);
    return jsonList.map((json) => ExamResult.fromJson(json)).toList();
  }

  // Son N sınav sonucunu getir
  Future<List<ExamResult>> getRecentExamResults(int count) async {
    final results = await getAllExamResults();
    results.sort((a, b) => b.completedAt.compareTo(a.completedAt));
    return results.take(count).toList();
  }

  // Tüm sonuçları sil
  Future<void> clearAllResults() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_examResultsKey);
  }

  // Konu bazlı genel performans hesapla
  Future<Map<String, double>> getTopicAveragePerformance() async {
    final results = await getAllExamResults();
    if (results.isEmpty) return {};

    Map<String, List<double>> topicScores = {};

    for (var result in results) {
      result.topicPerformances.forEach((topic, performance) {
        if (!topicScores.containsKey(topic)) {
          topicScores[topic] = [];
        }
        topicScores[topic]!.add(performance.successRate);
      });
    }

    Map<String, double> averages = {};
    topicScores.forEach((topic, scores) {
      averages[topic] = scores.reduce((a, b) => a + b) / scores.length;
    });

    return averages;
  }

  // En çok yanlış yapılan konuları getir
  Future<List<String>> getWeakestTopics({int limit = 5}) async {
    final averages = await getTopicAveragePerformance();
    if (averages.isEmpty) return [];

    var sortedTopics = averages.entries.toList()
      ..sort((a, b) => a.value.compareTo(b.value));

    return sortedTopics.take(limit).map((e) => e.key).toList();
  }

  // İlerleme istatistikleri
  Future<Map<String, dynamic>> getProgressStats() async {
    final results = await getAllExamResults();
    if (results.isEmpty) {
      return {
        'totalExams': 0,
        'averageNet': 0.0,
        'totalQuestions': 0,
        'improvementRate': 0.0,
      };
    }

    final totalExams = results.length;
    final averageNet = results
        .map((r) => r.netScore)
        .reduce((a, b) => a + b) / totalExams;
    final totalQuestions = results
        .map((r) => r.correctCount + r.wrongCount + r.emptyCount)
        .reduce((a, b) => a + b);

    // İlerleme oranı (son 5 sınav vs önceki 5 sınav)
    double improvementRate = 0.0;
    if (results.length >= 10) {
      results.sort((a, b) => b.completedAt.compareTo(a.completedAt));
      final recent5 = results.take(5).map((r) => r.netScore).reduce((a, b) => a + b) / 5;
      final previous5 = results.skip(5).take(5).map((r) => r.netScore).reduce((a, b) => a + b) / 5;
      improvementRate = previous5 > 0 ? ((recent5 - previous5) / previous5) * 100 : 0;
    }

    return {
      'totalExams': totalExams,
      'averageNet': averageNet,
      'totalQuestions': totalQuestions,
      'improvementRate': improvementRate,
    };
  }
}
