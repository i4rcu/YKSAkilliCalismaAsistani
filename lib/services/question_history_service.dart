import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

/// Öğrencinin çözdüğü soruları takip eder
/// Aynı soru 2 kez gösterilmez
class QuestionHistoryService {
  static const String _historyKey = 'solved_question_ids';
  
  /// Çözülen soru ID'sini kaydet
  Future<void> markQuestionAsSolved(String questionId) async {
    final prefs = await SharedPreferences.getInstance();
    final solvedIds = await getSolvedQuestionIds();
    
    if (!solvedIds.contains(questionId)) {
      solvedIds.add(questionId);
      await prefs.setString(_historyKey, jsonEncode(solvedIds));
      print('✅ Soru geçmişe eklendi: $questionId');
    }
  }
  
  /// Birden fazla soruyu çözüldü olarak işaretle
  Future<void> markQuestionsAsSolved(List<String> questionIds) async {
    final prefs = await SharedPreferences.getInstance();
    final solvedIds = await getSolvedQuestionIds();
    
    int newCount = 0;
    for (var id in questionIds) {
      if (!solvedIds.contains(id)) {
        solvedIds.add(id);
        newCount++;
      }
    }
    
    if (newCount > 0) {
      await prefs.setString(_historyKey, jsonEncode(solvedIds));
      print('✅ $newCount yeni soru geçmişe eklendi');
    }
  }
  
  /// Çözülen soru ID'lerini getir
  Future<List<String>> getSolvedQuestionIds() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonString = prefs.getString(_historyKey);
    
    if (jsonString != null) {
      try {
        final List<dynamic> decoded = jsonDecode(jsonString);
        return decoded.map((id) => id.toString()).toList();
      } catch (e) {
        print('⚠️ Geçmiş yükleme hatası: $e');
        return [];
      }
    }
    
    return [];
  }
  
  /// Bu soru daha önce çözüldü mü?
  Future<bool> isQuestionSolved(String questionId) async {
    final solvedIds = await getSolvedQuestionIds();
    return solvedIds.contains(questionId);
  }
  
  /// Toplam kaç soru çözüldü?
  Future<int> getTotalSolvedCount() async {
    final solvedIds = await getSolvedQuestionIds();
    return solvedIds.length;
  }
  
  /// Konuya göre çözülen soru sayısı
  Future<int> getSolvedCountForTopic(String topic) async {
    final solvedIds = await getSolvedQuestionIds();
    // Konu bilgisi ID'de yok, tüm çözülenleri sayıyoruz
    // Gelecekte Question nesnelerini kaydedersek konu filtrelemesi yapabiliriz
    return solvedIds.where((id) => id.contains(topic.toLowerCase())).length;
  }
  
  /// Geçmişi temizle (test için veya yeni başlangıç)
  Future<void> clearHistory() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_historyKey);
    print('🗑️ Soru geçmişi temizlendi');
  }
  
  /// Son 30 gün içinde çözülen soruları getir
  /// (Şu an sadece ID bazlı, ileride tarih eklenebilir)
  Future<List<String>> getRecentlySolvedIds({int days = 30}) async {
    // Şimdilik tüm geçmişi döndürüyoruz
    // İleride timestamp eklenirse filtreleme yapılabilir
    return await getSolvedQuestionIds();
  }
  
  /// İstatistikler
  Future<Map<String, dynamic>> getStatistics() async {
    final solvedIds = await getSolvedQuestionIds();
    
    return {
      'total_solved': solvedIds.length,
      'unique_questions': solvedIds.toSet().length,
      'has_history': solvedIds.isNotEmpty,
    };
  }
}
