import 'package:flutter/material.dart';

import '../models/exam_type.dart';
import '../services/exam_config_service.dart';
import '../theme/app_theme.dart';
import 'exam_section_selection_screen.dart';
import 'personalized_ai_generation_progress_screen.dart';

class AIExamScreen extends StatefulWidget {
  const AIExamScreen({super.key});

  @override
  State<AIExamScreen> createState() => _AIExamScreenState();
}

class _AIExamScreenState extends State<AIExamScreen> {
  ExamSection? _examSection;

  final Map<String, bool> _selectedSubjects = {};
  int questionCount = 40;

  @override
  void initState() {
    super.initState();
    // Wait until the user selects an exam section.
  }

  void _setExamSection(ExamSection section) {
    final subjects = ExamConfigService.getSubjectsForExamSection(section);
    final subjectIds = subjects.map((s) => s.subject.id).toList();

    setState(() {
      _examSection = section;
      _selectedSubjects
        ..clear()
        ..addEntries(subjectIds.map((id) => MapEntry(id, false)));
    });
  }

  Future<void> _generateAIExam() async {
    final section = _examSection;
    if (section == null) return;

    final selected = _selectedSubjects.entries
      .where((e) => e.value)
      .map((e) => e.key)
      .toList();

    if (selected.isEmpty) {
      final colorScheme = Theme.of(context).colorScheme;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Lütfen en az bir ders seçin'),
          backgroundColor: colorScheme.error,
        ),
      );
      return;
    }

    if (!mounted) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => PersonalizedAIGenerationProgressScreen(
          examSection: section,
          selectedSubjectIds: selected,
          totalQuestionCount: questionCount,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final section = _examSection;
    final availableSubjects = section == null
        ? const []
        : ExamConfigService.getSubjectsForExamSection(section);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Kişiselleştirilmiş Deneme'),
      ),
      body: AIBackground(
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
                        padding: const EdgeInsets.all(18),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: AppGradients.hero(colorScheme),
                              ),
                              child: Icon(
                                Icons.auto_awesome,
                                color: colorScheme.onPrimary,
                                size: 26,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'AI Destekli Deneme',
                                    style: theme.textTheme.titleMedium
                                        ?.copyWith(fontWeight: FontWeight.w700),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Eksik derslerinize odaklı özel bir deneme oluşturun',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),

                      Container(
                        decoration: AppDecorations.glassCard(
                          context,
                          borderColor: colorScheme.primary,
                        ),
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Sınav Türü ve Zorluk',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    section == null
                                        ? 'Seçilmedi'
                                        : '${section.displayName} • ${section.difficultyLevel.displayName}',
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      color: colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                                TextButton.icon(
                                  onPressed: () async {
                                    final result = await Navigator.push<ExamSection>(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => const ExamSectionSelectionScreen(),
                                      ),
                                    );
                                    if (result != null) {
                                      _setExamSection(result);
                                    }
                                  },
                                  icon: const Icon(Icons.tune, size: 18),
                                  label: const Text('Seç'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),

                      Container(
                        decoration: AppDecorations.glassCard(
                          context,
                          borderColor: colorScheme.primary,
                        ),
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Soru Sayısı',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Slider(
                              value: questionCount.toDouble(),
                              min: 10,
                              activeColor: Colors.blue,
                              max: 1000,
                              divisions: 99,
                              label: questionCount.toString(),
                              onChanged: (value) {
                                setState(() {
                                  questionCount = value.toInt();
                                });
                              },
                            ),
                            Align(
                              alignment: Alignment.centerRight,
                              child: Text(
                                '$questionCount Soru',
                                style: theme.textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  color: colorScheme.secondary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                      Text(
                        'Çalışmak İstediğiniz Dersler',
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 12),

                      if (section == null)
                        Container(
                          decoration: AppDecorations.glassCard(
                            context,
                            borderColor: colorScheme.outline,
                          ),
                          padding: const EdgeInsets.all(16),
                          child: Text(
                            'Önce sınav türünü seçin.',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        )
                      else
                        ...availableSubjects.map((subjectWithConcepts) {
                          final subject = subjectWithConcepts.subject;
                          final isChecked = _selectedSubjects[subject.id] ?? false;
                          return Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            decoration: AppDecorations.glassCard(
                              context,
                              borderColor: colorScheme.outline,
                            ),
                            child: CheckboxListTile(
                              title: Text(
                                subject.name,
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              subtitle: Text(
                                subject.category,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: Colors.blue,
                                ),
                              ),
                              activeColor: Colors.blue,
                              checkColor: Colors.white,
                              value: isChecked,
                              onChanged: (value) {
                                setState(() {
                                  _selectedSubjects[subject.id] = value ?? false;
                                });
                              },
                            ),
                          );
                        }),

                      const SizedBox(height: 18),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          backgroundColor: Colors.blue,
                        ),
                        onPressed: section == null ? null : _generateAIExam,
                        icon: const Icon(
                          Icons.auto_awesome,
                          color: Colors.white,
                        ),
                        label: const Text(
                          'Deneme Oluştur',
                          style: TextStyle(color: Colors.white),
                        ),
                      ),
                      const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
