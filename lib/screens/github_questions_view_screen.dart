import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../models/question.dart';
import '../models/subject.dart';
import '../services/exam_service.dart';
import '../services/github_question_service.dart';
import '../theme/app_theme.dart';

class GitHubQuestionsViewScreen extends StatefulWidget {
  const GitHubQuestionsViewScreen({super.key});

  @override
  State<GitHubQuestionsViewScreen> createState() =>
      _GitHubQuestionsViewScreenState();
}

class _GitHubQuestionsViewScreenState extends State<GitHubQuestionsViewScreen> {
  final GitHubQuestionService _githubService = GitHubQuestionService();
  late final ExamService _examService;

  List<Subject> subjects = [];
  Subject? selectedSubject;
  Map<String, List<Question>> subjectQuestions = {};
  bool isLoading = false;
  String searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _examService = ExamService();
    subjects = _examService.getSubjects();
  }

  Future<void> _loadSubjectQuestions(Subject subject) async {
    setState(() {
      isLoading = true;
      selectedSubject = subject;
      subjectQuestions.clear();
    });

    try {
      final questions = await _githubService.getQuestionsForTopic(
        subject.id,
        5000,
      );

      if (questions.isNotEmpty) {
        subjectQuestions[subject.name] = questions;
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Ders soruları yüklenirken hata: $e');
      }
    }

    if (mounted) {
      setState(() {
        isLoading = false;
      });
    }
  }

  List<Question> _getFilteredQuestions(List<Question> questions) {
    if (searchQuery.isEmpty) {
      return questions;
    }

    return questions.where((q) {
      return q.questionText.toLowerCase().contains(searchQuery.toLowerCase());
    }).toList();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      extendBody: true,
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('GitHub Soru Bankası'),
        actions: [
          if (selectedSubject != null)
            IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: () => _loadSubjectQuestions(selectedSubject!),
              color: colorScheme.secondary,
            ),
        ],
      ),
      body: AIBackground(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: SafeArea(
          child: Column(
            children: [
              Container(
                decoration: AppDecorations.glassCard(
                  context,
                  borderColor: colorScheme.outline,
                ),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Ders Seçin:',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: subjects.map((subject) {
                        final isSelected = selectedSubject?.id == subject.id;
                        return ChoiceChip(
                          label: Text(subject.name),
                          selected: isSelected,
                          onSelected: (selected) {
                            if (selected) {
                              _loadSubjectQuestions(subject);
                            }
                          },
                          labelStyle: theme.textTheme.labelLarge?.copyWith(
                            fontWeight: isSelected
                                ? FontWeight.w800
                                : FontWeight.w600,
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
              if (selectedSubject != null && subjectQuestions.isNotEmpty) ...[
                const SizedBox(height: 12),
                Container(
                  decoration: AppDecorations.glassCard(
                    context,
                    borderColor: colorScheme.outline,
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  child: TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      hintText: 'Soru ara...',
                      prefixIcon: Icon(
                        Icons.search,
                        color: colorScheme.secondary,
                      ),
                      suffixIcon: searchQuery.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear),
                              onPressed: () {
                                _searchController.clear();
                                setState(() {
                                  searchQuery = '';
                                });
                              },
                            )
                          : null,
                      border: InputBorder.none,
                      filled: true,
                      fillColor: colorScheme.surfaceContainerHighest.withAlpha(
                        40,
                      ),
                    ),
                    onChanged: (value) {
                      setState(() {
                        searchQuery = value;
                      });
                    },
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Expanded(child: _buildContent(theme, colorScheme)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildContent(ThemeData theme, ColorScheme colorScheme) {
    if (selectedSubject == null) {
      return Center(
        child: Container(
          decoration: AppDecorations.glassCard(
            context,
            borderColor: colorScheme.outline,
          ),
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.school, size: 56, color: colorScheme.onSurfaceVariant),
              const SizedBox(height: 12),
              Text(
                'Yukarıdan bir ders seçin',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    if (isLoading) {
      return Center(
        child: Container(
          decoration: AppDecorations.glassCard(
            context,
            borderColor: colorScheme.secondary,
          ),
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(color: colorScheme.secondary),
              const SizedBox(height: 12),
              Text(
                'Sorular yükleniyor...',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (subjectQuestions.isEmpty) {
      return Center(
        child: Container(
          decoration: AppDecorations.glassCard(
            context,
            borderColor: colorScheme.outline,
          ),
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.cloud_off,
                size: 56,
                color: colorScheme.onSurfaceVariant,
              ),
              const SizedBox(height: 12),
              Text(
                'GitHub\'da ${selectedSubject!.name} için henüz soru yok',
                style: theme.textTheme.bodyMedium,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    int totalQuestions = subjectQuestions.values.fold(
      0,
      (sum, list) => sum + list.length,
    );

    return ListView(
      children: [
        Container(
          margin: const EdgeInsets.only(bottom: 12),
          decoration: AppDecorations.glassCard(
            context,
            borderColor: colorScheme.secondary,
          ),
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Icon(Icons.library_books, size: 44, color: colorScheme.secondary),
              const SizedBox(height: 8),
              Text(
                selectedSubject!.name,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Toplam $totalQuestions soru',
                style: theme.textTheme.bodyMedium,
              ),
            ],
          ),
        ),
        ...subjectQuestions.entries.map((entry) {
          final topic = entry.key;
          final questions = _getFilteredQuestions(entry.value);

          if (questions.isEmpty && searchQuery.isNotEmpty) {
            return const SizedBox.shrink();
          }

          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            decoration: AppDecorations.glassCard(
              context,
              borderColor: colorScheme.outline,
            ),
            child: Theme(
              data: theme.copyWith(dividerColor: Colors.transparent),
              child: ExpansionTile(
                leading: CircleAvatar(
                  backgroundColor: colorScheme.secondary,
                  child: Text(
                    questions.length.toString(),
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: colorScheme.onSecondary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                title: Text(
                  topic,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                subtitle: Text(
                  '${questions.length} soru',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                children: questions.map((q) {
                  final difficultyColor = _getDifficultyColor(
                    colorScheme,
                    q.difficulty,
                  );
                  final difficultyFg = _foregroundFor(difficultyColor);
                  return Container(
                    margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                    decoration: AppDecorations.glassCard(
                      context,
                      borderColor: colorScheme.outline,
                    ),
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: difficultyColor,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            'Zorluk: ${q.difficulty}/3',
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: difficultyFg,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          q.questionText,
                          style: theme.textTheme.bodyLarge?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 12),
                        ...q.options.asMap().entries.map((optEntry) {
                          final index = optEntry.key;
                          final option = optEntry.value;
                          final isCorrect = index == q.correctAnswer;
                          final letter = String.fromCharCode(65 + index);
                          final optionBorder = isCorrect
                              ? colorScheme.tertiary
                              : colorScheme.outline.withAlpha(140);
                          final optionBg = isCorrect
                              ? colorScheme.tertiary.withAlpha(35)
                              : colorScheme.surfaceContainerHighest.withAlpha(
                                  22,
                                );

                          return Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: optionBg,
                              border: Border.all(
                                color: optionBorder,
                                width: isCorrect ? 2 : 1,
                              ),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 26,
                                  height: 26,
                                  decoration: BoxDecoration(
                                    color: isCorrect
                                        ? colorScheme.tertiary
                                        : colorScheme.surfaceContainerHighest,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Center(
                                    child: Text(
                                      letter,
                                      style: theme.textTheme.labelSmall
                                          ?.copyWith(
                                            color: isCorrect
                                                ? colorScheme.onTertiary
                                                : colorScheme.onSurface,
                                            fontWeight: FontWeight.w800,
                                          ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    option,
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      fontWeight: isCorrect
                                          ? FontWeight.w700
                                          : FontWeight.w500,
                                    ),
                                  ),
                                ),
                                if (isCorrect)
                                  Icon(
                                    Icons.check_circle,
                                    color: colorScheme.tertiary,
                                    size: 20,
                                  ),
                              ],
                            ),
                          );
                        }),
                        if (q.explanation != null &&
                            q.explanation!.isNotEmpty) ...[
                          const Divider(height: 24),
                          Container(
                            decoration: AppDecorations.glassCard(
                              context,
                              borderColor: colorScheme.secondary,
                            ),
                            padding: const EdgeInsets.all(12),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  Icons.lightbulb_outline,
                                  color: colorScheme.secondary,
                                  size: 20,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Açıklama:',
                                        style: theme.textTheme.labelLarge
                                            ?.copyWith(
                                              fontWeight: FontWeight.w800,
                                            ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        q.explanation!,
                                        style: theme.textTheme.bodySmall,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  );
                }).toList(),
              ),
            ),
          );
        }),
        const SizedBox(height: 20),
      ],
    );
  }

  static Color _foregroundFor(Color bg) {
    final brightness = ThemeData.estimateBrightnessForColor(bg);
    return brightness == Brightness.dark ? Colors.white : Colors.black;
  }

  Color _getDifficultyColor(ColorScheme colorScheme, int difficulty) {
    switch (difficulty) {
      case 1:
        return colorScheme.tertiary; // Easy - Green
      case 2:
        return colorScheme.secondary; // Medium - Yellow/Orange
      case 3:
        return colorScheme.error; // Hard - Red
      default:
        return colorScheme.onSurfaceVariant.withAlpha(160);
    }
  }
}
