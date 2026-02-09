import 'package:flutter/material.dart';

import '../models/exam_type.dart';
import '../theme/app_theme.dart';

class ExamSectionSelectionScreen extends StatefulWidget {
  const ExamSectionSelectionScreen({super.key});

  @override
  State<ExamSectionSelectionScreen> createState() =>
      _ExamSectionSelectionScreenState();
}

class _ExamSectionSelectionScreenState
    extends State<ExamSectionSelectionScreen> {
  ExamType? selectedExamType;
  AYTType? selectedAYTType;
  DifficultyLevel selectedDifficulty = DifficultyLevel.medium;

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
                          onPressed: () => Navigator.pop(context),
                          icon: Icon(
                            Icons.arrow_back,
                            color: colorScheme.onSurface,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Sınav Türünü Seçin',
                            style: Theme.of(context).textTheme.headlineSmall,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Girmek istediğiniz sınav türünü seçerek özelleştirilmiş deneme sınavınızı oluşturun.',
                      style: Theme.of(context)
                          .textTheme
                          .bodyMedium
                          ?.copyWith(color: colorScheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.only(bottom: 32),
                  children: [
                    // TYT Selection
                    _ExamTypeCard(
                      title: ExamType.tyt.displayName,
                      subtitle: 'Türkçe, Matematik, Fen Bilimleri, Sosyal Bilimler',
                      icon: Icons.school,
                      color: colorScheme.primary,
                      isSelected: selectedExamType == ExamType.tyt,
                      onTap: () {
                        setState(() {
                          selectedExamType = ExamType.tyt;
                          selectedAYTType = null;
                        });
                      },
                    ),
                    const SizedBox(height: 16),
                    // AYT Selection
                    _ExamTypeCard(
                      title: ExamType.ayt.displayName,
                      subtitle: 'Alan seçimi yapmanız gerekiyor',
                      icon: Icons.science,
                      color: colorScheme.secondary,
                      isSelected: selectedExamType == ExamType.ayt,
                      onTap: () {
                        setState(() {
                          selectedExamType = ExamType.ayt;
                        });
                      },
                    ),
                    // AYT Sub-types (only show if AYT is selected)
                    if (selectedExamType == ExamType.ayt) ...[
                      const SizedBox(height: 16),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: Text(
                          'Alan Seçimi:',
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(
                                color: colorScheme.onSurface,
                                fontWeight: FontWeight.bold,
                              ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      _AYTTypeCard(
                        aytType: AYTType.sayisal,
                        isSelected: selectedAYTType == AYTType.sayisal,
                        colorScheme: colorScheme,
                        onTap: () {
                          setState(() {
                            selectedAYTType = AYTType.sayisal;
                          });
                        },
                      ),
                      const SizedBox(height: 12),
                      _AYTTypeCard(
                        aytType: AYTType.sozel,
                        isSelected: selectedAYTType == AYTType.sozel,
                        colorScheme: colorScheme,
                        onTap: () {
                          setState(() {
                            selectedAYTType = AYTType.sozel;
                          });
                        },
                      ),
                      const SizedBox(height: 12),
                      _AYTTypeCard(
                        aytType: AYTType.esitAgirlik,
                        isSelected: selectedAYTType == AYTType.esitAgirlik,
                        colorScheme: colorScheme,
                        onTap: () {
                          setState(() {
                            selectedAYTType = AYTType.esitAgirlik;
                          });
                        },
                      ),
                    ],
                    const SizedBox(height: 24),
                    // Difficulty Selection
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Text(
                        'Zorluk Seviyesi:',
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(
                              color: colorScheme.onSurface,
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    _DifficultyCard(
                      difficulty: DifficultyLevel.easy,
                      isSelected: selectedDifficulty == DifficultyLevel.easy,
                      colorScheme: colorScheme,
                      onTap: () {
                        setState(() {
                          selectedDifficulty = DifficultyLevel.easy;
                        });
                      },
                    ),
                    const SizedBox(height: 12),
                    _DifficultyCard(
                      difficulty: DifficultyLevel.medium,
                      isSelected: selectedDifficulty == DifficultyLevel.medium,
                      colorScheme: colorScheme,
                      onTap: () {
                        setState(() {
                          selectedDifficulty = DifficultyLevel.medium;
                        });
                      },
                    ),
                    const SizedBox(height: 12),
                    _DifficultyCard(
                      difficulty: DifficultyLevel.hard,
                      isSelected: selectedDifficulty == DifficultyLevel.hard,
                      colorScheme: colorScheme,
                      onTap: () {
                        setState(() {
                          selectedDifficulty = DifficultyLevel.hard;
                        });
                      },
                    ),
                  ],
                ),
              ),
              // Continue Button
              if (_canContinue())
                Container(
                  decoration: AppDecorations.glassCard(
                    context,
                    borderColor: colorScheme.primary,
                  ),
                  padding: const EdgeInsets.all(16),
                  margin: const EdgeInsets.only(bottom: 16),
                  child: SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {
                        final examSection = ExamSection(
                          examType: selectedExamType!,
                          aytType: selectedAYTType,
                          difficultyLevel: selectedDifficulty,
                        );
                        Navigator.pop(context, examSection);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: colorScheme.primary,
                        foregroundColor: colorScheme.onPrimary,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            'Devam Et',
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(
                                  color: colorScheme.onPrimary,
                                  fontWeight: FontWeight.bold,
                                ),
                          ),
                          const SizedBox(width: 8),
                          Icon(
                            Icons.arrow_forward,
                            color: colorScheme.onPrimary,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  bool _canContinue() {
    if (selectedExamType == null) return false;
    if (selectedExamType == ExamType.ayt && selectedAYTType == null) {
      return false;
    }
    return true;
  }
}

class _ExamTypeCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final bool isSelected;
  final VoidCallback onTap;

  const _ExamTypeCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        decoration: AppDecorations.glassCard(
          context,
          borderColor: isSelected ? color : colorScheme.outline.withOpacity(0.3),
        ),
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withOpacity(0.2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                icon,
                size: 32,
                color: color,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: isSelected ? color : colorScheme.onSurface,
                        ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                  ),
                ],
              ),
            ),
            if (isSelected)
              Icon(
                Icons.check_circle,
                color: color,
                size: 28,
              ),
          ],
        ),
      ),
    );
  }
}

class _AYTTypeCard extends StatelessWidget {
  final AYTType aytType;
  final bool isSelected;
  final ColorScheme colorScheme;
  final VoidCallback onTap;

  const _AYTTypeCard({
    required this.aytType,
    required this.isSelected,
    required this.colorScheme,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        decoration: AppDecorations.glassCard(
          context,
          borderColor: isSelected
              ? colorScheme.secondary
              : colorScheme.outline.withOpacity(0.2),
        ),
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: colorScheme.secondary.withOpacity(0.2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                _getIconForAYTType(aytType),
                size: 24,
                color: colorScheme.secondary,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    aytType.displayName,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color:
                              isSelected ? colorScheme.secondary : colorScheme.onSurface,
                        ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    aytType.description,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                  ),
                ],
              ),
            ),
            if (isSelected)
              Icon(
                Icons.check_circle,
                color: colorScheme.secondary,
                size: 24,
              ),
          ],
        ),
      ),
    );
  }

  IconData _getIconForAYTType(AYTType type) {
    switch (type) {
      case AYTType.sayisal:
        return Icons.calculate;
      case AYTType.sozel:
        return Icons.menu_book;
      case AYTType.esitAgirlik:
        return Icons.balance;
    }
  }
}


class _DifficultyCard extends StatelessWidget {
  final DifficultyLevel difficulty;
  final bool isSelected;
  final ColorScheme colorScheme;
  final VoidCallback onTap;

  const _DifficultyCard({
    required this.difficulty,
    required this.isSelected,
    required this.colorScheme,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = _getColorForDifficulty(difficulty);
    
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        decoration: AppDecorations.glassCard(
          context,
          borderColor: isSelected
              ? color
              : colorScheme.outline.withOpacity(0.2),
        ),
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withOpacity(0.2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                _getIconForDifficulty(difficulty),
                size: 24,
                color: color,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    difficulty.displayName,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: isSelected ? color : colorScheme.onSurface,
                        ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    difficulty.description,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                  ),
                ],
              ),
            ),
            if (isSelected)
              Icon(
                Icons.check_circle,
                color: color,
                size: 24,
              ),
          ],
        ),
      ),
    );
  }

  Color _getColorForDifficulty(DifficultyLevel difficulty) {
    switch (difficulty) {
      case DifficultyLevel.easy:
        return const Color(0xFF4CAF50); // Green
      case DifficultyLevel.medium:
        return const Color(0xFFFF9800); // Orange
      case DifficultyLevel.hard:
        return const Color(0xFFF44336); // Red
    }
  }

  IconData _getIconForDifficulty(DifficultyLevel difficulty) {
    switch (difficulty) {
      case DifficultyLevel.easy:
        return Icons.sentiment_satisfied;
      case DifficultyLevel.medium:
        return Icons.trending_up;
      case DifficultyLevel.hard:
        return Icons.whatshot;
    }
  }
}