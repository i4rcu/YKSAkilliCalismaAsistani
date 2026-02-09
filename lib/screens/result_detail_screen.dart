import 'package:flutter/material.dart';

import '../models/exam.dart';
import '../models/exam_result.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';

class ResultDetailScreen extends StatefulWidget {
  final Exam exam;
  final ExamResult result;

  const ResultDetailScreen({
    super.key,
    required this.exam,
    required this.result,
  });

  @override
  State<ResultDetailScreen> createState() => _ResultDetailScreenState();
}

class _ResultDetailScreenState extends State<ResultDetailScreen> {
  final StorageService _storageService = StorageService();

  @override
  void initState() {
    super.initState();
    _saveResult();
  }

  Future<void> _saveResult() async {
    await _storageService.saveExamResult(widget.result);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final weakTopics =
        widget.result.topicPerformances.values
            .where((p) => p.successRate < 60.0)
            .toList()
          ..sort((a, b) => a.successRate.compareTo(b.successRate));

    return Scaffold(
      extendBody: true,
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('S\u0131nav Sonucu')),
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
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      Icon(
                        Icons.emoji_events,
                        size: 64,
                        color: colorScheme.tertiary,
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'Genel Sonu\u00e7',
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _StatItem(
                            label: 'Do\u011fru',
                            value: widget.result.correctCount.toString(),
                            color: colorScheme.tertiary,
                          ),
                          _StatItem(
                            label: 'Yanl\u0131\u015f',
                            value: widget.result.wrongCount.toString(),
                            color: colorScheme.error,
                          ),
                          _StatItem(
                            label: 'Bo\u015f',
                            value: widget.result.emptyCount.toString(),
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 16,
                        ),
                        decoration: BoxDecoration(
                          gradient: AppGradients.hero(colorScheme),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: colorScheme.primary.withAlpha(120),
                          ),
                        ),
                        child: Column(
                          children: [
                            Text(
                              'NET',
                              style: theme.textTheme.labelLarge?.copyWith(
                                color: colorScheme.onPrimary,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              widget.result.netScore.toStringAsFixed(2),
                              style: theme.textTheme.headlineLarge?.copyWith(
                                color: colorScheme.onPrimary,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),

                Text(
                  'Konu Bazl\u0131 Performans',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),

                ...widget.result.topicPerformances.values.map((topic) {
                  final Color performanceColor;
                  if (topic.successRate >= 80) {
                    performanceColor = colorScheme.tertiary;
                  } else if (topic.successRate >= 60) {
                    performanceColor = colorScheme.secondary;
                  } else {
                    performanceColor = colorScheme.error;
                  }

                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: AppDecorations.glassCard(
                      context,
                      borderColor: performanceColor,
                    ),
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                topic.topic,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: performanceColor.withAlpha(40),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: performanceColor.withAlpha(90),
                                ),
                              ),
                              child: Text(
                                '%${topic.successRate.toStringAsFixed(0)}',
                                style: theme.textTheme.labelLarge?.copyWith(
                                  color: performanceColor,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(999),
                          child: LinearProgressIndicator(
                            value: topic.successRate / 100,
                            backgroundColor: colorScheme.outline.withAlpha(50),
                            color: performanceColor,
                            minHeight: 10,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'D: ${topic.correctAnswers} | Y: ${topic.wrongAnswers} | B: ${topic.emptyAnswers}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  );
                }),

                if (weakTopics.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Container(
                    decoration: AppDecorations.glassCard(
                      context,
                      borderColor: colorScheme.error,
                    ),
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.warning_amber_rounded,
                              color: colorScheme.error,
                            ),
                            const SizedBox(width: 10),
                            Text(
                              'Eksik Konular',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Bu konularda \u00e7al\u0131\u015fman\u0131z \u00f6nerilir (%60\'\u0131n alt\u0131):',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 10),
                        ...weakTopics.map(
                          (topic) => Padding(
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.circle,
                                  size: 8,
                                  color: colorScheme.error,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    '${topic.topic} (%${topic.successRate.toStringAsFixed(0)})',
                                    style: theme.textTheme.bodyMedium,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 16),
                OutlinedButton.icon(
                  onPressed: () {
                    Navigator.popUntil(context, (route) => route.isFirst);
                  },
                  icon: const Icon(Icons.home),
                  label: const Text('Ana Sayfaya D\u00f6n'),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.all(16),
                  ),
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _StatItem({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 32,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        Text(
          label,
          style: TextStyle(fontSize: 14, color: scheme.onSurfaceVariant),
        ),
      ],
    );
  }
}
