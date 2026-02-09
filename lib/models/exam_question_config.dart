import 'exam_type.dart';

/// Configuration for question counts per subject for each exam type
class ExamQuestionConfig {
  /// Get question count for a specific subject in an exam section
  static int getQuestionCount(ExamSection examSection, String subjectId) {
    if (examSection.examType == ExamType.tyt) {
      return _tytQuestionCounts[subjectId] ?? 0;
    } else {
      // AYT
      switch (examSection.aytType) {
        case AYTType.sayisal:
          return _aytSayisalQuestionCounts[subjectId] ?? 0;
        case AYTType.sozel:
          return _aytSozelQuestionCounts[subjectId] ?? 0;
        case AYTType.esitAgirlik:
          return _aytEsitAgirlikQuestionCounts[subjectId] ?? 0;
        case null:
          return 0;
      }
    }
  }

  /// Get all question counts for an exam section
  static Map<String, int> getAllQuestionCounts(ExamSection examSection) {
    if (examSection.examType == ExamType.tyt) {
      return Map.from(_tytQuestionCounts);
    } else {
      switch (examSection.aytType) {
        case AYTType.sayisal:
          return Map.from(_aytSayisalQuestionCounts);
        case AYTType.sozel:
          return Map.from(_aytSozelQuestionCounts);
        case AYTType.esitAgirlik:
          return Map.from(_aytEsitAgirlikQuestionCounts);
        case null:
          return {};
      }
    }
  }

  /// Get total question count for an exam section
  static int getTotalQuestionCount(ExamSection examSection) {
    final counts = getAllQuestionCounts(examSection);
    return counts.values.fold(0, (sum, count) => sum + count);
  }

  // TYT Question Counts
  static const Map<String, int> _tytQuestionCounts = {
    'tur': 40, // Türkçe
    'mat': 30, // Matematik
    'geo': 10, // Geometri (combined with Matematik to make 40)
    'tar': 5,  // Tarih
    'cog': 5,  // Coğrafya
    'din': 5,  // Din Kültürü
    'fel': 5,  // Felsefe
    'fiz': 7,  // Fizik
    'kim': 7,  // Kimya
    'biy': 6,  // Biyoloji
  };

  // AYT Sayısal Question Counts
  static const Map<String, int> _aytSayisalQuestionCounts = {
    'fiz': 14, // Fizik
    'kim': 13, // Kimya
    'biy': 13, // Biyoloji
    'mat': 30, // Matematik
    'geo': 10, // Geometri (combined with Matematik to make 40)
  };

  // AYT Sözel Question Counts
  static const Map<String, int> _aytSozelQuestionCounts = {
    'ede': 24, // Edebiyat
    'tar': 21, // Tarih
    'cog': 17, // Coğrafya
    'fel': 12, // Felsefe
    'din': 6,  // Din Kültürü
  };

  // AYT Eşit Ağırlık Question Counts
  static const Map<String, int> _aytEsitAgirlikQuestionCounts = {
    'ede': 24, // Edebiyat
    'tar': 10, // Tarih
    'cog': 6,  // Coğrafya
    'mat': 30, // Matematik
    'geo': 10, // Geometri (combined with Matematik to make 40)
  };
}
