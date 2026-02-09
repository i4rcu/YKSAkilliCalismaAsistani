import 'package:flutter/material.dart';

import '../services/ai_question_service.dart';
import '../services/exam_service.dart';
import '../services/github_question_service.dart';
import '../theme/app_theme.dart';

class UploadToGitHubScreen extends StatefulWidget {
  const UploadToGitHubScreen({super.key});

  @override
  State<UploadToGitHubScreen> createState() => _UploadToGitHubScreenState();
}

class _UploadToGitHubScreenState extends State<UploadToGitHubScreen> {
  final GitHubQuestionService _githubService = GitHubQuestionService();
  final AIQuestionService _aiService = AIQuestionService();
  late final ExamService _examService;

  Map<String, int> localCounts = {};
  Map<String, int> uploadResults = {};
  bool isLoading = true;
  bool isUploading = false;
  int totalLocal = 0;
  int totalUploaded = 0;

  @override
  void initState() {
    super.initState();
    _examService = ExamService();
    _loadLocalQuestions();
  }

  Future<void> _loadLocalQuestions() async {
    setState(() {
      isLoading = true;
    });

    final subjects = _examService.getSubjects();
    final counts = <String, int>{};
    var total = 0;

    for (var subject in subjects) {
      final questions = await _aiService.getStoredAIQuestions(subject.id);
      if (questions.isNotEmpty) {
        counts[subject.id] = questions.length;
        total += questions.length;
      }
    }

    setState(() {
      localCounts = counts;
      totalLocal = total;
      isLoading = false;
    });
  }

  Future<void> _uploadAllToGitHub() async {
    print('--- [UPLOAD TO GITHUB BUTTON PRESSED] ---');
    if (localCounts.isEmpty) {
      final colorScheme = Theme.of(context).colorScheme;
      print('No local questions to upload.');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Yüklenecek soru bulunamadı!'),
          backgroundColor: colorScheme.secondary,
        ),
      );
      return;
    }

    setState(() {
      isUploading = true;
      uploadResults = {};
      totalUploaded = 0;
    });

    final subjects = _examService.getSubjects();
    var successCount = 0;

    print('Starting upload for ${subjects.length} subjects.');
    for (var subject in subjects) {
      if (!localCounts.containsKey(subject.id)) {
        print('Skipping subject ${subject.name} (no local questions).');
        continue;
      }

      final questions = await _aiService.getStoredAIQuestions(subject.id);
      print('Subject: ${subject.name}, Questions found: ${questions.length}');
      if (questions.isEmpty) {
        print('No questions to upload for ${subject.name}.');
        continue;
      }

      print('Uploading ${questions.length} questions for ${subject.name}...');
      final success = await _githubService.uploadQuestionsToGitHub(
        subject.id,
        questions,
        mergeWithExisting: true, // Mevcut sorularla birleştir
      );

      if (success) {
        print('Upload successful for ${subject.name}.');
        successCount++;
        setState(() {
          uploadResults[subject.id] = questions.length;
          totalUploaded += questions.length;
        });
      } else {
        print('Upload failed for ${subject.name}.');
      }

      // Rate limit için bekleme
      await Future.delayed(const Duration(seconds: 2));
    }

    setState(() {
      isUploading = false;
    });

    print('Upload process finished. $successCount subjects uploaded.');
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('✅ $successCount ders GitHub\'a yüklendi!'),
          backgroundColor: Theme.of(context).colorScheme.tertiary,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final subjects = _examService.getSubjects();

    return Scaffold(
      extendBody: true,
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('GitHub\'a Toplu Yükleme')),
      body: isLoading
          ? const AIBackground(
              child: Center(child: CircularProgressIndicator()),
            )
          : AIBackground(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: SafeArea(
                child: Column(
                  children: [
                    Container(
                      decoration: AppDecorations.glassCard(
                        context,
                        borderColor: colorScheme.secondary,
                      ),
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        children: [
                          Icon(
                            Icons.cloud_upload,
                            size: 44,
                            color: colorScheme.secondary,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'Yerel Soru Sayısı',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            totalLocal.toString(),
                            style: theme.textTheme.displaySmall?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          if (isUploading) ...[
                            const SizedBox(height: 14),
                            CircularProgressIndicator(
                              color: colorScheme.secondary,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Yükleniyor: $totalUploaded / $totalLocal',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: isUploading ? null : _uploadAllToGitHub,
                        icon: const Icon(Icons.cloud_upload),
                        label: const Text('Tüm Soruları GitHub\'a Yükle'),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Expanded(
                      child: ListView(
                        children: subjects
                            .where((subject) => localCounts.containsKey(subject.id))
                            .map((subject) {
                          final count = localCounts[subject.id] ?? 0;
                          final uploaded = uploadResults[subject.id];
                          final isDone = uploaded != null;
                          final iconColor = isDone
                              ? colorScheme.tertiary
                              : colorScheme.secondary;
                          final pillBg = isDone
                              ? colorScheme.tertiary.withAlpha(50)
                              : colorScheme.secondary.withAlpha(50);

                          return Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            decoration: AppDecorations.glassCard(
                              context,
                              borderColor: colorScheme.outline,
                            ),
                            child: ListTile(
                              leading: Icon(
                                isDone
                                    ? Icons.check_circle
                                    : Icons.pending_actions,
                                color: iconColor,
                              ),
                              title: Text(subject.name),
                              subtitle: Text(
                                subject.category,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                              trailing: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: pillBg,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  isDone ? '✅ $count' : '$count soru',
                                  style: theme.textTheme.labelMedium?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    color: iconColor,
                                  ),
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
