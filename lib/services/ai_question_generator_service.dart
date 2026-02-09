import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart' show debugPrint, kDebugMode, kIsWeb;
import 'package:path/path.dart' as p;
import '../models/exam_type.dart';
import '../models/concept.dart';
import '../models/exam_question_config.dart';

/// Debug information about the last AI request sent by [AIQuestionGeneratorService].
///
/// This is meant for in-app debug/progress UIs.
class AIRequestDebugInfo {
  final String backend; // 'ollama'
  final String url;
  final String model;
  final String systemPrompt;
  final String userPrompt;
  final String? requestBodyJson;
  final DateTime timestamp;

  const AIRequestDebugInfo({
    required this.backend,
    required this.url,
    required this.model,
    required this.systemPrompt,
    required this.userPrompt,
    required this.timestamp,
    this.requestBodyJson,
  });

  String toDisplayString({bool includePrompts = true}) {
    final b = StringBuffer();
    b.writeln('backend=$backend');
    b.writeln('url=$url');
    b.writeln('model=$model');
    if (requestBodyJson != null && requestBodyJson!.trim().isNotEmpty) {
      b.writeln('body=$requestBodyJson');
    }
    if (includePrompts) {
      b.writeln('--- system ---');
      b.writeln(systemPrompt);
      b.writeln('--- user ---');
      b.writeln(userPrompt);
    }
    return b.toString().trim();
  }
}

/// Service to generate exam questions using AI model
class AIQuestionGeneratorService {
  // Debug: log request metadata only (never print the full prompts).
  static const bool _debugPrompts = true;

  // Debug: also log the full HTTP request (including JSON body) to the console.
  // This is useful for verifying batching/prompt construction.
  static const bool _debugLogRequestsToConsole = true;

  // Safety cap: large generations can cause the model/server to error (HTTP 500).
  // We split big requests into multiple smaller calls.
  static const int _maxQuestionsPerRequest = 15;

  // When batching, try to generate multiple questions per concept (instead of
  // 1 question per concept across too many concepts). This makes prompts more
  // stable and matches the common “N questions per concept” expectation.
  static const int _targetQuestionsPerConceptInBatch = 4;

  // Hard-force Ollama/DeepSeek for question generation.
  static const bool _forceOllamaForGeneration = true;

  // When hard-forcing Ollama, also hard-force the model id.
  static const String _forcedOllamaModelIdForGeneration =
      'deepseek-v3.1:671b-cloud';

  void _debugPrintRequest({
    required String title,
    required String backend,
    required String url,
    required String model,
    required int systemPromptChars,
    required int userPromptChars,
    int? maxCompletionTokens,
    double? temperature,
    String? templateAssetPath,
    int? templateExamplesChars,
  }) {
    if (!kDebugMode || !_debugPrompts) return;

    debugPrint('🚀 ===== AI REQUEST ($title) =====');
    debugPrint('Backend: $backend');
    debugPrint('URL: $url');
    debugPrint('Model: $model');
    if (temperature != null) debugPrint('Temperature: $temperature');
    if (maxCompletionTokens != null) {
      debugPrint('max_completion_tokens: $maxCompletionTokens');
    }
    debugPrint('systemPrompt chars: $systemPromptChars');
    debugPrint('userPrompt chars: $userPromptChars');
    if (templateAssetPath != null && templateAssetPath.trim().isNotEmpty) {
      debugPrint('Template asset: $templateAssetPath');
    }
    if (templateExamplesChars != null && templateExamplesChars > 0) {
      debugPrint('Template examples JSON chars: $templateExamplesChars');
    }
    debugPrint('🚀 ===== END REQUEST =====');
  }

  // Ollama: local HTTP server. Uses /api/generate.
  // Docs: https://github.com/ollama/ollama/blob/main/docs/api.md
  static const String _ollamaDefaultUrl = 'http://localhost:11434/api/generate';
  static const String _ollamaDefaultModelId = 'deepseek-v3.1:671b-cloud';

  String _ollamaUrl = _ollamaDefaultUrl;
  String _ollamaModelId = _ollamaDefaultModelId;

  String _effectiveOllamaUrl() {
    // On Android emulators, the host machine's localhost is reachable via
    // 10.0.2.2 (AVD). Keep the configured URL as-is for other platforms.
    // NOTE: Physical devices must use the host machine's LAN IP instead.
    if (kIsWeb) return _ollamaUrl;

    try {
      final uri = Uri.parse(_ollamaUrl);
      final host = uri.host.toLowerCase();
      final isLocalHost =
          host == 'localhost' || host == '127.0.0.1' || host == '0.0.0.0';

      if (isLocalHost && Platform.isAndroid) {
        return uri.replace(host: '10.0.2.2').toString();
      }
    } catch (_) {
      // If parsing fails, fall back to the raw string.
    }

    return _ollamaUrl;
  }

  AIRequestDebugInfo? _lastRequestDebugInfo;
  AIRequestDebugInfo? get lastRequestDebugInfo => _lastRequestDebugInfo;

  bool _debugShowFullPrompts = false;
  void setDebugShowFullPrompts(bool enabled) {
    _debugShowFullPrompts = enabled;
  }

  /// Configure Ollama endpoint + model.
  /// Example: url=http://10.91.116.184:11434/api/generate, model=gemma3:4b
  void configureOllama({String? url, String? model}) {
    if (url != null && url.trim().isNotEmpty) {
      _ollamaUrl = url.trim();
    }
    if (model != null && model.trim().isNotEmpty) {
      _ollamaModelId = model.trim();
    }
  }

  void _debugPrintPrompt({
    required String title,
    required String systemPrompt,
    required String userPrompt,
    String? templateAssetPath,
    String? templateExamplesJson,
  }) {
    if (!kDebugMode || !_debugPrompts) return;

    // Keep old call sites, but do NOT print prompt content.
    _debugPrintRequest(
      title: title,
      backend: 'ollama',
      url: _effectiveOllamaUrl(),
      model: _ollamaModelId,
      systemPromptChars: systemPrompt.length,
      userPromptChars: userPrompt.length,
      templateAssetPath: templateAssetPath,
      templateExamplesChars: templateExamplesJson?.length,
    );

    if (_debugShowFullPrompts) {
      debugPrint('--- SYSTEM PROMPT (full) ---\n$systemPrompt');
      debugPrint('--- USER PROMPT (full) ---\n$userPrompt');
    }
  }

  AIQuestionGeneratorService();

  /// Generate questions using AI model based on user requirements
  ///
  /// Parameters:
  /// - [examSection]: The exam section (TYT/AYT with section type)
  /// - [subject]: The subject name (e.g., 'TARİH', 'Matematik', 'Fizik')
  /// - [subjectId]: The subject ID (e.g., 'tar', 'mat', 'fiz')
  /// - [concepts]: List of concepts to generate questions for
  /// - [questionCount]: Optional override for question count (uses config if not provided)
  /// - [maxRetries]: Maximum number of retry attempts if generation fails (default: 2)
  Future<List<Map<String, dynamic>>> generateQuestions({
    required ExamSection examSection,
    required String subject,
    required String subjectId,
    required List<Concept> concepts,
    int? questionCount,
    int maxRetries = 2,
    bool persistToLocalTemplates = false,
    String? localTemplatesWorkspaceRoot,
  }) async {
    if (_forceOllamaForGeneration) {
      _ollamaModelId = _forcedOllamaModelIdForGeneration;
    }

    if (concepts.isEmpty) {
      throw Exception(
        'No concepts selected. Please select at least one concept.',
      );
    }

    // Get the correct question count from config if not provided
    final targetQuestionCount =
        questionCount ??
        ExamQuestionConfig.getQuestionCount(examSection, subjectId);

    if (targetQuestionCount == 0) {
      throw Exception(
        'No questions configured for this subject in this exam type.',
      );
    }

    // If the user requests a large number, always batch into smaller calls.
    // This prevents server-side 500s/timeouts on big outputs.
    if (targetQuestionCount > _maxQuestionsPerRequest) {
      final result = await _generateInBatches(
        examSection: examSection,
        subject: subject,
        subjectId: subjectId,
        concepts: concepts,
        targetQuestionCount: targetQuestionCount,
        maxRetries: maxRetries,
      );

      if (persistToLocalTemplates) {
        await saveQuestionsToLocalTemplates(
          examSection: examSection,
          subject: subject,
          questions: result,
          workspaceRoot: localTemplatesWorkspaceRoot,
        );
      }

      return result;
    }

    // If the user selected multiple concepts (small total), generate all in ONE request
    // with explicit per-concept counts.
    if (concepts.length > 1) {
      final perConceptCounts = _splitQuestionCountAcrossConcepts(
        total: targetQuestionCount,
        conceptCount: concepts.length,
      );

      final prompt = _buildMultiConceptPrompt(
        examSection: examSection,
        subject: subject,
        concepts: concepts,
        perConceptCounts: perConceptCounts,
      );

      final systemPrompt =
          'You are an expert Turkish YKS exam question generator. '
          'You MUST output ONLY valid JSON (no markdown/code fences, no commentary). '
          'You MUST generate EXACTLY the requested number of questions for EACH concept. '
          'The JSON must be strictly valid: double quotes for strings, no trailing commas.';

      _debugPrintPrompt(
        title:
            'multi-concept (${concepts.length} concepts) total=$targetQuestionCount subject="$subject"',
        systemPrompt: systemPrompt,
        userPrompt: prompt,
      );

      int attempts = 0;
      while (true) {
        try {
          final questionList = await _generateOnce(
            systemPrompt: systemPrompt,
            userPrompt: prompt,
            expectedQuestionCount: targetQuestionCount,
          );

          if (questionList.length < targetQuestionCount) {
            throw Exception(
              'AI generated ${questionList.length} questions but $targetQuestionCount were requested.',
            );
          }

          final result = questionList.take(targetQuestionCount).toList();
          if (persistToLocalTemplates) {
            await saveQuestionsToLocalTemplates(
              examSection: examSection,
              subject: subject,
              questions: result,
              workspaceRoot: localTemplatesWorkspaceRoot,
            );
          }
          return result;
        } catch (e) {
          attempts++;
          if (attempts >= maxRetries) {
            throw Exception('Error generating multi-concept questions: $e');
          }
          await Future.delayed(Duration(seconds: attempts * 2));
        }
      }
    }

    // For small totals (<= _maxQuestionsPerRequest), use a single request.

    final prompt = _buildPrompt(
      examSection: examSection,
      subject: subject,
      concepts: concepts,
      questionCount: targetQuestionCount,
      enforcedTopic: concepts.first.name,
    );

    final systemPrompt =
        'You are an expert Turkish YKS exam question generator. '
        'You MUST output ONLY valid JSON (no markdown/code fences, no commentary). '
        'You MUST generate EXACTLY the requested number of questions. '
        'The JSON must be strictly valid: double quotes for strings, no trailing commas.';

    _debugPrintPrompt(
      title: 'single-concept count=$targetQuestionCount subject="$subject"',
      systemPrompt: systemPrompt,
      userPrompt: prompt,
    );

    int attempts = 0;
    while (true) {
      try {
        final questionList = await _generateOnce(
          systemPrompt: systemPrompt,
          userPrompt: prompt,
          expectedQuestionCount: targetQuestionCount,
        );

        if (questionList.length < targetQuestionCount) {
          throw Exception(
            'AI generated ${questionList.length} questions but $targetQuestionCount were requested.',
          );
        }

        final result = questionList.take(targetQuestionCount).toList();
        if (persistToLocalTemplates) {
          await saveQuestionsToLocalTemplates(
            examSection: examSection,
            subject: subject,
            questions: result,
            workspaceRoot: localTemplatesWorkspaceRoot,
          );
        }
        return result;
      } catch (e) {
        attempts++;
        if (attempts >= maxRetries) {
          throw Exception('Error generating questions: $e');
        }
        await Future.delayed(Duration(seconds: attempts * 2));
      }
    }
  }

  /// Save generated questions to the on-disk template folder structure.
  ///
  /// Intended for local dataset building in your workspace, e.g. writing into:
  /// `lib/Questions Templates/AYT/Say/Hard/Matematik.json`.
  ///
  /// Notes:
  /// - On web, this is not supported.
  /// - On mobile, app assets are read-only; writing to the workspace path will only work
  ///   when running from source (typically Flutter desktop).
  ///
  /// Returns the absolute file path written.
  Future<String> saveQuestionsToLocalTemplates({
    required ExamSection examSection,
    required String subject,
    required List<Map<String, dynamic>> questions,
    String? workspaceRoot,
  }) async {
    if (kIsWeb) {
      throw Exception('Local file saving is not supported on web.');
    }
    if (questions.isEmpty) {
      throw Exception('No questions to save.');
    }

    final root = (workspaceRoot != null && workspaceRoot.trim().isNotEmpty)
        ? workspaceRoot.trim()
        : Directory.current.path;

    final examFolder = examSection.examType == ExamType.tyt ? 'TYT' : 'AYT';
    final diffFolder = _difficultyFolderForTemplates(
      examSection.difficultyLevel,
    );
    final sectionFolder = examSection.examType == ExamType.ayt
        ? examSection.aytType?.value
        : null;

    if (examFolder == 'AYT' &&
        (sectionFolder == null || sectionFolder.isEmpty)) {
      throw Exception('AYT section is missing; cannot decide where to save.');
    }

    final fileName = '${_canonicalSubjectTemplateName(subject)}.json';
    final relativeDir = (examFolder == 'TYT')
        ? p.join('lib', 'Questions Templates', examFolder, diffFolder)
        : p.join(
            'lib',
            'Questions Templates',
            examFolder,
            sectionFolder!,
            diffFolder,
          );

    final outDir = Directory(p.join(root, relativeDir));
    final outPath = p.join(outDir.path, fileName);

    if (!await outDir.exists()) {
      await outDir.create(recursive: true);
    }

    final merged = <Map<String, dynamic>>[];
    final seenTexts = <String>{};

    if (await File(outPath).exists()) {
      try {
        final existingRaw = await File(outPath).readAsString();
        final decoded = jsonDecode(existingRaw);
        if (decoded is List) {
          for (final item in decoded) {
            if (item is Map) {
              final map = item.cast<String, dynamic>();
              final text = (map['text'] ?? '').toString().trim();
              if (text.isNotEmpty && seenTexts.add(text)) {
                merged.add(map);
              }
            }
          }
        }
      } catch (_) {
        // Malformed existing JSON: overwrite with the newly merged content.
      }
    }

    for (final q in questions) {
      final text = (q['text'] ?? '').toString().trim();
      if (text.isEmpty) continue;
      if (seenTexts.add(text)) {
        merged.add(q);
      }
    }

    final pretty = const JsonEncoder.withIndent('  ').convert(merged);
    await File(outPath).writeAsString(pretty);
    return outPath;
  }

  String _canonicalSubjectTemplateName(String subject) {
    final s = subject.trim();
    const map = {
      'Türkçe': 'TÜRKÇE',
      'Turkce': 'TÜRKÇE',
      'TÜRKÇE': 'TÜRKÇE',
      'Tarih': 'TARİH',
      'TARİH': 'TARİH',
      'Coğrafya': 'COĞRAFYA',
      'Cografya': 'COĞRAFYA',
      'COĞRAFYA': 'COĞRAFYA',
      'Felsefe': 'FELSEFE',
      'FELSEFE': 'FELSEFE',
      'Din': 'Din',
      'DİN': 'DİN',
      'Din Kültürü': 'DİN',
      'Din Kulturu': 'DİN',
      'Matematik': 'Matematik',
      'Geometri': 'Geometri',
      'Fizik': 'Fizik',
      'Kimya': 'Kimya',
      'Biyoloji': 'Biyoloji',
      'Edebiyat': 'EDEBİYAT',
      'EDEBİYAT': 'EDEBİYAT',
      'Mantık': 'MANTIK',
      'Mantik': 'MANTIK',
      'MANTIK': 'MANTIK',
      'Psikoloji': 'PSİKOLOJİ',
      'PSİKOLOJİ': 'PSİKOLOJİ',
      'Sosyoloji': 'SOSYOLOJİ',
      'SOSYOLOJİ': 'SOSYOLOJİ',
    };
    return map[s] ?? s;
  }

  /// Build the prompt for generating questions across multiple concepts in one request
  String _buildMultiConceptPrompt({
    required ExamSection examSection,
    required String subject,
    required List<Concept> concepts,
    required List<int> perConceptCounts,
  }) {
    final examType = examSection.examType == ExamType.tyt ? 'TYT' : 'AYT';
    final section = examSection.aytType?.value ?? '';
    final difficulty = examSection.difficultyLevel.displayName;
    final sectionLine = section.isNotEmpty ? section : 'N/A';

    final buffer = StringBuffer();
    buffer.writeln(
      'Generate Turkish YKS questions for multiple concepts in ONE response.',
    );
    buffer.writeln();
    buffer.writeln('Exam Type: $examType');
    buffer.writeln('Section: $sectionLine');
    buffer.writeln('Difficulty: $difficulty');
    buffer.writeln('Subject: $subject');
    buffer.writeln();
    buffer.writeln('CONCEPTS AND QUESTION COUNTS:');

    for (int i = 0; i < concepts.length; i++) {
      final concept = concepts[i];
      final count = perConceptCounts[i];
      if (count <= 0) continue;

      buffer.writeln(
        '  ${i + 1}. "${concept.name}": EXACTLY $count question${count > 1 ? 's' : ''}',
      );
      buffer.writeln();
    }

    final totalCount = perConceptCounts.fold<int>(0, (sum, c) => sum + c);

    buffer.writeln('TOTAL QUESTIONS: EXACTLY $totalCount');
    buffer.writeln();
    buffer.writeln('Requirements:');
    buffer.writeln('- EXACTLY 5 options per question (A, B, C, D, E)');
    buffer.writeln(
      '- EXACTLY 1 correct option (isCorrect=true) and 4 wrong options (isCorrect=false)',
    );
    buffer.writeln('- Turkish language');
    buffer.writeln(
      '- Strict JSON only (no markdown, no code fences, no extra text)',
    );
    buffer.writeln('- Strict JSON rules: double quotes, no trailing commas');
    buffer.writeln(
      '- Set the "topic" field to the EXACT concept name from the list above',
    );
    buffer.writeln(
      '- Distribute questions across concepts according to the counts specified',
    );
    buffer.writeln();
    buffer.writeln('IMPORTANT:');
    buffer.writeln(
      '- FIRST write the explanation, and decide the correct answer from the explanation.',
    );
    buffer.writeln(
      '- The correct answer described in the explanation MUST appear verbatim as one of the option texts.',
    );
    buffer.writeln(
      '- After generating the options, CHECK if more than one option has isCorrect: true. If so, fix it so that ONLY the option that matches the explanation isCorrect: true and ALL others are false.',
    );
    buffer.writeln(
      '- If the correct answer (as described in the explanation) does NOT exist in the options, regenerate the options so that the correct answer is included and marked isCorrect: true.',
    );
    buffer.writeln();
    buffer.writeln(
      'Return ONLY a JSON array of question objects with this schema:',
    );
    buffer.writeln('[');
    buffer.writeln('  {');
    buffer.writeln('    "text": "...",');
    buffer.writeln('    "explanation": "...",');
    buffer.writeln('    "options": [');
    buffer.writeln('      {"text": "...", "isCorrect": true},');
    buffer.writeln('      {"text": "...", "isCorrect": false},');
    buffer.writeln('      {"text": "...", "isCorrect": false},');
    buffer.writeln('      {"text": "...", "isCorrect": false},');
    buffer.writeln('      {"text": "...", "isCorrect": false}');
    buffer.writeln('    ],');
    buffer.writeln('    "topic": "...",');
    buffer.writeln('    "exam": "$examType",');
    if (section.isNotEmpty) buffer.writeln('    "section": "$section",');
    buffer.writeln('    "difficulty": "$difficulty",');
    buffer.writeln('    "subject": "$subject"');
    buffer.writeln('  }');
    buffer.writeln(']');

    return buffer.toString();
  }

  /// Build the prompt for AI model with all context and format requirements
  String _buildPrompt({
    required ExamSection examSection,
    required String subject,
    required List<Concept> concepts,
    required int questionCount,
    String? enforcedTopic,
  }) {
    final examType = examSection.examType == ExamType.tyt ? 'TYT' : 'AYT';
    final section = examSection.aytType?.value ?? '';
    final difficulty = examSection.difficultyLevel.displayName;
    final conceptNames = concepts.map((c) => c.name).join(', ');

    final sectionLine = section.isNotEmpty ? section : 'N/A';

    final conceptLine = enforcedTopic != null && enforcedTopic.trim().isNotEmpty
        ? 'Concept: ${enforcedTopic.trim()}'
        : 'Concepts: $conceptNames';

    final enforceTopicBlock =
        enforcedTopic != null && enforcedTopic.trim().isNotEmpty
        ? '\n- Every question must be strictly about this concept: "${enforcedTopic.trim()}"\n- Set the "topic" field EXACTLY to "${enforcedTopic.trim()}" for every question'
        : '';

    return '''
Generate EXACTLY $questionCount Turkish YKS questions.

Exam Type: $examType
Section: $sectionLine
Difficulty: $difficulty
Subject: $subject
  $conceptLine

Requirements:
- EXACTLY 5 options per question
- EXACTLY 1 correct option (isCorrect=true)
- Turkish language
- Strict JSON only (no markdown, no code fences, no extra text)
- Strict JSON rules: double quotes, no trailing commas
  $enforceTopicBlock
IMPORTANT:
- FIRST write the explanation, and decide the correct answer from the explanation.
- The correct answer described in the explanation MUST appear verbatim as one of the option texts.
- After generating the options, CHECK if more than one option has isCorrect: true. If so, fix it so that ONLY the option that matches the explanation isCorrect: true and ALL others are false.
- If the correct answer (as described in the explanation) does NOT exist in the options, regenerate the options so that the correct answer is included and marked isCorrect: true.

Return ONLY a JSON array of question objects with this schema:
[
  {
    "text": "...",
    "explanation": "...",
    "options": [
      {"text": "...", "isCorrect": true},
      {"text": "...", "isCorrect": false},
      {"text": "...", "isCorrect": false},
      {"text": "...", "isCorrect": false},
      {"text": "...", "isCorrect": false}
    ],
    "topic": "...",
    "exam": "$examType",
    ${section.isNotEmpty ? '"section": "$section",' : ''}
    "difficulty": "$difficulty",
    "subject": "$subject"
  }
]
''';
  }

  /// Generate questions in batches for large question counts
  Future<List<Map<String, dynamic>>> _generateInBatches({
    required ExamSection examSection,
    required String subject,
    required String subjectId,
    required List<Concept> concepts,
    required int targetQuestionCount,
    required int maxRetries,
  }) async {
    final allQuestions = <Map<String, dynamic>>[];

    // Hard cap per request to avoid server/model failures on very large outputs.
    final batchSize = _maxQuestionsPerRequest;

    int remaining = targetQuestionCount;

    // Try to avoid repeating concepts across batches until we run out.
    final usedConceptNames = <String>{};

    while (remaining > 0) {
      final currentBatchSize = remaining > batchSize ? batchSize : remaining;

      // Pick how many concepts to include in this batch based on requested question
      // quantity, not purely on concept count.
      // Example: 15 questions with target=4 => 4 concepts => [4,4,4,3].
      final desiredConceptCount =
          (currentBatchSize / _targetQuestionsPerConceptInBatch).ceil().clamp(
            1,
            concepts.length,
          );

      // Select distinct concepts for this batch (up to currentBatchSize).
      final batchConcepts = _selectConceptsForBatch(
        concepts: concepts,
        desiredCount: desiredConceptCount,
        usedConceptNames: usedConceptNames,
      );

      // Allocate questions across the selected concepts.
      final perConceptCounts = _splitQuestionCountAcrossConcepts(
        total: currentBatchSize,
        conceptCount: batchConcepts.length,
      );

      final prompt = _buildMultiConceptPrompt(
        examSection: examSection,
        subject: subject,
        concepts: batchConcepts,
        perConceptCounts: perConceptCounts,
      );

      int attempts = 0;
      bool success = false;

      while (attempts < maxRetries && !success) {
        try {
          final systemPrompt =
              'You are an expert Turkish YKS exam question generator. You MUST generate EXACTLY the requested number of questions.';

          final questionList = await _generateOnce(
            systemPrompt: systemPrompt,
            userPrompt: prompt,
            expectedQuestionCount: currentBatchSize,
          );

          if (questionList.length >= currentBatchSize) {
            allQuestions.addAll(questionList.take(currentBatchSize));
            remaining -= currentBatchSize;
            success = true;
          } else {
            attempts++;
            if (attempts >= maxRetries) {
              throw Exception(
                'Batch generated ${questionList.length} questions but $currentBatchSize were requested after $maxRetries attempts.',
              );
            }
          }
        } catch (e) {
          attempts++;
          if (attempts >= maxRetries) {
            rethrow;
          }
          // Wait before retry
          await Future.delayed(Duration(seconds: attempts * 2));
        }
      }

      // Small delay between batches
      if (remaining > 0) {
        await Future.delayed(const Duration(milliseconds: 800));
      }
    }

    return allQuestions;
  }

  List<Concept> _selectConceptsForBatch({
    required List<Concept> concepts,
    required int desiredCount,
    required Set<String> usedConceptNames,
  }) {
    if (concepts.isEmpty) return const [];
    if (desiredCount <= 0) return const [];

    // We want each question to be able to target a different concept if possible.
    // So we pick up to desiredCount distinct concepts.
    final targetConceptCount = desiredCount.clamp(1, concepts.length);

    final fresh = <Concept>[];
    for (final c in concepts) {
      if (!usedConceptNames.contains(c.name)) {
        fresh.add(c);
      }
    }

    // If we've exhausted fresh concepts, allow repeats by resetting the used set.
    if (fresh.length < targetConceptCount) {
      usedConceptNames.clear();
      fresh
        ..clear()
        ..addAll(concepts);
    }

    final selected = _randomSelectConcepts(fresh, targetConceptCount);
    for (final c in selected) {
      usedConceptNames.add(c.name);
    }
    return selected;
  }

  String _difficultyFolderForTemplates(DifficultyLevel difficultyLevel) {
    switch (difficultyLevel) {
      case DifficultyLevel.easy:
        return 'Easy';
      case DifficultyLevel.medium:
        return 'Medium';
      case DifficultyLevel.hard:
        return 'Hard';
    }
  }

  Future<List<Map<String, dynamic>>> _generateOnce({
    required String systemPrompt,
    required String userPrompt,
    required int expectedQuestionCount,
  }) async {
    return _generateOnceOllama(
      systemPrompt: systemPrompt,
      userPrompt: userPrompt,
      expectedQuestionCount: expectedQuestionCount,
    );
  }

  Future<List<Map<String, dynamic>>> _generateOnceOllama({
    required String systemPrompt,
    required String userPrompt,
    required int expectedQuestionCount,
  }) async {
    final ollamaUrl = _effectiveOllamaUrl();

    // Ollama /api/generate expects a single prompt string.
    // We inline the system prompt to preserve strict JSON constraints.
    final combinedPrompt = '$systemPrompt\n\n$userPrompt';

    final requestBody = {
      'model': _ollamaModelId,
      'prompt': combinedPrompt,
      'stream': false,
      'options': {'temperature': 0.3},
    };

    _lastRequestDebugInfo = AIRequestDebugInfo(
      backend: 'ollama',
      url: ollamaUrl,
      model: _ollamaModelId,
      systemPrompt: systemPrompt,
      userPrompt: userPrompt,
      requestBodyJson: jsonEncode(requestBody),
      timestamp: DateTime.now(),
    );

    if (kDebugMode && _debugPrompts && _debugLogRequestsToConsole) {
      debugPrint('===== AI HTTP REQUEST (ollama) =====');
      debugPrint(_lastRequestDebugInfo!.toDisplayString(includePrompts: false));
      debugPrint('===== END AI HTTP REQUEST =====');
    }

    http.Response response;
    try {
      response = await http.post(
        Uri.parse(ollamaUrl),
        headers: const {'Content-Type': 'application/json'},
        body: jsonEncode(requestBody),
      );
    } on SocketException catch (e) {
      throw Exception(
        'Cannot reach Ollama at "$ollamaUrl": $e\n'
        'Common fixes:\n'
        '- If Ollama is running on another PC, ensure it listens on all interfaces: set OLLAMA_HOST=0.0.0.0:11434 and restart Ollama\n'
        '- Allow inbound TCP 11434 in Windows Firewall on the Ollama machine\n'
        '- Ensure the client device is on the same network/VPN and can reach the IPv4 address\n'
        '- If using Android emulator and targeting your dev machine, use http://10.0.2.2:11434 instead of localhost\n',
      );
    } on HttpException catch (e) {
      throw Exception('HTTP error while calling Ollama at "$ollamaUrl": $e');
    } catch (e) {
      throw Exception(
        'Unexpected error while calling Ollama at "$ollamaUrl": $e',
      );
    }

    if (response.statusCode != 200) {
      throw Exception(
        'Ollama generation failed: ${response.statusCode} - ${utf8.decode(response.bodyBytes)}',
      );
    }

    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    if (decoded is! Map) {
      throw Exception('Unexpected Ollama response format: $decoded');
    }

    final content = decoded['response'];
    if (content is! String || content.trim().isEmpty) {
      throw Exception('Ollama returned empty response.');
    }

    final jsonString = _extractJsonArrayString(content);
    final decodedQuestions = _decodeJsonLenient(jsonString);

    if (decodedQuestions is List) {
      return decodedQuestions.cast<Map<String, dynamic>>();
    }

    // Support an alternative top-level object wrapper if the model returns it.
    if (decodedQuestions is Map<String, dynamic>) {
      final questions = decodedQuestions['questions'];
      if (questions is List) {
        return questions.cast<Map<String, dynamic>>();
      }
    }

    throw Exception(
      'Ollama output is not a JSON array (expected $expectedQuestionCount questions).',
    );
  }

  /// Distribute [total] questions across [conceptCount] concepts as evenly as possible.
  /// Example: total=30, conceptCount=10 => [3,3,3,3,3,3,3,3,3,3]
  /// Example: total=7, conceptCount=3 => [3,2,2]
  List<int> _splitQuestionCountAcrossConcepts({
    required int total,
    required int conceptCount,
  }) {
    if (conceptCount <= 0) return const [];
    final base = total ~/ conceptCount;
    final remainder = total % conceptCount;

    return List<int>.generate(
      conceptCount,
      (i) => base + (i < remainder ? 1 : 0),
      growable: false,
    );
  }

  dynamic _decodeJsonLenient(String jsonString) {
    try {
      return jsonDecode(jsonString);
    } on FormatException {
      final cleaned = _cleanUpAlmostJson(jsonString);
      return jsonDecode(cleaned);
    }
  }

  /// Best-effort cleanup for "almost JSON" produced by some chat models.
  /// Handles common issues like trailing commas and missing commas between top-level object properties.
  String _cleanUpAlmostJson(String input) {
    var text = input;

    // Remove BOM / zero-width characters that can break jsonDecode.
    text = text.replaceAll('\uFEFF', '');

    // Remove trailing commas before object/array close.
    text = text.replaceAll(RegExp(r',\s*(?=[}\]])'), '');

    // Heuristic: insert a missing comma between JSON properties when a new "key": starts on the next line.
    // Example:
    //   "difficulty": "Kolay"
    //   "subject": "Türkçe"
    // becomes
    //   "difficulty": "Kolay",
    //   "subject": "Türkçe"
    text = text.replaceAll(
      RegExp(
        r'("\s*(?:[^"\\]|\\.)*"\s*|\btrue\b|\bfalse\b|\bnull\b|\d+(?:\.\d+)?|\]|\})\s*(\r?\n\s*")',
        multiLine: true,
      ),
      r'$1,$2',
    );

    return text;
  }

  /// Extract a JSON array string from model output.
  /// Handles: raw JSON, ```json fenced blocks, and extra surrounding text.
  String _extractJsonArrayString(String content) {
    final fenced = RegExp(
      r'```(?:json)?\s*([\s\S]*?)\s*```',
      multiLine: true,
    ).firstMatch(content);
    final candidate = (fenced != null ? fenced.group(1) : content) ?? content;

    final extracted = _tryExtractFirstCompleteJsonArray(candidate);
    if (extracted == null) {
      throw Exception(
        'Model did not return a complete JSON array. Raw output: $content',
      );
    }
    return extracted;
  }

  /// Tries to extract the first *complete* top-level JSON array from [text].
  /// This avoids naive "first [" / "last ]" slicing (which often breaks when the last ']' belongs to an inner array).
  String? _tryExtractFirstCompleteJsonArray(String text) {
    final start = text.indexOf('[');
    if (start == -1) return null;

    bool inString = false;
    bool escaped = false;
    int depth = 0;
    for (int i = start; i < text.length; i++) {
      final ch = text[i];

      if (inString) {
        if (escaped) {
          escaped = false;
          continue;
        }
        if (ch == r'\\') {
          escaped = true;
          continue;
        }
        if (ch == '"') {
          inString = false;
        }
        continue;
      }

      if (ch == '"') {
        inString = true;
        continue;
      }

      if (ch == '[') {
        depth++;
        continue;
      }

      if (ch == ']') {
        depth--;
        if (depth == 0) {
          return text.substring(start, i + 1).trim();
        }
      }
    }

    // If we reach here, the output likely got truncated before the array closed.
    return null;
  }

  /// Randomly select a subset of concepts
  List<Concept> _randomSelectConcepts(List<Concept> concepts, int count) {
    if (concepts.length <= count) return concepts;

    final random = Random();
    final shuffled = List<Concept>.from(concepts);
    shuffled.shuffle(random);
    return shuffled.take(count).toList();
  }
}
