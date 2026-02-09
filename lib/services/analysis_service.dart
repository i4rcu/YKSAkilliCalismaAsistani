import '../models/exam.dart';
import '../models/exam_result.dart';

class AnalysisService {
  // Sınav sonucunu analiz et
  ExamResult analyzeExam(Exam exam, Map<String, int?> userAnswers) {
    int correct = 0;
    int wrong = 0;
    int empty = 0;

    // Konu bazlı performans için veri yapısı
    Map<String, _TopicStats> topicStats = {};

    for (var question in exam.questions) {
      final userAnswer = userAnswers[question.id];
      
      // Konu istatistiklerini başlat
      if (!topicStats.containsKey(question.topic)) {
        topicStats[question.topic] = _TopicStats();
      }

      if (userAnswer == null) {
        empty++;
        topicStats[question.topic]!.empty++;
      } else if (userAnswer == question.correctAnswer) {
        correct++;
        topicStats[question.topic]!.correct++;
      } else {
        wrong++;
        topicStats[question.topic]!.wrong++;
      }

      topicStats[question.topic]!.total++;
    }

    // Net hesapla (Doğru - Yanlış/4)
    double net = correct - (wrong / 4.0);

    // Konu performanslarını oluştur
    Map<String, TopicPerformance> topicPerformances = {};
    topicStats.forEach((topic, stats) {
      double successRate = stats.total > 0 
          ? (stats.correct / stats.total) * 100 
          : 0;
      
      topicPerformances[topic] = TopicPerformance(
        topic: topic,
        totalQuestions: stats.total,
        correctAnswers: stats.correct,
        wrongAnswers: stats.wrong,
        emptyAnswers: stats.empty,
        successRate: successRate,
      );
    });

    return ExamResult(
      id: 'result_${DateTime.now().millisecondsSinceEpoch}',
      examId: exam.id,
      completedAt: DateTime.now(),
      answers: userAnswers,
      correctCount: correct,
      wrongCount: wrong,
      emptyCount: empty,
      netScore: net,
      topicPerformances: topicPerformances,
    );
  }

  // Eksik konuları belirle (başarı oranı %60'ın altında olanlar)
  List<String> getWeakTopics(ExamResult result) {
    List<String> weakTopics = [];
    
    result.topicPerformances.forEach((topic, performance) {
      if (performance.successRate < 60.0) {
        weakTopics.add(topic);
      }
    });

    return weakTopics;
  }

  // En çok yanlış yapılan konuları sırala
  List<TopicPerformance> getTopicsOrderedByWeakness(ExamResult result) {
    var performances = result.topicPerformances.values.toList();
    performances.sort((a, b) => a.successRate.compareTo(b.successRate));
    return performances;
  }

  // AI için analiz raporu oluştur
  String generateAnalysisReport(ExamResult result) {
    StringBuffer report = StringBuffer();
    
    report.writeln('=== SINAV ANALİZ RAPORU ===');
    report.writeln('Toplam Soru: ${result.correctCount + result.wrongCount + result.emptyCount}');
    report.writeln('Doğru: ${result.correctCount}');
    report.writeln('Yanlış: ${result.wrongCount}');
    report.writeln('Boş: ${result.emptyCount}');
    report.writeln('Net: ${result.netScore.toStringAsFixed(2)}');
    report.writeln('');
    report.writeln('=== KONU BAZLI PERFORMANS ===');
    
    var orderedTopics = getTopicsOrderedByWeakness(result);
    for (var topic in orderedTopics) {
      report.writeln('${topic.topic}:');
      report.writeln('  Toplam: ${topic.totalQuestions}');
      report.writeln('  Doğru: ${topic.correctAnswers}');
      report.writeln('  Yanlış: ${topic.wrongAnswers}');
      report.writeln('  Boş: ${topic.emptyAnswers}');
      report.writeln('  Başarı: %${topic.successRate.toStringAsFixed(1)}');
      report.writeln('');
    }

    var weakTopics = getWeakTopics(result);
    if (weakTopics.isNotEmpty) {
      report.writeln('=== EKSİK KONULAR ===');
      for (var topic in weakTopics) {
        report.writeln('- $topic');
      }
    }

    return report.toString();
  }
}

// İç kullanım için yardımcı sınıf
class _TopicStats {
  int total = 0;
  int correct = 0;
  int wrong = 0;
  int empty = 0;
}
