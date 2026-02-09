import 'package:flutter/material.dart';

import '../services/github_question_service.dart';
import '../services/exam_service.dart';
import '../theme/app_theme.dart';

class GitHubStatsScreen extends StatefulWidget {
  const GitHubStatsScreen({super.key});

  @override
  State<GitHubStatsScreen> createState() => _GitHubStatsScreenState();
}

class _GitHubStatsScreenState extends State<GitHubStatsScreen> {
  final GitHubQuestionService _githubService = GitHubQuestionService();
  late final ExamService _examService;

  Map<String, int> subjectQuestionCounts = {};
  Map<String, int> subjectTotals = {};
  bool isLoading = true;
  int totalQuestions = 0;

  @override
  void initState() {
    super.initState();
    _examService = ExamService();
    _loadGitHubStats();
  }

  Future<void> _loadGitHubStats() async {
    if (!mounted) return;

    setState(() {
      isLoading = true;
    });

    // Run in background to avoid blocking UI
    Future.microtask(() async {
      final subjects = _examService.getSubjects();
      final counts = <String, int>{};
      final subjectSums = <String, int>{};
      var total = 0;

      // Load all subjects in parallel (no batching needed - network is async)
      final futures = <Future<void>>[];

      for (var subject in subjects) {
        futures.add(
          Future(() async {
            try {
              final questions = await _githubService.getQuestionsForTopic(
                subject.id,
                1000,
              );
              counts[subject.id] = questions.length;
            } catch (e) {
              counts[subject.id] = 0;
            }
          }),
        );
      }

      // Wait for all to complete
      await Future.wait(futures);

      // Calculate subject totals
      for (var subject in subjects) {
        final subjectTotal = counts[subject.id] ?? 0;
        subjectSums[subject.name] = subjectTotal;
        total += subjectTotal;
      }

      if (mounted) {
        setState(() {
          subjectQuestionCounts = counts;
          subjectTotals = subjectSums;
          totalQuestions = total;
          isLoading = false;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final subjects = _examService.getSubjects();

    return Scaffold(
      extendBody: true,
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('GitHub Soru Bankası İstatistikleri'),
        actions: [
          IconButton(
            icon: Icon(Icons.refresh, color: colorScheme.secondary),
            onPressed: _loadGitHubStats,
            tooltip: 'Yenile',
          ),
        ],
      ),
      body: Stack(
        children: [
          AIBackground(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: SafeArea(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      decoration: AppDecorations.glassCard(
                        context,
                        borderColor: colorScheme.secondary,
                      ),
                      padding: const EdgeInsets.all(22),
                      child: Column(
                        children: [
                          Icon(
                            Icons.cloud_done,
                            size: 44,
                            color: colorScheme.secondary,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Toplam Soru Sayısı',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            totalQuestions.toString(),
                            style: theme.textTheme.displaySmall?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            '${subjects.length} Ders',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 22),
                    Text(
                      'Derslere Göre Dağılım',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 12),
                    ...subjects.map((subject) {
                      final subjectTotal = subjectTotals[subject.name] ?? 0;
                      final badgeBg = subjectTotal > 0
                          ? colorScheme.tertiary.withAlpha(50)
                          : colorScheme.surfaceContainerHighest.withAlpha(110);
                      final badgeFg = subjectTotal > 0
                          ? colorScheme.tertiary
                          : colorScheme.onSurfaceVariant;

                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: AppDecorations.glassCard(
                          context,
                          borderColor: colorScheme.outline,
                        ),
                        child: ListTile(
                          title: Text(
                            subject.name,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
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
                              color: badgeBg,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              '$subjectTotal soru',
                              style: theme.textTheme.labelMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: badgeFg,
                              ),
                            ),
                          ),
                        ),
                      );
                    }),
                    const SizedBox(height: 18),
                    Container(
                      decoration: AppDecorations.glassCard(
                        context,
                        borderColor: colorScheme.primary,
                      ),
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          Icon(Icons.info_outline, color: colorScheme.primary),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'Bu sorular GitHub\'dan yüklenir ve tüm kullanıcılar bu soruları çözebilir.',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
          ),

          // Loading indicator overlay
          if (isLoading)
            Container(
              color: colorScheme.surface.withAlpha(220),
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircularProgressIndicator(color: colorScheme.secondary),
                    SizedBox(height: 16),
                    Text(
                      'GitHub\'dan soru sayıları yükleniyor...',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurface,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
