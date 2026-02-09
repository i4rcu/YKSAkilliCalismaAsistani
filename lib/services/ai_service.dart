import 'package:http/http.dart' as http;
import 'dart:convert';
import '../models/exam_result.dart';

class AIService {
  static const String _ollamaUrl = 'http://localhost:11434/api/generate';
  static const String _ollamaModel = 'deepseek-v3.1:671b-cloud';

  // AI'dan yanıt al (DeepSeek via Ollama)
  Future<String> _getAIResponse(String prompt, String systemPrompt) async {
    try {
      final response = await http.post(
        Uri.parse(_ollamaUrl),
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'model': _ollamaModel,
          'prompt': '$systemPrompt\n\n$prompt',
          'stream': false,
          'options': {
            'temperature': 0.7,
          },
        }),
      );
      
      if (response.statusCode == 200) {
        final decoded = jsonDecode(utf8.decode(response.bodyBytes));
        if (decoded is Map && decoded['response'] is String) {
          return (decoded['response'] as String);
        }
        throw Exception('Beklenmeyen AI yanıt formatı.');
      } else {
        final errorBody = utf8.decode(response.bodyBytes);
        throw Exception('AI hatası: ${response.statusCode} - $errorBody');
      }
    } catch (e) {
      print('❌ AI hatası: $e');
      throw Exception('AI servisi kullanılamıyor: $e');
    }
  }



  // Eksik konulara göre deneme sınavı oluştur (AI destekli)
  Future<Map<String, int>> generateCustomExamPlan(
    List<String> weakTopics,
    int totalQuestions,
  ) async {
    Map<String, int> examPlan = {};
    
    if (weakTopics.isEmpty) {
      return examPlan;
    }

    try {
      // AI'dan akıllı dağılım önerisi al
      final prompt = '''
    YKS sınavına hazırlanan bir öğrencinin eksik dersleri: ${weakTopics.join(', ')}
Toplam soru sayısı: $totalQuestions

    Bu derslerden her birine kaç soru ayrılmalı?
Öğrencinin gelişimi için optimal dağılımı JSON formatında ver.
Örnek format: {"Kümeler": 10, "Fonksiyonlar": 15, ...}
Sadece JSON yanıtı ver, açıklama ekleme.
''';

      final responseText = await _getAIResponse(
        prompt,
        'Sen YKS sınav planlaması yapan bir asistansın. Sadece JSON formatında yanıt ver.',
      );
      
      // JSON parse et (basitleştirilmiş)
      if (responseText.contains('{') && responseText.contains('}')) {
        // Manuel parsing (gerçek uygulamada daha gelişmiş olmalı)
        for (var topic in weakTopics) {
          final regex = RegExp('"$topic"\\s*:\\s*(\\d+)');
          final match = regex.firstMatch(responseText);
          if (match != null) {
            examPlan[topic] = int.parse(match.group(1)!);
          }
        }
      }
    } catch (e) {
      print('AI hatası, varsayılan dağılıma geçiliyor: $e');
    }

    // AI başarısız olursa veya eksik konu varsa, düzgün dağılım yap
    if (examPlan.isEmpty || examPlan.values.reduce((a, b) => a + b) != totalQuestions) {
      examPlan = _fallbackDistribution(weakTopics, totalQuestions);
    }

    return examPlan;
  }

  // Yedek dağılım algoritması
  Map<String, int> _fallbackDistribution(List<String> subjects, int total) {
    Map<String, int> distribution = {};
    int questionsPerSubject = total ~/ subjects.length;
    int remainder = total % subjects.length;

    for (int i = 0; i < subjects.length; i++) {
      distribution[subjects[i]] = questionsPerSubject + (i < remainder ? 1 : 0);
    }

    return distribution;
  }

  // Öğrenciye özel çalışma önerileri oluştur (AI destekli)
  Future<List<String>> generateStudyRecommendations(
    ExamResult result,
  ) async {
    List<String> recommendations = [];
    
    try {
      final weakTopicsText = result.topicPerformances.values
          .where((p) => p.successRate < 60)
          .map((p) => '${p.topic} (${p.successRate.toStringAsFixed(0)}% başarı)')
          .join(', ');

      final prompt = '''
Bir YKS öğrencisinin sınav analizi:
- Net: ${result.netScore.toStringAsFixed(2)}
- Doğru: ${result.correctCount}, Yanlış: ${result.wrongCount}, Boş: ${result.emptyCount}
- Eksik konular: $weakTopicsText

Bu öğrenciye 5 somut çalışma önerisi ver. Her öneri kısa ve uygulanabilir olsun.
Sadece madde madde önerileri ver, giriş ve sonuç yazma.
''';

      final responseText = await _getAIResponse(
        prompt,
        'Sen YKS öğrencilerine çalışma önerileri veren bir rehbersin.',
      );
      
      // Satır satır ayır
      final lines = responseText.split('\n')
          .where((line) => line.trim().isNotEmpty)
          .where((line) => 
              line.contains('•') || 
              line.contains('-') || 
              line.contains('*') ||
              RegExp(r'^\d+\.').hasMatch(line.trim()))
          .toList();

      recommendations = lines.take(5).map((line) {
        return line
            .replaceAll(RegExp(r'^[\d\.\-\*•]\s*'), '')
            .trim();
      }).toList();

    } catch (e) {
      print('AI hatası, varsayılan önerilere geçiliyor: $e');
      recommendations = _getFallbackRecommendations(result);
    }

    if (recommendations.isEmpty) {
      recommendations = _getFallbackRecommendations(result);
    }

    return recommendations;
  }

  List<String> _getFallbackRecommendations(ExamResult result) {
    return [
      'Eksik konularda her gün düzenli çalışma yapın',
      'Her konudan günde en az 10 soru çözün',
      'Yanlış yaptığınız soruları not alıp tekrar edin',
      'Konu anlatımı videolarını izleyin',
      'Düzenli deneme sınavları çözmeye devam edin',
    ];
  }

  // Soru açıklaması oluştur (AI destekli)
  Future<String> generateQuestionExplanation(
    String questionText,
    String topic,
    int correctAnswer,
  ) async {
    try {
      final prompt = '''
YKS sorusu:
Soru: $questionText
Konu: $topic
Doğru cevap: ${String.fromCharCode(65 + correctAnswer)}

Bu sorunun detaylı çözümünü adım adım açıkla. Öğrencilerin anlayabileceği şekilde yaz.
''';

      return await _getAIResponse(
        prompt,
        'Sen YKS sorularını açıklayan bir öğretmensin.',
      );
    } catch (e) {
      return 'AI açıklaması şu an oluşturulamıyor. Lütfen daha sonra tekrar deneyin.';
    }
  }

  // Öğrenci performansına göre zorluk seviyesi öner
  int suggestDifficultyLevel(double averageSuccessRate) {
    if (averageSuccessRate >= 80) {
      return 4; // Zor sorular
    } else if (averageSuccessRate >= 60) {
      return 3; // Orta zorluk
    } else if (averageSuccessRate >= 40) {
      return 2; // Kolay-orta
    } else {
      return 1; // Kolay sorular
    }
  }

  // Genel performans analizi
  Future<String> generatePerformanceAnalysis(List<ExamResult> recentResults) async {
    if (recentResults.isEmpty) {
      return 'Henüz yeterli sınav verisi yok.';
    }

    try {
      final stats = recentResults.map((r) => 
        'Net: ${r.netScore.toStringAsFixed(2)}, D:${r.correctCount}, Y:${r.wrongCount}'
      ).join('\n');

      final prompt = '''
Bir öğrencinin son ${recentResults.length} sınav sonucu:
$stats

Bu sonuçlara göre öğrencinin genel durumunu 2-3 cümlede değerlendir ve motivasyon ver.
''';

      return await _getAIResponse(
        prompt,
        'Sen YKS öğrencilerinin performansını analiz eden bir rehbersin.',
      );
    } catch (e) {
      return 'Çalışmalarınıza devam edin, ilerleme kaydediyorsunuz!';
    }
  }
}
