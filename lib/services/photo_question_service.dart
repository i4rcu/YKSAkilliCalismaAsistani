import 'dart:convert';
import 'dart:math';

import 'package:flutter/services.dart' show rootBundle;

import '../models/question.dart';

class PhotoQuestionService {
  final Map<String, List<_PhotoQuestion>> _cache = <String, List<_PhotoQuestion>>{};
  final Random _random = Random();
  
  // Track which subjects failed to load due to size
  final Set<String> _skippedSubjects = {};
  
  // Maximum file size to attempt loading (30MB - since we split to ~25MB chunks)
  static const int _maxFileSizeBytes = 30 * 1024 * 1024;

  // Map of subjects to their part file counts
  static const Map<String, int> _subjectPartCounts = {
    'mat': 5,
    'tur': 2,
    'fiz': 7,
    'kim': 2,
    'biy': 2,
    'cog': 2,
    'fel': 1,
    'tar': 2,
  };

  // Unused - photo questions removed
  // ignore: unused_field
  static const Map<String, String> _assetPaths = {
    'mat': 'lib/merged_subjects/mat.json',
    'tur': 'lib/merged_subjects/tur.json',
    'fiz': 'lib/merged_subjects/fiz.json',
    'kim': 'lib/merged_subjects/kim.json',
    'biy': 'lib/merged_subjects/biy.json',
    'cog': 'lib/merged_subjects/cog.json',
    'fel': 'lib/merged_subjects/fel.json',
    'tar': 'lib/merged_subjects/tar.json',
  };

  Future<List<Question>> getRandomPhotoQuestions({
    required String subjectId,
    required int count,
    Set<String>? excludeIds,
  }) async {
    if (count <= 0) {
      return [];
    }

    // Check cache first
    if (_cache.containsKey(subjectId)) {
      final questions = _cache[subjectId]!;
      if (questions.isNotEmpty) {
        final excluded = excludeIds ?? <String>{};
        final available = questions.where((item) => !excluded.contains(item.id)).toList();
        if (available.isEmpty) {
          return [];
        }
        available.shuffle(_random);
        return available.take(count).map((item) {
          return Question(
            id: item.id,
            subjectId: subjectId,
            topic: '',
            questionText: 'Görsel soruyu inceleyerek doğru şıkkı seçiniz.',
            options: const ['A', 'B', 'C', 'D', 'E'],
            correctAnswer: item.correctAnswer,
            explanation: null,
            difficulty: 3,
            imageBase64: item.imageBytes,
          );
        }).toList();
      }
    }

    final questions = await _loadQuestionsForSubject(subjectId);
    if (questions.isEmpty) {
      return [];
    }

    final excluded = excludeIds ?? <String>{};
    final available = questions.where((item) => !excluded.contains(item.id)).toList();
    if (available.isEmpty) {
      return [];
    }

    available.shuffle(_random);

    return available.take(count).map((item) {
      return Question(
        id: item.id,
        subjectId: subjectId,
        topic: '',
        questionText: 'Görsel soruyu inceleyerek doğru şıkkı seçiniz.',
        options: const ['A', 'B', 'C', 'D', 'E'],
        correctAnswer: item.correctAnswer,
        explanation: null,
        difficulty: 3,
        imageBase64: item.imageBytes,
      );
    }).toList();
  }

  Future<List<_PhotoQuestion>> _loadQuestionsForSubject(String subjectId) async {
    // Check if this subject was already skipped
    if (_skippedSubjects.contains(subjectId)) {
      return const [];
    }
    
    final partCount = _subjectPartCounts[subjectId] ?? 0;
    if (partCount == 0) {
      return const [];
    }

    try {
      print('⏳ Loading photo questions for $subjectId from $partCount part(s)...');
      
      final allQuestions = <_PhotoQuestion>[];
      
      // Load all parts
      for (int partNum = 1; partNum <= partCount; partNum++) {
        final assetPath = 'lib/merged_subjects/${subjectId}_part$partNum.json';
        
        try {
          final jsonString = await rootBundle.loadString(assetPath);
          
          // Check approximate size - if over limit, skip it
          final sizeBytes = jsonString.length;
          if (sizeBytes > _maxFileSizeBytes) {
            print('⚠️ Skipping $subjectId part $partNum: file too large (${(sizeBytes / 1024 / 1024).toStringAsFixed(1)}MB)');
            continue;
          }

          // Normalize JSON (remove whitespace from base64 bytes fields)
          final normalizedJson = jsonString.replaceAllMapped(
            RegExp(r'("bytes"\s*:\s*")([\s\S]*?)(")'),
            (match) {
              final prefix = match.group(1)!;
              final bytes = match.group(2)!.replaceAll(RegExp(r'\s+'), '');
              final suffix = match.group(3)!;
              return '$prefix$bytes$suffix';
            },
          );

          final List<dynamic> data = jsonDecode(normalizedJson);
          final parsed = data
              .map((item) => _PhotoQuestion.fromJson(item as Map<String, dynamic>))
              .where((item) => item.imageBytes.isNotEmpty)
              .toList();
          
          allQuestions.addAll(parsed);
          print('  ✅ Loaded part $partNum: ${parsed.length} questions');
        } catch (e) {
          print('  ❌ Error loading part $partNum: $e');
        }
      }
      
      print('✅ Total loaded for $subjectId: ${allQuestions.length} questions');
      
      // Cache the combined result
      if (allQuestions.isNotEmpty) {
        _cache[subjectId] = allQuestions;
      }
      
      return allQuestions;
    } catch (e) {
      print('❌ Foto soru yükleme hatası ($subjectId): $e');
      _skippedSubjects.add(subjectId);
      return const [];
    }
  }
}

class _PhotoQuestion {
  final String id;
  final String imageBytes;
  final int correctAnswer;

  _PhotoQuestion({
    required this.id,
    required this.imageBytes,
    required this.correctAnswer,
  });

  factory _PhotoQuestion.fromJson(Map<String, dynamic> json) {
    final dynamic correctValue = json['correctAnswer'];
    final int parsedCorrect = correctValue is int
        ? correctValue
        : int.tryParse(correctValue?.toString() ?? '') ?? 0;

    String? bytes;
    final dynamic imageData = json['image'];
    if (imageData is Map<String, dynamic>) {
      bytes = imageData['bytes']?.toString();
    } else if (imageData is String) {
      bytes = imageData;
    }

    return _PhotoQuestion(
      id: json['id']?.toString() ?? '',
      imageBytes: bytes ?? '',
      correctAnswer: parsedCorrect,
    );
  }
}
