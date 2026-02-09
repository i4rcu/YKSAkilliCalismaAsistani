enum ExamType {
  tyt,
  ayt;

  String get displayName {
    switch (this) {
      case ExamType.tyt:
        return 'TYT (Temel Yeterlilik Testi)';
      case ExamType.ayt:
        return 'AYT (Alan Yeterlilik Testi)';
    }
  }

  String get shortName {
    switch (this) {
      case ExamType.tyt:
        return 'TYT';
      case ExamType.ayt:
        return 'AYT';
    }
  }
}

enum AYTType {
  sayisal,
  sozel,
  esitAgirlik;

  String get displayName {
    switch (this) {
      case AYTType.sayisal:
        return 'Sayısal';
      case AYTType.sozel:
        return 'Sözel';
      case AYTType.esitAgirlik:
        return 'Eşit Ağırlık';
    }
  }

  String get description {
    switch (this) {
      case AYTType.sayisal:
        return 'Matematik, Fizik, Kimya, Biyoloji';
      case AYTType.sozel:
        return 'Tarih, Coğrafya, Edebiyat, Felsefe';
      case AYTType.esitAgirlik:
        return 'Matematik, Edebiyat, Tarih, Coğrafya';
    }
  }

  /// Folder name for GitHub storage
  String get value {
    switch (this) {
      case AYTType.sayisal:
        return 'Say';
      case AYTType.sozel:
        return 'Soz';
      case AYTType.esitAgirlik:
        return 'Es';
    }
  }
}

enum DifficultyLevel {
  easy,
  medium,
  hard;

  String get displayName {
    switch (this) {
      case DifficultyLevel.easy:
        return 'Kolay';
      case DifficultyLevel.medium:
        return 'Orta';
      case DifficultyLevel.hard:
        return 'Zor';
    }
  }

  String get description {
    switch (this) {
      case DifficultyLevel.easy:
        return 'Temel seviye sorular';
      case DifficultyLevel.medium:
        return 'Orta seviye sorular';
      case DifficultyLevel.hard:
        return 'İleri seviye sorular';
    }
  }

  int get difficultyValue {
    switch (this) {
      case DifficultyLevel.easy:
        return 1;
      case DifficultyLevel.medium:
        return 2;
      case DifficultyLevel.hard:
        return 3;
    }
  }
}

class ExamSection {
  final ExamType examType;
  final AYTType? aytType;
  final DifficultyLevel difficultyLevel;

  ExamSection({
    required this.examType,
    this.aytType,
    this.difficultyLevel = DifficultyLevel.medium,
  });

  String get displayName {
    if (examType == ExamType.tyt) {
      return examType.displayName;
    } else {
      return '${examType.shortName} - ${aytType?.displayName ?? ''}';
    }
  }

  String get description {
    if (examType == ExamType.tyt) {
      return 'Türkçe, Matematik, Fen, Sosyal';
    } else {
      return aytType?.description ?? '';
    }
  }

  Map<String, dynamic> toJson() {
    return {
      'examType': examType.name,
      'aytType': aytType?.name,
      'difficultyLevel': difficultyLevel.name,
    };
  }

  factory ExamSection.fromJson(Map<String, dynamic> json) {
    return ExamSection(
      examType: ExamType.values.firstWhere((e) => e.name == json['examType']),
      aytType: json['aytType'] != null
          ? AYTType.values.firstWhere((e) => e.name == json['aytType'])
          : null,
      difficultyLevel: json['difficultyLevel'] != null
          ? DifficultyLevel.values.firstWhere((e) => e.name == json['difficultyLevel'])
          : DifficultyLevel.medium,
    );
  }
}
