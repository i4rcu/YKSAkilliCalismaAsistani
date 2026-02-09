import 'package:http/http.dart' as http;
import 'dart:convert';
import '../models/question.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'question_history_service.dart';
import 'github_question_service.dart';
import 'photo_question_service.dart';

class AIQuestionService {
  final QuestionHistoryService _historyService = QuestionHistoryService();
  late final GitHubQuestionService _githubQuestionService;
  late final PhotoQuestionService _photoQuestionService;

  static const String _ollamaUrl = 'http://localhost:11434/api/generate';
  static const String _ollamaModel = 'deepseek-v3.1:671b-cloud';
  
  AIQuestionService({
    GitHubQuestionService? githubQuestionService,
    PhotoQuestionService? photoQuestionService,
  }) {
    _githubQuestionService = githubQuestionService ?? GitHubQuestionService();
    _photoQuestionService = photoQuestionService ?? PhotoQuestionService();
  }
  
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

  // AI'dan yeni sorular üret ve bankaya ekle
  Future<List<Question>> generateQuestionsForTopic(
    String topic,
    String subjectId,
    int count,
    {int difficulty = 3}
  ) async {
    List<Question> generatedQuestions = [];

    try {
      final prompt = '''
YKS sınavı için "$topic" konusundan $count adet çoktan seçmeli soru oluştur.

Zorluk seviyesi: $difficulty/5
Her soru için:
1. Soru metni (açık ve net)
2. 5 şık (A, B, C, D, E)
3. Doğru cevap (0-4 arası index)
4. Detaylı açıklama

JSON formatında döndür:
[
  {
    "questionText": "Soru metni",
    "options": ["Şık A", "Şık B", "Şık C", "Şık D", "Şık E"],
    "correctAnswer": 2,
    "explanation": "Detaylı açıklama"
  }
]

Sadece JSON array döndür, başka metin ekleme.
''';

      final responseText = await _getAIResponse(
        prompt,
        'Sen YKS sınavı için soru üreten bir asistansın. Sadece JSON formatında cevap ver.',
      );

      // JSON çıkar
      final jsonStart = responseText.indexOf('[');
      final jsonEnd = responseText.lastIndexOf(']') + 1;
      
      if (jsonStart != -1 && jsonEnd > jsonStart) {
        final jsonText = responseText.substring(jsonStart, jsonEnd);
        final List<dynamic> jsonData = jsonDecode(jsonText);

        for (int i = 0; i < jsonData.length && i < count; i++) {
          final item = jsonData[i];
          final question = Question(
            id: 'ai_${DateTime.now().millisecondsSinceEpoch}_$i',
            subjectId: subjectId,
            topic: topic,
            questionText: item['questionText'] ?? 'Soru',
            options: List<String>.from(item['options'] ?? ['A', 'B', 'C', 'D', 'E']),
            correctAnswer: item['correctAnswer'] ?? 0,
            explanation: item['explanation'] ?? 'Açıklama yok',
            difficulty: difficulty,
          );
          generatedQuestions.add(question);
        }

        // Oluşturulan soruları bankaya kaydet
        await _saveQuestionsToBank(topic, generatedQuestions);
      }
    } catch (e) {
      print('AI soru üretme hatası: $e');
    }

    return generatedQuestions;
  }

  // Soruları local bankaya kaydet
  Future<void> _saveQuestionsToBank(String topic, List<Question> questions) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = 'ai_questions_$topic';
      
      // Mevcut soruları al
      final existingJson = prefs.getString(key);
      List<Question> allQuestions = [];
      
      if (existingJson != null) {
        final List<dynamic> existingData = jsonDecode(existingJson);
        allQuestions = existingData.map((q) => Question.fromJson(q)).toList();
      }
      
      // Yeni soruları ekle
      allQuestions.addAll(questions);
      
      // Kaydet
      final jsonString = jsonEncode(allQuestions.map((q) => q.toJson()).toList());
      await prefs.setString(key, jsonString);
      
      print('✅ $topic için ${questions.length} yeni soru bankaya eklendi');
    } catch (e) {
      print('Soru kaydetme hatası: $e');
    }
  }

  // Bankadan kaydedilmiş AI sorularını getir
  Future<List<Question>> getStoredAIQuestions(String topic) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = 'ai_questions_$topic';
      final jsonString = prefs.getString(key);
      
      if (jsonString != null) {
        final List<dynamic> jsonData = jsonDecode(jsonString);
        return jsonData.map((q) => Question.fromJson(q)).toList();
      }
    } catch (e) {
      print('Kaydedilmiş soru yükleme hatası: $e');
    }
    return [];
  }

  // YENİ HİBRİT SORU ÜRETİMİ: 
  // %100 AI (tamamen yapay zeka üretimi)
  // + Çözülmüş soruları filtrele (aynı soru 2 kez çıkmasın)
  Future<List<Question>> generateHybridQuestions(
    String topic,
    String subjectId,
    int totalCount,
    {int? targetDifficulty}
  ) async {
    final List<Question> collected = [];
    final photoIds = <String>{};
    final githubIds = <String>{};
    final aiIds = <String>{};

    final solvedIds = await _historyService.getSolvedQuestionIds();
    final solvedSet = solvedIds.toSet();
    print('🔍 ${solvedIds.length} çözülmüş soru filtrelenecek');

    final double photoRatio = _photoRatioForSubject(subjectId);
    final int desiredPhotoCount = ((totalCount * photoRatio).round()).clamp(0, totalCount);

    if (desiredPhotoCount > 0) {
      final photoQuestions = await _photoQuestionService.getRandomPhotoQuestions(
        subjectId: subjectId,
        count: desiredPhotoCount,
        excludeIds: solvedSet,
      );

      if (photoQuestions.isNotEmpty) {
        collected.addAll(photoQuestions);
        photoIds.addAll(photoQuestions.map((q) => q.id));
        solvedSet.addAll(photoQuestions.map((q) => q.id));
        print('🖼️ Fotoğraflı ${photoQuestions.length} soru eklendi ($subjectId)');
      }
    }

    int remainingCount = totalCount - collected.length;

    if (remainingCount > 0) {
      final githubQuestions = await _getGithubQuestions(
        topic: topic,
        count: remainingCount,
        targetDifficulty: targetDifficulty,
        excludeIds: solvedSet,
      );

      if (githubQuestions.isNotEmpty) {
        collected.addAll(githubQuestions);
        githubIds.addAll(githubQuestions.map((q) => q.id));
        solvedSet.addAll(githubQuestions.map((q) => q.id));
        print('📥 GitHub\'dan ${githubQuestions.length} soru eklendi');
      }

      remainingCount = totalCount - collected.length;
    }

    if (remainingCount > 0) {
      print('🤖 GitHub soruları yetersiz kaldı, AI üretimi devreye giriyor: $remainingCount adet eksik');
      final aiQuestions = await generateQuestionsForTopic(
        topic,
        subjectId,
        remainingCount,
        difficulty: targetDifficulty ?? 3,
      );

      if (aiQuestions.isNotEmpty) {
        collected.addAll(aiQuestions);
        aiIds.addAll(aiQuestions.map((q) => q.id));
        print('✅ ${aiQuestions.length} AI sorusu oluşturuldu');
      }
    }

    final uniqueQuestions = <String, Question>{};
    for (final question in collected) {
      uniqueQuestions.putIfAbsent(question.id, () => question);
    }

    final allQuestions = uniqueQuestions.values.toList();
    allQuestions.shuffle();

    final limited = allQuestions.take(totalCount).toList();

    final photoCount = limited.where((q) => photoIds.contains(q.id)).length;
    final githubCount = limited.where((q) => githubIds.contains(q.id)).length;
    final aiCount = limited.where((q) => aiIds.contains(q.id)).length;

    print('📊 Toplam ${limited.length} soru hazırlandı ($topic)');
    print('   ├─ Fotoğraflı: $photoCount');
    print('   ├─ GitHub: $githubCount');
    print('   └─ AI: $aiCount');
    print('   └─ ${solvedIds.length} çözülmüş soru filtrelendi');

    return limited;
  }

  double _photoRatioForSubject(String subjectId) {
    switch (subjectId) {
      // %70 foto + %30 GitHub
      case 'mat':
      case 'tur':
      case 'fiz':
      case 'kim':
      case 'biy':
        return 0.70;
      // %100 foto
      case 'cog':
      case 'fel':
      case 'tar':
        return 1.0;
      default:
        return 1.0;
    }
  }

  Future<List<Question>> _getGithubQuestions({
    required String topic,
    required int count,
    int? targetDifficulty,
    required Set<String> excludeIds,
  }) async {
    if (count <= 0) {
      return [];
    }

    final int requestCount = ((count * 3).clamp(count, count + 20)).toInt();
    final githubBatch = await _githubQuestionService.getQuestionsForTopic(
      topic,
      requestCount,
      targetDifficulty: targetDifficulty,
    );

    final filtered = githubBatch
        .where((question) => !excludeIds.contains(question.id))
        .toList();

    if (filtered.length >= count) {
      return filtered.take(count).toList();
    }

    return filtered;
  }
  

  // Tüm AI sorularını temizle (test için)
  Future<void> clearAllAIQuestions() async {
    final prefs = await SharedPreferences.getInstance();
    final keys = prefs.getKeys().where((key) => key.startsWith('ai_questions_'));
    for (var key in keys) {
      await prefs.remove(key);
    }
    print('Tüm AI soruları temizlendi');
  }

  // Konu başına kaç AI sorusu var?
  Future<Map<String, int>> getAIQuestionStats() async {
    final prefs = await SharedPreferences.getInstance();
    final keys = prefs.getKeys().where((key) => key.startsWith('ai_questions_'));
    
    Map<String, int> stats = {};
    for (var key in keys) {
      final topic = key.replaceFirst('ai_questions_', '');
      final jsonString = prefs.getString(key);
      if (jsonString != null) {
        final List<dynamic> data = jsonDecode(jsonString);
        stats[topic] = data.length;
      }
    }
    return stats;
  }
}
