import 'package:flutter/material.dart';
import '../models/exam_type.dart';
import '../models/subject_with_concepts.dart';
import '../models/exam_question_config.dart';
import '../services/exam_config_service.dart';
import '../services/ai_question_generator_service.dart';
import '../services/github_storage_service.dart';
import '../theme/app_theme.dart';

class FullExamAIGenerationScreen extends StatefulWidget {
  final ExamSection examSection;

  const FullExamAIGenerationScreen({super.key, required this.examSection});

  @override
  State<FullExamAIGenerationScreen> createState() =>
      _FullExamAIGenerationScreenState();
}

class _FullExamAIGenerationScreenState
    extends State<FullExamAIGenerationScreen> {
  final _aiService = AIQuestionGeneratorService();
  final _storageService = GitHubStorageService();

  bool _isGenerating = false;
  String? _errorMessage;
  final Map<String, GenerationStatus> _subjectStatus = {};
  List<SubjectWithConcepts> _subjects = [];
  int _currentSubjectIndex = 0;
  int _totalQuestions = 0;
  int _generatedQuestions = 0;

  @override
  void initState() {
    super.initState();
    _loadSubjects();
  }

  void _loadSubjects() {
    _subjects = ExamConfigService.getSubjectsForExamSection(widget.examSection);

    // Initialize status for each subject
    for (var subject in _subjects) {
      _subjectStatus[subject.subject.id] = GenerationStatus.pending;
    }

    // Calculate total questions
    _totalQuestions = ExamQuestionConfig.getTotalQuestionCount(
      widget.examSection,
    );
  }

  Future<void> _generateAllSubjects() async {
    setState(() {
      _isGenerating = true;
      _errorMessage = null;
      _currentSubjectIndex = 0;
      _generatedQuestions = 0;
    });

    for (int i = 0; i < _subjects.length; i++) {
      setState(() {
        _currentSubjectIndex = i;
      });

      final subjectWithConcepts = _subjects[i];
      final subjectId = subjectWithConcepts.subject.id;
      final subjectName = subjectWithConcepts.subject.name;

      // Update status to generating
      setState(() {
        _subjectStatus[subjectId] = GenerationStatus.generating;
      });

      try {
        // Get question count for this subject
        final questionCount = ExamQuestionConfig.getQuestionCount(
          widget.examSection,
          subjectId,
        );

        if (questionCount == 0) {
          setState(() {
            _subjectStatus[subjectId] = GenerationStatus.skipped;
          });
          continue;
        }

        // Generate questions for this subject
        final questions = await _aiService.generateQuestions(
          examSection: widget.examSection,
          subject: subjectName,
          subjectId: subjectId,
          concepts: subjectWithConcepts.concepts,
          questionCount: questionCount,
          persistToLocalTemplates: true,
        );

        // Upload to GitHub
        await _storageService.uploadQuestions(
          examSection: widget.examSection,
          subject: subjectName,
          questions: questions,
        );

        setState(() {
          _subjectStatus[subjectId] = GenerationStatus.completed;
          _generatedQuestions += questionCount;
        });

        // Small delay between subjects to avoid rate limiting
        await Future.delayed(const Duration(seconds: 2));
      } catch (e) {
        setState(() {
          _subjectStatus[subjectId] = GenerationStatus.failed;
          _errorMessage = 'Hata ($subjectName): $e';
        });

        // Ask user if they want to continue
        final shouldContinue = await _showErrorDialog(
          subjectName,
          e.toString(),
        );
        if (!shouldContinue) {
          setState(() {
            _isGenerating = false;
          });
          return;
        }
      }
    }

    setState(() {
      _isGenerating = false;
    });

    // Show completion dialog
    if (mounted) {
      _showCompletionDialog();
    }
  }

  Future<bool> _showErrorDialog(String subjectName, String error) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hata Oluştu'),
        content: Text(
          '$subjectName dersi için sorular oluşturulurken hata:\n\n$error\n\nDevam etmek istiyor musunuz?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Durdur'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Devam Et'),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  void _showCompletionDialog() {
    final completed = _subjectStatus.values
        .where((s) => s == GenerationStatus.completed)
        .length;
    final failed = _subjectStatus.values
        .where((s) => s == GenerationStatus.failed)
        .length;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Tamamlandı! 🎉'),
        content: Text(
          'Soru üretimi tamamlandı!\n\n'
          '✅ Başarılı: $completed ders\n'
          '❌ Başarısız: $failed ders\n'
          '📝 Toplam Soru: $_generatedQuestions\n\n'
          'Sorular GitHub\'a yüklendi.',
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context); // Close dialog
              Navigator.pop(context); // Go back to previous screen
            },
            child: const Text('Tamam'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      extendBody: true,
      backgroundColor: Colors.transparent,
      body: AIBackground(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: SafeArea(
          child: Column(
            children: [
              const SizedBox(height: 12),
              // Header
              Container(
                decoration: AppDecorations.glassCard(
                  context,
                  borderColor: colorScheme.secondary,
                ),
                padding: const EdgeInsets.all(26),
                margin: const EdgeInsets.only(top: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        IconButton(
                          onPressed: _isGenerating
                              ? null
                              : () => Navigator.pop(context),
                          icon: Icon(
                            Icons.arrow_back,
                            color: colorScheme.onSurface,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Tam Sınav Oluştur (AI)',
                                style: Theme.of(
                                  context,
                                ).textTheme.headlineSmall,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                widget.examSection.displayName,
                                style: Theme.of(context).textTheme.bodyMedium
                                    ?.copyWith(
                                      color: colorScheme.secondary,
                                      fontWeight: FontWeight.bold,
                                    ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    // Progress info
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: colorScheme.surface.withOpacity(0.3),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: colorScheme.secondary.withOpacity(0.3),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _buildStatItem(
                            context,
                            'Dersler',
                            '${_subjects.length}',
                            Icons.book,
                          ),
                          _buildStatItem(
                            context,
                            'Toplam Soru',
                            '$_totalQuestions',
                            Icons.quiz,
                          ),
                          _buildStatItem(
                            context,
                            'Üretilen',
                            '$_generatedQuestions',
                            Icons.check_circle,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Content
              Expanded(
                child: Container(
                  decoration: AppDecorations.glassCard(context),
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Dersler',
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(
                              color: colorScheme.secondary,
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                      const SizedBox(height: 16),

                      // Subject list
                      Expanded(
                        child: ListView.builder(
                          itemCount: _subjects.length,
                          itemBuilder: (context, index) {
                            final subjectWithConcepts = _subjects[index];
                            final subject = subjectWithConcepts.subject;
                            final status =
                                _subjectStatus[subject.id] ??
                                GenerationStatus.pending;
                            final questionCount =
                                ExamQuestionConfig.getQuestionCount(
                                  widget.examSection,
                                  subject.id,
                                );

                            return _SubjectStatusCard(
                              subject: subject.name,
                              conceptCount: subjectWithConcepts.concepts.length,
                              questionCount: questionCount,
                              status: status,
                              isActive:
                                  _isGenerating &&
                                  _currentSubjectIndex == index,
                              colorScheme: colorScheme,
                            );
                          },
                        ),
                      ),

                      if (_errorMessage != null) ...[
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.red.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.red),
                          ),
                          child: Text(
                            _errorMessage!,
                            style: const TextStyle(color: Colors.red),
                          ),
                        ),
                      ],

                      const SizedBox(height: 16),

                      // Generate button
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: _isGenerating
                              ? null
                              : _generateAllSubjects,
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            backgroundColor: colorScheme.primary,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: _isGenerating
                              ? Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const SizedBox(
                                      height: 20,
                                      width: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        valueColor:
                                            AlwaysStoppedAnimation<Color>(
                                              Colors.white,
                                            ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Text(
                                      'Oluşturuluyor... (${_currentSubjectIndex + 1}/${_subjects.length})',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                )
                              : Text(
                                  'Tüm Dersleri Oluştur ve GitHub\'a Yükle',
                                  style: TextStyle(
                                    color: colorScheme.onPrimary,
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatItem(
    BuildContext context,
    String label,
    String value,
    IconData icon,
  ) {
    final colorScheme = Theme.of(context).colorScheme;
    return Column(
      children: [
        Icon(icon, color: colorScheme.secondary, size: 24),
        const SizedBox(height: 4),
        Text(
          value,
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            color: colorScheme.onSurface,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: Theme.of(
            context,
          ).textTheme.bodySmall?.copyWith(color: colorScheme.onSurfaceVariant),
        ),
      ],
    );
  }
}

class _SubjectStatusCard extends StatelessWidget {
  final String subject;
  final int conceptCount;
  final int questionCount;
  final GenerationStatus status;
  final bool isActive;
  final ColorScheme colorScheme;

  const _SubjectStatusCard({
    required this.subject,
    required this.conceptCount,
    required this.questionCount,
    required this.status,
    required this.isActive,
    required this.colorScheme,
  });

  @override
  Widget build(BuildContext context) {
    final statusColor = _getStatusColor();
    final statusIcon = _getStatusIcon();

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isActive
            ? colorScheme.primary.withOpacity(0.1)
            : colorScheme.surface.withOpacity(0.3),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isActive ? colorScheme.primary : statusColor.withOpacity(0.3),
          width: isActive ? 2 : 1,
        ),
      ),
      child: Row(
        children: [
          Icon(statusIcon, color: statusColor, size: 32),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  subject,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: colorScheme.onSurface,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '$conceptCount konu • $questionCount soru',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          if (isActive)
            const SizedBox(
              height: 20,
              width: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
        ],
      ),
    );
  }

  Color _getStatusColor() {
    switch (status) {
      case GenerationStatus.pending:
        return Colors.grey;
      case GenerationStatus.generating:
        return Colors.blue;
      case GenerationStatus.completed:
        return Colors.green;
      case GenerationStatus.failed:
        return Colors.red;
      case GenerationStatus.skipped:
        return Colors.orange;
    }
  }

  IconData _getStatusIcon() {
    switch (status) {
      case GenerationStatus.pending:
        return Icons.schedule;
      case GenerationStatus.generating:
        return Icons.autorenew;
      case GenerationStatus.completed:
        return Icons.check_circle;
      case GenerationStatus.failed:
        return Icons.error;
      case GenerationStatus.skipped:
        return Icons.skip_next;
    }
  }
}

enum GenerationStatus { pending, generating, completed, failed, skipped }
