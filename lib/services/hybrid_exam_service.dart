import 'dart:convert';
import 'dart:math';

import '../models/concept.dart';
import '../models/exam_type.dart';
import '../models/question.dart';
import 'github_question_service.dart';
import 'ai_question_generator_service.dart';
import 'github_storage_service.dart';
import 'hugging_face_image_service.dart';
import 'photo_question_bank_service.dart';

/// Service for creating hybrid exams using both GitHub questions and AI generation
class HybridExamService {
  final GitHubQuestionService _githubService = GitHubQuestionService();
  final AIQuestionGeneratorService _aiService = AIQuestionGeneratorService();
  final GitHubStorageService _storageService = GitHubStorageService();
  final PhotoQuestionBankService _photoBank = const PhotoQuestionBankService();
  final HuggingFaceImageService _hfImages = const HuggingFaceImageService();

  /// Create an exam with mostly GitHub questions and some AI generated questions.
  ///
  /// Deneme Sınavı Başlat akışında hedef oran:
  /// - Foto destekli dersler (mat/fiz/kim/biy/cog): %60 GitHub + %20 AI + %20 Görsel
  /// - Diğer dersler: %80 GitHub + %20 AI
  ///
  /// Parameters:
  /// - [examSection]: The exam section details
  /// - [subject]: Subject name
  /// - [subjectId]: Subject ID
  /// - [concepts]: Selected concepts
  /// - [totalQuestions]: Total number of questions needed
  Future<List<Question>> createHybridQuestions({
    required ExamSection examSection,
    required String subject,
    required String subjectId,
    required List<Concept> concepts,
    required int totalQuestions,
  }) async {
    final bool wantsPhoto = _photoBank.isPhotoEnabledSubject(subjectId);

    // Base split (per subject). We keep these as targets, but if a source is
    // short/unavailable we fill the gap with AI so the exam can still start.
    int aiCount = (totalQuestions * 0.2).floor();
    if (aiCount == 0 && totalQuestions >= 5) aiCount = 1;

    int photoCount = 0;
    if (wantsPhoto) {
      photoCount = (totalQuestions * 0.2).floor();
      if (photoCount == 0 && totalQuestions >= 10) photoCount = 1;
    }

    // Ensure counts never exceed total.
    final overflow = (aiCount + photoCount) - totalQuestions;
    if (overflow > 0) {
      final reducePhoto = overflow.clamp(0, photoCount);
      photoCount -= reducePhoto;
      final overflow2 = (aiCount + photoCount) - totalQuestions;
      if (overflow2 > 0) {
        aiCount = (aiCount - overflow2).clamp(0, totalQuestions);
      }
    }

    final githubCount = totalQuestions - aiCount - photoCount;

    print('🔀 Hybrid generation for $subject:');
    print('  📚 GitHub: $githubCount questions');
    print('  🤖 AI: $aiCount questions');
    if (photoCount > 0) {
      print('  🖼️ Photo: $photoCount questions');
    }

    final List<Question> allQuestions = [];

    // Step 1: Try to fetch questions from GitHub
    try {
      final githubQuestions = await _fetchGitHubQuestions(
        examSection: examSection,
        subject: subject,
        subjectId: subjectId,
        concepts: concepts,
        count: githubCount,
        difficulty: examSection.difficultyLevel.difficultyValue,
      );

      allQuestions.addAll(githubQuestions);
      print('  ✅ Fetched ${githubQuestions.length} questions from GitHub');

      // If we got fewer questions from GitHub, increase AI generation
      if (githubQuestions.length < githubCount) {
        final shortage = githubCount - githubQuestions.length;
        print('  ⚠️ GitHub shortage: $shortage questions');
        print('  🤖 Will generate more questions with AI to fill the gap');
      }
    } catch (e) {
      print('  ❌ GitHub fetch failed: $e');
      print('  🤖 Will generate all $totalQuestions questions with AI');
    }

    // Step 2: Add photo questions (only for supported subjects)
    if (photoCount > 0) {
      try {
        final photoQuestions = await _createPhotoQuestions(
          subjectId: subjectId,
          count: photoCount,
          difficulty: examSection.difficultyLevel.difficultyValue,
        );
        allQuestions.addAll(photoQuestions);
        print('  ✅ Added ${photoQuestions.length} photo questions');
        if (photoQuestions.length < photoCount) {
          print(
            '  ⚠️ Photo shortage: ${photoCount - photoQuestions.length} (will be filled by AI)',
          );
        }
      } catch (e) {
        print('  ⚠️ Photo questions failed (continuing): $e');
      }
    }

    // Step 3: Generate remaining questions with AI
    final questionsToGenerate = totalQuestions - allQuestions.length;

    if (questionsToGenerate > 0) {
      try {
        final aiQuestionsJson = await _aiService.generateQuestions(
          examSection: examSection,
          subject: subject,
          subjectId: subjectId,
          concepts: concepts,
          questionCount: questionsToGenerate,
        );

        // Upload AI-generated questions to GitHub (best-effort; do not block exam creation)
        try {
          await _storageService.uploadQuestions(
            examSection: examSection,
            subject: subject,
            questions: aiQuestionsJson,
          );
          print(
            '  ☁️ Uploaded ${aiQuestionsJson.length} AI questions to GitHub',
          );
        } catch (e) {
          print('  ⚠️ GitHub upload failed (continuing): $e');
        }

        // Convert JSON to Question objects
        final aiQuestions = aiQuestionsJson.map((json) {
          final options = (json['options'] as List)
              .map((opt) => opt['text'] as String)
              .toList();
          final correctIndex = (json['options'] as List).indexWhere(
            (opt) => opt['isCorrect'] == true,
          );

          return Question(
            id: _generateQuestionId(),
            subjectId: subjectId,
            topic: json['topic'] as String? ?? 'Unknown',
            questionText: json['text'] as String,
            options: options,
            correctAnswer: correctIndex,
            explanation: json['explanation'] as String?,
            difficulty: examSection.difficultyLevel.difficultyValue,
          );
        }).toList();

        allQuestions.addAll(aiQuestions);
        print('  ✅ Generated ${aiQuestions.length} questions with AI');
      } catch (e) {
        print('  ❌ AI generation failed: $e');
        throw Exception('Failed to generate AI questions: $e');
      }
    }

    // Shuffle questions to mix GitHub and AI questions
    allQuestions.shuffle(Random());

    print('  🎉 Total: ${allQuestions.length} questions ready');
    return allQuestions;
  }

  Future<List<Question>> _createPhotoQuestions({
    required String subjectId,
    required int count,
    required int difficulty,
  }) async {
    if (count <= 0) return const [];

    final refs = await _photoBank.loadAllForSubject(subjectId);
    if (refs.isEmpty) return const [];

    refs.shuffle(Random());
    final out = <Question>[];

    for (final ref in refs) {
      if (out.length >= count) break;

      try {
        final bytes = await _hfImages.fetchImageBytesById(ref.id);
        out.add(
          Question(
            id: ref.id,
            subjectId: subjectId,
            topic: ref.topic,
            questionText: 'Görsel soruyu inceleyerek doğru şıkkı seçiniz.',
            options: const ['A', 'B', 'C', 'D', 'E'],
            correctAnswer: ref.correctAnswer,
            explanation: null,
            difficulty: difficulty,
            imageBase64: base64Encode(bytes),
          ),
        );
      } catch (_) {
        // Try the next candidate id.
      }
    }

    return out;
  }

  /// Fetch questions from GitHub for specific concepts
  Future<List<Question>> _fetchGitHubQuestions({
    required ExamSection examSection,
    required String subject,
    required String subjectId,
    required List<Concept> concepts,
    required int count,
    required int difficulty,
  }) async {
    // Fetch only from the matching exam type/section and difficulty folder.
    try {
      final allQuestions = await _githubService.getQuestionsForExamSection(
        examSection,
        subjectId,
        count * 2,
      );

      if (allQuestions.isEmpty) {
        print('  ℹ️ No questions found on GitHub for $subjectId');
        return [];
      }

      print('  ℹ️ Found ${allQuestions.length} questions from GitHub');

      // Shuffle and take what we need
      allQuestions.shuffle(Random());
      final selected = allQuestions.take(count).toList();

      print('  ✅ Selected ${selected.length} questions from GitHub');
      return selected;
    } catch (e) {
      print('  ⚠️ Could not fetch questions from GitHub: $e');
      return [];
    }
  }

  /// Generate a unique question ID
  String _generateQuestionId() {
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final random = Random().nextInt(9999);
    return 'q_${timestamp}_$random';
  }

  /// Create complete hybrid exam for all subjects
  Future<Map<String, List<Question>>> createCompleteHybridExam({
    required ExamSection examSection,
    required Map<String, List<Concept>> subjectsWithConcepts,
    required Map<String, int> questionCounts,
  }) async {
    final Map<String, List<Question>> examQuestions = {};

    for (final entry in subjectsWithConcepts.entries) {
      final subjectId = entry.key;
      final concepts = entry.value;
      final questionCount = questionCounts[subjectId] ?? 0;

      if (questionCount == 0 || concepts.isEmpty) continue;

      // Get subject name
      final subjectName = _getSubjectName(subjectId);

      try {
        final questions = await createHybridQuestions(
          examSection: examSection,
          subject: subjectName,
          subjectId: subjectId,
          concepts: concepts,
          totalQuestions: questionCount,
        );

        examQuestions[subjectId] = questions;
      } catch (e) {
        print('❌ Failed to create questions for $subjectName: $e');
        // Continue with other subjects
      }
    }

    return examQuestions;
  }

  /// Get subject display name from ID
  String _getSubjectName(String subjectId) {
    const subjectNames = {
      'mat': 'Matematik',
      'geo': 'Geometri',
      'tur': 'Türkçe',
      'fiz': 'Fizik',
      'kim': 'Kimya',
      'biy': 'Biyoloji',
      'tar': 'Tarih',
      'cog': 'Coğrafya',
      'fel': 'Felsefe',
      'din': 'Din Kültürü',
      'ede': 'Edebiyat',
      'man': 'Mantık',
      'psi': 'Psikoloji',
      'sos': 'Sosyoloji',
    };

    return subjectNames[subjectId] ?? subjectId;
  }
}
