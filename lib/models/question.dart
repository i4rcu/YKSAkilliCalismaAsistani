import 'dart:convert';
import 'dart:typed_data';

class Question {
  final String id;
  final String subjectId;
  final String topic; // Konu
  final String questionText;
  final List<String> options; // Şıklar (A, B, C, D, E)
  final int correctAnswer; // 0-4 arası (A=0, B=1, C=2, D=3, E=4)
  final String? explanation; // Çözüm açıklaması
  final int difficulty; // 1-5 arası zorluk seviyesi
  final String? imageBase64; // Base64 görsel verisi (varsa)
  Uint8List? _imageBytesCache;

  Question({
    required this.id,
    required this.subjectId,
    required this.topic,
    required this.questionText,
    required this.options,
    required this.correctAnswer,
    this.explanation,
    required this.difficulty,
    this.imageBase64,
  });

  Map<String, dynamic> toJson() {
    final data = {
      'id': id,
      'subjectId': subjectId,
      'topic': topic,
      'questionText': questionText,
      'options': options,
      'correctAnswer': correctAnswer,
      'explanation': explanation,
      'difficulty': difficulty,
    };
    if (imageBase64 != null && imageBase64!.isNotEmpty) {
      data['image'] = {
        'bytes': imageBase64,
      };
    }
    return data;
  }

  factory Question.fromJson(Map<String, dynamic> json) {
    final dynamic rawOptions = json['options'];
    List<String> parsedOptions;
    int parsedCorrect = 0;

    // Handle two formats:
    // 1. List of strings: ["text1", "text2", ...]
    // 2. List of objects: [{"text": "...", "isCorrect": true}, ...]
    if (rawOptions is List) {
      parsedOptions = [];
      for (int i = 0; i < rawOptions.length; i++) {
        final option = rawOptions[i];
        if (option is Map<String, dynamic>) {
          // Object format with text and isCorrect
          parsedOptions.add(option['text']?.toString() ?? '');
          if (option['isCorrect'] == true) {
            parsedCorrect = i;
          }
        } else {
          // String format
          parsedOptions.add(option.toString());
        }
      }
    } else {
      parsedOptions = ['A', 'B', 'C', 'D', 'E'];
    }

    // Only check correctAnswer field if we didn't find it in options
    if (parsedCorrect == 0) {
      final dynamic correctValue = json['correctAnswer'];
      parsedCorrect = correctValue is int
          ? correctValue
          : int.tryParse(correctValue?.toString() ?? '') ?? 0;
    }

    final dynamic difficultyValue = json['difficulty'];
    int parsedDifficulty;
    if (difficultyValue is String) {
      // Map difficulty names to 1-3 scale
      switch (difficultyValue.toLowerCase()) {
        case 'easy':
        case 'kolay':
          parsedDifficulty = 1;
          break;
        case 'medium':
        case 'orta':
          parsedDifficulty = 2;
          break;
        case 'hard':
        case 'zor':
          parsedDifficulty = 3;
          break;
        default:
          parsedDifficulty = 2;
      }
    } else if (difficultyValue is int) {
      // Map 1-5 scale to 1-3 scale
      if (difficultyValue <= 2) {
        parsedDifficulty = 1; // Easy
      } else if (difficultyValue <= 3) {
        parsedDifficulty = 2; // Medium
      } else {
        parsedDifficulty = 3; // Hard
      }
    } else {
      parsedDifficulty = 2;
    }

    String? parsedImage;
    final dynamic imageData = json['image'];
    if (imageData is Map<String, dynamic>) {
      parsedImage = imageData['bytes']?.toString();
    } else if (imageData is String) {
      parsedImage = imageData;
    }

    return Question(
      id: json['id']?.toString() ?? '',
      subjectId: json['subjectId']?.toString() ?? json['subject']?.toString() ?? '',
      topic: json['topic']?.toString() ?? 'Genel',
      questionText: json['questionText']?.toString() ?? json['text']?.toString() ?? '',
      options: parsedOptions,
      correctAnswer: parsedCorrect,
      explanation: json['explanation']?.toString(),
      difficulty: parsedDifficulty,
      imageBase64: parsedImage,
    );
  }

  Uint8List? get imageBytes {
    if (imageBase64 == null || imageBase64!.isEmpty) {
      return null;
    }
    _imageBytesCache ??= base64Decode(imageBase64!);
    return _imageBytesCache;
  }
}
