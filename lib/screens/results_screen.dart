import 'package:flutter/material.dart';

import 'package:fl_chart/fl_chart.dart';

import '../models/exam_result.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';

class ResultsScreen extends StatefulWidget {
  const ResultsScreen({super.key});

  @override
  State<ResultsScreen> createState() => _ResultsScreenState();
}

class _ResultsScreenState extends State<ResultsScreen> {
  final StorageService _storageService = StorageService();
  List<ExamResult> results = [];
  Map<String, dynamic>? stats;
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadResults();
  }

  Future<void> _loadResults() async {
    final loadedResults = await _storageService.getAllExamResults();
    final progressStats = await _storageService.getProgressStats();

    setState(() {
      results = loadedResults;
      stats = progressStats;
      isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    if (isLoading) {
      return Scaffold(
        extendBody: true,
        backgroundColor: Colors.transparent,
        appBar: AppBar(title: const Text('Sınav Sonuçlarım')),
        body: const AIBackground(
          child: Center(child: CircularProgressIndicator()),
        ),
      );
    }

    if (results.isEmpty) {
      return Scaffold(
        extendBody: true,
        backgroundColor: Colors.transparent,
        appBar: AppBar(title: const Text('Sınav Sonuçlarım')),
        body: AIBackground(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Center(
            child: Container(
              decoration: AppDecorations.glassCard(
                context,
                borderColor: colorScheme.secondary,
              ),
              padding: const EdgeInsets.all(28),
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.analytics_outlined,
                    size: 84,
                    color: colorScheme.secondary,
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Henüz sınav sonucunuz yok',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Bir deneme sınavı çözerek başlayın',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 22),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.arrow_back),
                      label: const Text('Ana Sayfaya Dön'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    // Sonuçları tarihe göre sırala (yeniden eskiye)
    results.sort((a, b) => b.completedAt.compareTo(a.completedAt));

    return Scaffold(
      extendBody: true,
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('Sınav Sonuçlarım')),
      body: AIBackground(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: SafeArea(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (stats != null) ...[
                  Row(
                    children: [
                      Expanded(
                        child: _StatCard(
                          title: 'Toplam Sınav',
                          value: stats!['totalExams'].toString(),
                          icon: Icons.quiz,
                          accent: colorScheme.secondary,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _StatCard(
                          title: 'Ortalama Net',
                          value: stats!['averageNet'].toStringAsFixed(1),
                          icon: Icons.trending_up,
                          accent: colorScheme.tertiary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                ],

                if (results.length >= 2)
                  Container(
                    decoration: AppDecorations.glassCard(
                      context,
                      borderColor: colorScheme.primary,
                    ),
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Net İlerlemeniz',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 14),
                        SizedBox(
                          height: 200,
                          child: LineChart(
                            LineChartData(
                              gridData: const FlGridData(show: false),
                              titlesData: const FlTitlesData(show: false),
                              borderData: FlBorderData(show: false),
                              lineBarsData: [
                                LineChartBarData(
                                  spots: results
                                      .asMap()
                                      .entries
                                      .map(
                                        (e) => FlSpot(
                                          e.key.toDouble(),
                                          e.value.netScore,
                                        ),
                                      )
                                      .toList()
                                      .reversed
                                      .toList(),
                                  isCurved: true,
                                  color: colorScheme.secondary,
                                  barWidth: 3,
                                  dotData: FlDotData(
                                    show: true,
                                    getDotPainter:
                                        (spot, xPercentage, barData, index) {
                                          return FlDotCirclePainter(
                                            radius: 3.5,
                                            color: colorScheme.secondary,
                                            strokeWidth: 1.5,
                                            strokeColor: colorScheme.onSurface
                                                .withAlpha(180),
                                          );
                                        },
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 20),

                Text(
                  'Geçmiş Sınavlar',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                ...results.map(
                  (result) => Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: AppDecorations.glassCard(
                      context,
                      borderColor: colorScheme.outline,
                    ),
                    child: ListTile(
                      leading: Builder(
                        builder: (context) {
                          final background = _getScoreColor(
                            colorScheme,
                            result.netScore,
                          );
                          return CircleAvatar(
                            backgroundColor: background,
                            child: Text(
                              result.netScore.toStringAsFixed(0),
                              style: TextStyle(
                                color: _foregroundFor(background),
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          );
                        },
                      ),
                      title: Text(
                        _formatDate(result.completedAt),
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      subtitle: Text(
                        'D: ${result.correctCount} | Y: ${result.wrongCount} | B: ${result.emptyCount}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                      trailing: Icon(
                        Icons.arrow_forward_ios,
                        size: 16,
                        color: colorScheme.onSurfaceVariant,
                      ),
                      onTap: () {
                        // Detay sayfasına git (opsiyonel)
                      },
                    ),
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

  Color _getScoreColor(ColorScheme scheme, double net) {
    if (net >= 30) return scheme.tertiary;
    if (net >= 20) return scheme.secondary;
    return scheme.error;
  }

  Color _foregroundFor(Color background) {
    return ThemeData.estimateBrightnessForColor(background) == Brightness.dark
        ? Colors.white
        : Colors.black;
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year} ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color accent;

  const _StatCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Container(
      decoration: AppDecorations.glassCard(context, borderColor: accent),
      padding: const EdgeInsets.all(18),
      child: Column(
        children: [
          Icon(icon, color: accent, size: 30),
          const SizedBox(height: 10),
          Text(
            value,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w800,
              color: colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
