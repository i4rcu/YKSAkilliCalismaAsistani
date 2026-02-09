import 'package:flutter/material.dart';

import '../models/exam_type.dart';
import '../models/exam.dart';
import '../models/concept.dart';
import '../models/exam_question_config.dart';
import '../services/hybrid_exam_service.dart';
import '../services/exam_config_service.dart';
import '../theme/app_theme.dart';
import 'ai_exam_screen.dart';
import 'concept_selection_screen.dart';
import 'exam_screen.dart';
import 'exam_section_selection_screen.dart';
import 'github_questions_view_screen.dart';
import 'results_screen.dart';
import 'settings_screen.dart';
import 'full_exam_ai_generation_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      extendBody: true,
      backgroundColor: Colors.transparent,
      body: AIBackground(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.only(bottom: 32),
            children: [
              const SizedBox(height: 12),
              Container(
                decoration: AppDecorations.glassCard(
                  context,
                  borderColor: colorScheme.secondary,
                ),
                padding: const EdgeInsets.all(26),
                margin: const EdgeInsets.only(top: 40),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: AppGradients.hero(colorScheme),
                          ),
                          child: Icon(
                            Icons.auto_awesome,
                            size: 32,
                            color: colorScheme.onPrimary,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Text(
                            'Hoş Geldiniz! 👋',
                            style: Theme.of(context).textTheme.headlineSmall,
                          ),
                        ),
                        IconButton(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => const SettingsScreen(),
                              ),
                            );
                          },
                          icon: Icon(
                            Icons.settings,
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Text(
                      'Akıllı çalışma planlayıcınız hazır. Hedeflerinize göre denemeler oluşturun, ilerlemenizi takip edin ve eksiklerinizi kapatın.',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 22),
                  ],
                ),
              ),
              const SizedBox(height: 28),
              _MenuButton(
                icon: Icons.quiz,
                title: 'Deneme Sınavı Başlat',
                subtitle: 'Yeni bir deneme sınavına girin',
                color: colorScheme.primary,
                onTap: () async {
                  // Navigate to exam section selection
                  final examSection = await Navigator.push<ExamSection>(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const ExamSectionSelectionScreen(),
                    ),
                  );

                  if (examSection == null || !context.mounted) return;

                  // Navigate to concept selection
                  final selectedConcepts =
                      await Navigator.push<Map<String, Set<String>>>(
                        context,
                        MaterialPageRoute(
                          builder: (context) =>
                              ConceptSelectionScreen(examSection: examSection),
                        ),
                      );

                  if (selectedConcepts == null || !context.mounted) return;

                  // Show loading dialog with progress
                  showDialog(
                    context: context,
                    barrierDismissible: false,
                    builder: (context) => AlertDialog(
                      content: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const CircularProgressIndicator(),
                          const SizedBox(height: 16),
                          Text(
                            'Sınav hazırlanıyor...\n60% GitHub + 20% AI + 20% Görsel (uygun derslerde)\n(AI soruları GitHub\'a yüklenir)',
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        ],
                      ),
                    ),
                  );

                  try {
                    final hybridService = HybridExamService();

                    // Convert selected concepts to proper format
                    final subjectsWithConcepts = <String, List<Concept>>{};
                    final questionCounts = <String, int>{};

                    // Get all subjects for this exam section
                    final allSubjects =
                        ExamConfigService.getSubjectsForExamSection(
                          examSection,
                        );

                    for (final subjectWithConcepts in allSubjects) {
                      final subjectId = subjectWithConcepts.subject.id;
                      final selectedConceptIds =
                          selectedConcepts[subjectId] ?? {};

                      if (selectedConceptIds.isNotEmpty) {
                        // Get selected concepts
                        final concepts = subjectWithConcepts.concepts
                            .where((c) => selectedConceptIds.contains(c.id))
                            .toList();

                        if (concepts.isNotEmpty) {
                          subjectsWithConcepts[subjectId] = concepts;
                          questionCounts[subjectId] =
                              ExamQuestionConfig.getQuestionCount(
                                examSection,
                                subjectId,
                              );
                        }
                      }
                    }

                    print('🔍 Creating hybrid exam');
                    print('📝 Exam section: ${examSection.displayName}');
                    print('🎯 Subjects: ${subjectsWithConcepts.keys.toList()}');

                    // Create hybrid exam (50% GitHub + 50% AI)
                    final examQuestions = await hybridService
                        .createCompleteHybridExam(
                          examSection: examSection,
                          subjectsWithConcepts: subjectsWithConcepts,
                          questionCounts: questionCounts,
                        );

                    // Combine all questions into one list
                    final allQuestions = examQuestions.values
                        .expand((q) => q)
                        .toList();

                    if (allQuestions.isEmpty) {
                      throw Exception('Hiç soru oluşturulamadı');
                    }

                    // Create exam object
                    final exam = Exam(
                      id: 'hybrid_${DateTime.now().millisecondsSinceEpoch}',
                      name: examSection.displayName,
                      questions: allQuestions,
                      duration: 120,
                      createdAt: DateTime.now(),
                    );

                    print(
                      '✅ Hybrid exam created with ${exam.questions.length} questions',
                    );

                    if (context.mounted) {
                      Navigator.pop(context); // Close loading dialog
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => ExamScreen(customExam: exam),
                        ),
                      );
                    }
                  } catch (e) {
                    print('❌ Error creating hybrid exam: $e');
                    if (context.mounted) {
                      Navigator.pop(context); // Close loading dialog
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Sınav oluşturulurken hata: $e'),
                          backgroundColor: Colors.red,
                        ),
                      );
                    }
                  }
                },
              ),
              _MenuButton(
                icon: Icons.auto_awesome,
                title: 'AI ile Tam Sınav Oluştur',
                subtitle:
                    'Tüm dersler için AI ile soru üret ve GitHub\'a yükle',
                color: const Color(0xFFFF6B6B),
                onTap: () async {
                  // Navigate to exam section selection
                  final examSection = await Navigator.push<ExamSection>(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const ExamSectionSelectionScreen(),
                    ),
                  );

                  if (examSection == null || !context.mounted) return;

                  // Navigate to full exam AI generation
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) =>
                          FullExamAIGenerationScreen(examSection: examSection),
                    ),
                  );
                },
              ),
              _MenuButton(
                icon: Icons.analytics,
                title: 'Sınav Sonuçlarım',
                subtitle: 'Geçmiş sınav sonuçlarınızı görüntüleyin',
                color: colorScheme.tertiary,
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const ResultsScreen(),
                    ),
                  );
                },
              ),
              _MenuButton(
                icon: Icons.psychology,
                title: 'Kişiselleştirilmiş Deneme',
                subtitle: 'Kendi denemeni oluştur',
                color: colorScheme.secondary,
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const AIExamScreen(),
                    ),
                  );
                },
              ),
              _MenuButton(
                icon: Icons.cloud_download,
                title: 'Soru Bankası',
                subtitle: 'Derslere göre soruları görüntüle ve ara',
                color: colorScheme.inversePrimary,
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const GitHubQuestionsViewScreen(),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MenuButton extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;

  const _MenuButton({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Container(
      margin: const EdgeInsets.only(bottom: 18),
      decoration: AppDecorations.glassCard(context, borderColor: color),
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 22),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: AppGradients.tile(color),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Icon(icon, size: 28, color: Colors.white),
              ),
              const SizedBox(width: 20),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: Theme.of(
                        context,
                      ).textTheme.titleLarge?.copyWith(fontSize: 18),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      subtitle,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.arrow_forward_ios_rounded,
                color: scheme.onSurfaceVariant,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
