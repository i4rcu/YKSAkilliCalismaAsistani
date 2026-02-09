import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/question.dart';
import '../models/exam_type.dart';
import '../utils/api_keys.dart';

/// GitHub tabanlı soru paylaşım servisi
/// Tüm AI soruları GitHub repo'da JSON formatında saklanır
/// Avantajlar: Ücretsiz, basit, versiyon kontrolü, herkese açık
class GitHubQuestionService {
  // GitHub repo ayarları
  static const String repoOwner = 'i4rcu';
  static const String repoName = 'Questions';
  static const String branch = 'main';
  
  // GitHub raw content URL
  static String get baseUrl => 
      'https://raw.githubusercontent.com/$repoOwner/$repoName/$branch';
  
  // GitHub API URL
  static String get apiUrl => 
      'https://api.github.com/repos/$repoOwner/$repoName/contents';
  
  /// Anahtara göre soruları indir.
  /// Yeni format: Tüm olası yollardan soruları topla
  /// Örnek: Questions/TYT/Easy/Geometri.json, Questions/AYT/Say/Orta/Geometri.json
  Future<List<Question>> getQuestionsForTopic(
    String topic,
    int count,
    {int? targetDifficulty}
  ) async {
    try {
      // Tüm olası dosya yollarını oluştur
      final possiblePaths = _generateAllPossiblePaths(topic);
      
      print('📥 $topic için ${possiblePaths.length} farklı yoldan aranıyor...');
      
      List<Question> allQuestions = [];
      
      // Her yolu dene ve soruları topla
      for (final path in possiblePaths) {
        try {
          final url = '$baseUrl/$path';
          final response = await http.get(Uri.parse(url));
          
          if (response.statusCode == 200) {
            final List<dynamic> jsonData = jsonDecode(utf8.decode(response.bodyBytes));
            final questions = jsonData
                .map((q) => Question.fromJson(q))
                .toList();
            
            allQuestions.addAll(questions);
            print('  ✅ $path → ${questions.length} soru');
          }
        } catch (e) {
          // Sessizce atla, dosya yoksa devam et
          continue;
        }
      }
      
      if (allQuestions.isEmpty) {
        print('ℹ️ GitHub\'da $topic için hiç soru bulunamadı');
        return [];
      }
      
      // Zorluk filtresi
      if (targetDifficulty != null) {
        allQuestions = allQuestions
            .where((q) => q.difficulty == targetDifficulty)
            .toList();
      }
      
      // Karıştır ve istenen sayı kadar döndür
      allQuestions.shuffle();
      final result = allQuestions.take(count).toList();
      
      print('✅ Toplam ${allQuestions.length} soru bulundu, ${result.length} soru seçildi ($topic)');
      return result;
    } catch (e) {
      print('❌ GitHub download hatası: $e');
      return [];
    }
  }

  /// Exam tipine (TYT/AYT + AYT alanı) ve zorluğa göre soruları indir.
  /// Bu, Hybrid "Deneme" oluştururken doğru klasörden soru çekmek için kullanılır.
  Future<List<Question>> getQuestionsForExamSection(
    ExamSection examSection,
    String subjectId,
    int count,
  ) async {
    try {
      final subjectName = _getSubjectName(subjectId);
      final difficultyFolder = examSection.difficultyLevel.displayName; // Kolay/Orta/Zor

      final List<String> possiblePaths = [];
      if (examSection.examType == ExamType.tyt) {
        possiblePaths.add('TYT/$difficultyFolder/$subjectName.json');
      } else {
        final section = examSection.aytType?.value;
        if (section == null || section.isEmpty) {
          // If somehow missing, fall back to all AYT sections but still keep difficulty strict.
          possiblePaths.add('AYT/Say/$difficultyFolder/$subjectName.json');
          possiblePaths.add('AYT/Soz/$difficultyFolder/$subjectName.json');
          possiblePaths.add('AYT/Es/$difficultyFolder/$subjectName.json');
        } else {
          possiblePaths.add('AYT/$section/$difficultyFolder/$subjectName.json');
        }
      }

      print('📥 $subjectId için GitHub aranıyor (tip: ${examSection.displayName}, zorluk: $difficultyFolder)...');
      List<Question> allQuestions = [];

      for (final path in possiblePaths) {
        try {
          final url = '$baseUrl/$path';
          final response = await http.get(Uri.parse(url));
          if (response.statusCode == 200) {
            final List<dynamic> jsonData = jsonDecode(utf8.decode(response.bodyBytes));
            final questions = jsonData.map((q) => Question.fromJson(q)).toList();
            allQuestions.addAll(questions);
            print('  ✅ $path → ${questions.length} soru');
          } else {
            print('  ℹ️ $path → ${response.statusCode}');
          }
        } catch (_) {
          // ignore and continue
        }
      }

      if (allQuestions.isEmpty) {
        print('ℹ️ GitHub\'da $subjectId için (tip/zorluk eşleşen) soru bulunamadı');
        return [];
      }

      allQuestions.shuffle();
      final result = allQuestions.take(count).toList();
      print('✅ ${allQuestions.length} soru bulundu, ${result.length} seçildi ($subjectId)');
      return result;
    } catch (e) {
      print('❌ GitHub download hatası (examSection): $e');
      return [];
    }
  }
  
  /// Tüm olası dosya yollarını oluştur
  /// Örnek: TYT/Kolay/Matematik.json, AYT/Say/Orta/Matematik.json, etc.
  List<String> _generateAllPossiblePaths(String subjectId) {
    final List<String> paths = [];
    
    // Ders ID'den ders ismini al
    final subjectName = _getSubjectName(subjectId);
    
    // Zorluk seviyeleri (GitHub'da Türkçe kaydediliyor)
    final difficulties = ['Kolay', 'Orta', 'Zor'];
    
    // TYT yolları
    for (final diff in difficulties) {
      paths.add('TYT/$diff/$subjectName.json');
    }
    
    // AYT Sayısal yolları
    for (final diff in difficulties) {
      paths.add('AYT/Say/$diff/$subjectName.json');
    }
    
    // AYT Sözel yolları
    for (final diff in difficulties) {
      paths.add('AYT/Soz/$diff/$subjectName.json');
    }
    
    // AYT Eşit Ağırlık yolları
    for (final diff in difficulties) {
      paths.add('AYT/Es/$diff/$subjectName.json');
    }
    
    return paths;
  }
  
  /// Subject ID'den subject ismini al
  String _getSubjectName(String subjectId) {
    const subjectNames = {
      'mat': 'Matematik',
      'geo': 'Geometri',
      'tur': 'TÜRKÇE',
      'fiz': 'Fizik',
      'kim': 'Kimya',
      'biy': 'Biyoloji',
      'tar': 'TARİH',
      'cog': 'COĞRAFYA',
      'fel': 'FELSEFE',
      'din': 'DİN',
      'ede': 'Edebiyat',
      'man': 'Mantık',
      'psi': 'Psikoloji',
      'sos': 'Sosyoloji',
    };
    
    return subjectNames[subjectId] ?? subjectId.toUpperCase();
  }
  
  /// Yeni soruları JSON formatına çevir
  String exportQuestionsToJson(List<Question> questions) {
    final jsonList = questions.map((q) => q.toJson()).toList();
    return JsonEncoder.withIndent('  ').convert(jsonList);
  }
  
  /// OTOMATIK UPLOAD: Soruları GitHub'a yükle (mevcut sorularla birleştir)
  /// GitHub Personal Access Token gerektirir
  Future<bool> uploadQuestionsToGitHub(
    String topic,
    List<Question> newQuestions,
    {bool mergeWithExisting = true}
  ) async {
    if (ApiKeys.githubToken == 'YOUR_GITHUB_TOKEN_HERE') {
      print('⚠️ GitHub token ayarlanmamış! api_keys.dart dosyasını düzenleyin.');
      return false;
    }
    
    try {
      final filePath = 'questions/$topic.json';
      
      // Mevcut soruları al ve yeni sorularla birleştir
      List<Question> allQuestions = [];
      
      if (mergeWithExisting) {
        try {
          final existingQuestions = await getQuestionsForTopic(topic, 999999);
          allQuestions.addAll(existingQuestions);
          print('📥 Mevcut ${existingQuestions.length} soru bulundu');
        } catch (e) {
          print('📝 Mevcut soru bulunamadı, yeni dosya oluşturulacak');
        }
      }
      
      // Yeni soruları ekle (ID'lere göre duplikasyon kontrolü)
      final existingIds = allQuestions.map((q) => q.id).toSet();
      final uniqueNewQuestions = newQuestions.where((q) => !existingIds.contains(q.id)).toList();
      allQuestions.addAll(uniqueNewQuestions);
      
      print('📊 Toplam soru sayısı: ${allQuestions.length} (${uniqueNewQuestions.length} yeni eklendi)');
      
      final jsonContent = exportQuestionsToJson(allQuestions);
      final base64Content = base64Encode(utf8.encode(jsonContent));
      
      // Önce dosyanın var olup olmadığını kontrol et (SHA almak için)
      final checkUrl = 'https://api.github.com/repos/$repoOwner/$repoName/contents/$filePath';
      String? existingSha;
      
      final checkResponse = await http.get(
        Uri.parse(checkUrl),
        headers: {
          'Authorization': 'token ${ApiKeys.githubToken}',
          'Accept': 'application/vnd.github.v3+json',
        },
      );
      
      if (checkResponse.statusCode == 200) {
        final fileData = jsonDecode(checkResponse.body);
        existingSha = fileData['sha'];
        print('📝 Mevcut dosya bulundu, güncellenecek...');
      } else {
        print('📝 Yeni dosya oluşturulacak...');
      }
      
      // Dosyayı oluştur veya güncelle
      final uploadUrl = checkUrl;
      final uploadBody = {
        'message': 'AI tarafından üretilen $topic soruları eklendi (Toplam: ${allQuestions.length} soru)',
        'content': base64Content,
        'branch': branch,
      };
      
      if (existingSha != null) {
        uploadBody['sha'] = existingSha;
      }
      
      final uploadResponse = await http.put(
        Uri.parse(uploadUrl),
        headers: {
          'Authorization': 'token ${ApiKeys.githubToken}',
          'Accept': 'application/vnd.github.v3+json',
          'Content-Type': 'application/json',
        },
        body: jsonEncode(uploadBody),
      );
      
      if (uploadResponse.statusCode == 200 || uploadResponse.statusCode == 201) {
        final responseData = jsonDecode(uploadResponse.body);
        final htmlUrl = responseData['content']['html_url'];
        print('✅ GitHub\'a yüklendi: $htmlUrl');
        print('🎉 ${allQuestions.length} soru artık tüm kullanıcılar için mevcut!');
        return true;
      } else {
        print('❌ GitHub upload hatası: ${uploadResponse.statusCode}');
        print('Response: ${uploadResponse.body}');
        return false;
      }
    } catch (e) {
      print('❌ GitHub upload exception: $e');
      return false;
    }
  }
  
}
