import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:uuid/uuid.dart';

import '../models/exam.dart';
import '../models/exam_type.dart';
import '../models/question.dart';
import '../models/subject_with_concepts.dart';
import '../services/ai_question_generator_service.dart';
import '../services/exam_service.dart';
import '../services/exam_config_service.dart';
import '../services/github_storage_service.dart';
import '../theme/app_theme.dart';
import 'exam_screen.dart';

enum _SubjectGenStatus { pending, generating, uploading, done, failed, skipped }

class PersonalizedAIGenerationProgressScreen extends StatefulWidget {
  final ExamSection examSection;
  final List<String> selectedSubjectIds;
  final int totalQuestionCount;

  const PersonalizedAIGenerationProgressScreen({
    super.key,
    required this.examSection,
    required this.selectedSubjectIds,
    required this.totalQuestionCount,
  });

  @override
  State<PersonalizedAIGenerationProgressScreen> createState() =>
      _PersonalizedAIGenerationProgressScreenState();
}

class _PersonalizedAIGenerationProgressScreenState
    extends State<PersonalizedAIGenerationProgressScreen> {
  final _uuid = const Uuid();
  final _ai = AIQuestionGeneratorService();
  final _storage = GitHubStorageService();
  final _examService = ExamService();

  bool _isRunning = false;
  String? _error;

  int _generatedSoFar = 0;
  late final int _total;

  final List<String> _log = [];
  String? _lastRequestText;

  final Map<String, _SubjectGenStatus> _statusBySubject = {};
  final Map<String, int> _allocation = {};
  final Map<String, List<Map<String, dynamic>>> _generatedJsonBySubject = {};

  late final List<SubjectWithConcepts> _availableSubjects;
  late final Map<String, SubjectWithConcepts> _subjectById;

  @override
  void initState() {
    super.initState();
    _total = widget.totalQuestionCount;

    _availableSubjects =
        ExamConfigService.getSubjectsForExamSection(widget.examSection);
    _subjectById = {for (final s in _availableSubjects) s.subject.id: s};

    for (final id in widget.selectedSubjectIds) {
      _statusBySubject[id] = _SubjectGenStatus.pending;
    }

    // Auto-start.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _run();
    });
  }

  void _addLog(String message) {
    final ts = DateTime.now().toIso8601String().substring(11, 19);
    setState(() {
      _log.insert(0, '[$ts] $message');
    });
  }

  void _logLastAiRequest({required String subjectName}) {
    final info = _ai.lastRequestDebugInfo;
    if (info == null) return;

    final text = info.toDisplayString(includePrompts: true);
    setState(() {
      _lastRequestText = text;
    });
    _addLog('AI isteği kaydedildi: $subjectName');
  }

  Future<void> _run() async {
    if (_isRunning) return;

    setState(() {
      _isRunning = true;
      _error = null;
      _generatedSoFar = 0;
      _log.clear();
      _generatedJsonBySubject.clear();
      for (final id in widget.selectedSubjectIds) {
        _statusBySubject[id] = _SubjectGenStatus.pending;
      }
    });

    try {
      if (widget.selectedSubjectIds.isEmpty) {
        throw Exception('En az bir ders seçmelisiniz.');
      }
      if (widget.totalQuestionCount <= 0) {
        throw Exception('Soru sayısı 0 olamaz.');
      }

      _addLog('Dağılım hesaplanıyor...');
      final allocation = _examService.allocateQuestionsBySubject(
        totalQuestions: widget.totalQuestionCount,
        subjectIds: widget.selectedSubjectIds,
      );

      _allocation
        ..clear()
        ..addAll(allocation);

      // Generate per selected subject.
      for (final subjectId in widget.selectedSubjectIds) {
        final plannedCount = _allocation[subjectId] ?? 0;
        final subject = _subjectById[subjectId];

        if (subject == null) {
          setState(() {
            _statusBySubject[subjectId] = _SubjectGenStatus.skipped;
          });
          _addLog('Ders bulunamadı (skip): $subjectId');
          continue;
        }

        if (plannedCount <= 0) {
          setState(() {
            _statusBySubject[subjectId] = _SubjectGenStatus.skipped;
          });
          _addLog('0 soru planlandı (skip): ${subject.subject.name}');
          continue;
        }

        setState(() {
          _statusBySubject[subjectId] = _SubjectGenStatus.generating;
        });
        _addLog('Üretiliyor: ${subject.subject.name} ($plannedCount soru)');

        final generatedJson = await _ai.generateQuestions(
          examSection: widget.examSection,
          subject: subject.subject.name,
          subjectId: subjectId,
          concepts: subject.concepts,
          questionCount: plannedCount,
          maxRetries: 3,
          persistToLocalTemplates: false,
        );

        _logLastAiRequest(subjectName: subject.subject.name);

        if (generatedJson.length < plannedCount) {
          throw Exception(
            '${subject.subject.name} için ${generatedJson.length}/$plannedCount soru üretildi',
          );
        }

        setState(() {
          _statusBySubject[subjectId] = _SubjectGenStatus.uploading;
        });
        _addLog('GitHub\'a yükleniyor: ${subject.subject.name}');

        await _storage.uploadQuestions(
          examSection: widget.examSection,
          subject: subject.subject.name,
          questions: generatedJson.take(plannedCount).toList(),
        );

        _generatedJsonBySubject[subjectId] =
            generatedJson.take(plannedCount).toList();

        setState(() {
          _statusBySubject[subjectId] = _SubjectGenStatus.done;
          _generatedSoFar += plannedCount;
        });
        _addLog('Tamamlandı: ${subject.subject.name}');

        // Small delay between subjects to reduce rate limiting.
        await Future.delayed(const Duration(milliseconds: 600));
      }

      _addLog('Sınav hazırlanıyor...');

      final allQuestions = <Question>[];
      for (final subjectId in widget.selectedSubjectIds) {
        final subject = _subjectById[subjectId];
        final generated = _generatedJsonBySubject[subjectId] ?? const [];
        if (subject == null || generated.isEmpty) continue;

        for (final q in generated) {
          final rawOptions = q['options'];
          final options = <String>[];
          int correctIndex = 0;

          if (rawOptions is List) {
            for (int i = 0; i < rawOptions.length; i++) {
              final opt = rawOptions[i];
              if (opt is Map<String, dynamic>) {
                options.add((opt['text'] ?? '').toString());
                if (opt['isCorrect'] == true) {
                  correctIndex = i;
                }
              } else {
                options.add(opt.toString());
              }
            }
          }

          allQuestions.add(
            Question(
              id: 'ai_${_uuid.v4()}',
              subjectId: subjectId,
              topic: (q['topic'] ?? q['enforcedTopic'] ?? 'Genel').toString(),
              questionText: (q['text'] ?? q['questionText'] ?? '').toString(),
              options: options.isNotEmpty
                  ? options
                  : const ['A', 'B', 'C', 'D', 'E'],
              correctAnswer: correctIndex,
              explanation: q['explanation']?.toString(),
              difficulty: widget.examSection.difficultyLevel.difficultyValue,
            ),
          );
        }
      }

      allQuestions.shuffle();

      final exam = Exam(
        id: _uuid.v4(),
        name: 'AI Destekli Deneme',
        createdAt: DateTime.now(),
        questions: allQuestions.take(widget.totalQuestionCount).toList(),
        duration: 90,
      );

      setState(() {
        _isRunning = false;
      });
      _addLog('Bitti. Sınav ekranı açılıyor...');

      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => ExamScreen(customExam: exam),
        ),
      );
    } catch (e) {
      setState(() {
        _error = e.toString();
        _isRunning = false;
      });
      _addLog('Hata: $_error');
      return;
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    final selected = widget.selectedSubjectIds
        .map((id) => _subjectById[id]?.subject.name ?? id)
        .toList();

    final progress = _total <= 0 ? 0.0 : (_generatedSoFar / _total).clamp(0.0, 1.0);

    return Scaffold(
      extendBody: true,
      backgroundColor: Colors.transparent,
      body: AIBackground(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: SafeArea(
          child: Column(
            children: [
              const SizedBox(height: 12),
              Container(
                decoration: AppDecorations.glassCard(
                  context,
                  borderColor: colorScheme.secondary,
                ),
                padding: const EdgeInsets.all(18),
                margin: const EdgeInsets.only(top: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        IconButton(
                          onPressed: _isRunning ? null : () => Navigator.pop(context),
                          icon: Icon(Icons.arrow_back, color: colorScheme.onSurface),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Üretim Debug',
                            style: Theme.of(context).textTheme.headlineSmall,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      widget.examSection.displayName,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: colorScheme.secondary,
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Dersler: ${selected.join(', ')}',
                      style: Theme.of(context)
                          .textTheme
                          .bodySmall
                          ?.copyWith(color: colorScheme.onSurfaceVariant),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: LinearProgressIndicator(
                            value: progress,
                            backgroundColor:
                                colorScheme.surface.withOpacity(0.35),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          '$_generatedSoFar/$_total',
                          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                        ),
                      ],
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        _error!,
                        style: Theme.of(context)
                            .textTheme
                            .bodySmall
                            ?.copyWith(color: colorScheme.error),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),
              if (_lastRequestText != null) ...[
                Container(
                  decoration: AppDecorations.glassCard(
                    context,
                    borderColor: colorScheme.primary,
                  ),
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Son AI İsteği (tam)',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(fontWeight: FontWeight.bold),
                            ),
                          ),
                          TextButton.icon(
                            onPressed: () async {
                              final text = _lastRequestText;
                              if (text == null) return;
                              await Clipboard.setData(ClipboardData(text: text));
                              if (!mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('İstek panoya kopyalandı'),
                                ),
                              );
                            },
                            icon: const Icon(Icons.copy, size: 18),
                            label: const Text('Kopyala'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        height: 220,
                        child: Container(
                          decoration: AppDecorations.subtleBorder(context),
                          padding: const EdgeInsets.all(10),
                          child: SingleChildScrollView(
                            child: SelectableText(
                              _lastRequestText!,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(color: colorScheme.onSurface),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],
              Expanded(
                child: Container(
                  decoration: AppDecorations.glassCard(context),
                  padding: const EdgeInsets.all(12),
                  child: ListView(
                    children: [
                      ...widget.selectedSubjectIds.map((id) {
                        final subject = _subjectById[id]?.subject.name ?? id;
                        final count = _allocation[id] ?? 0;
                        final status = _statusBySubject[id] ?? _SubjectGenStatus.pending;

                        IconData icon;
                        Color iconColor;
                        String label;

                        switch (status) {
                          case _SubjectGenStatus.pending:
                            icon = Icons.hourglass_empty;
                            iconColor = colorScheme.onSurfaceVariant;
                            label = 'Bekliyor';
                            break;
                          case _SubjectGenStatus.generating:
                            icon = Icons.auto_awesome;
                            iconColor = colorScheme.secondary;
                            label = 'Üretiliyor';
                            break;
                          case _SubjectGenStatus.uploading:
                            icon = Icons.cloud_upload;
                            iconColor = colorScheme.primary;
                            label = 'Yükleniyor';
                            break;
                          case _SubjectGenStatus.done:
                            icon = Icons.check_circle;
                            iconColor = Colors.green;
                            label = 'Tamam';
                            break;
                          case _SubjectGenStatus.failed:
                            icon = Icons.error;
                            iconColor = colorScheme.error;
                            label = 'Hata';
                            break;
                          case _SubjectGenStatus.skipped:
                            icon = Icons.skip_next;
                            iconColor = colorScheme.onSurfaceVariant;
                            label = 'Atlandı';
                            break;
                        }

                        return ListTile(
                          dense: true,
                          leading: Icon(icon, color: iconColor),
                          title: Text(subject),
                          subtitle: Text('$count soru • $label'),
                        );
                      }),
                      const Divider(),
                      ..._log.map(
                        (l) => Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Text(
                            l,
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(color: colorScheme.onSurfaceVariant),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              if (_error != null)
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _isRunning ? null : _run,
                    child: const Text('Tekrar Dene'),
                  ),
                )
              else
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: _isRunning ? null : () => Navigator.pop(context),
                    child: const Text('Kapat'),
                  ),
                ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }
}
