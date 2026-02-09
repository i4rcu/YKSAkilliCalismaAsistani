import 'package:flutter/material.dart';

import '../models/concept.dart';
import '../models/exam_type.dart';
import '../models/subject_with_concepts.dart';
import '../services/exam_config_service.dart';
import '../theme/app_theme.dart';
import 'ai_question_generation_screen.dart';

class ConceptSelectionScreen extends StatefulWidget {
  final ExamSection examSection;

  const ConceptSelectionScreen({
    super.key,
    required this.examSection,
  });

  @override
  State<ConceptSelectionScreen> createState() => _ConceptSelectionScreenState();
}

class _ConceptSelectionScreenState extends State<ConceptSelectionScreen> {
  late List<SubjectWithConcepts> subjects;
  Map<String, Set<String>> selectedConcepts = {}; // subjectId -> Set of conceptIds
  Map<String, bool> subjectExpanded = {};

  @override
  void initState() {
    super.initState();
    subjects = ExamConfigService.getSubjectsForExamSection(widget.examSection);
    
    // Initialize all subjects as collapsed
    for (var subject in subjects) {
      subjectExpanded[subject.subject.id] = false;
      selectedConcepts[subject.subject.id] = {};
    }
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
                          onPressed: () => Navigator.pop(context),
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
                                'Konu Seçimi',
                                style: Theme.of(context).textTheme.headlineSmall,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                widget.examSection.displayName,
                                style: Theme.of(context)
                                    .textTheme
                                    .bodyMedium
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
                    const SizedBox(height: 12),
                    Text(
                      'Çalışmak istediğiniz konuları seçin. Soru bankasından çöz veya AI ile yeni sorular oluştur.',
                      style: Theme.of(context)
                          .textTheme
                          .bodyMedium
                          ?.copyWith(color: colorScheme.onSurfaceVariant),
                    ),
                    const SizedBox(height: 16),
                    // Quick Actions
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _selectAll,
                            icon: const Icon(Icons.check_box, size: 18),
                            label: const Text('Tümünü Seç'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: colorScheme.primary,
                              side: BorderSide(color: colorScheme.primary),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _clearAll,
                            icon: const Icon(Icons.clear, size: 18),
                            label: const Text('Temizle'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: colorScheme.error,
                              side: BorderSide(color: colorScheme.error),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              // Subjects List
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.only(bottom: 100),
                  itemCount: subjects.length,
                  itemBuilder: (context, index) {
                    final subjectWithConcepts = subjects[index];
                    return _SubjectCard(
                      subjectWithConcepts: subjectWithConcepts,
                      isExpanded: subjectExpanded[subjectWithConcepts.subject.id] ?? false,
                      selectedConcepts: selectedConcepts[subjectWithConcepts.subject.id] ?? {},
                      onToggleExpand: () {
                        setState(() {
                          subjectExpanded[subjectWithConcepts.subject.id] =
                              !(subjectExpanded[subjectWithConcepts.subject.id] ?? false);
                        });
                      },
                      onToggleConcept: (conceptId) {
                        setState(() {
                          final selected = selectedConcepts[subjectWithConcepts.subject.id]!;
                          if (selected.contains(conceptId)) {
                            selected.remove(conceptId);
                          } else {
                            selected.add(conceptId);
                          }
                        });
                      },
                      onSelectAllSubject: () {
                        setState(() {
                          selectedConcepts[subjectWithConcepts.subject.id] =
                              subjectWithConcepts.concepts.map((c) => c.id).toSet();
                        });
                      },
                      onClearSubject: () {
                        setState(() {
                          selectedConcepts[subjectWithConcepts.subject.id]?.clear();
                        });
                      },
                      colorScheme: colorScheme,
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: _buildFloatingActionButton(colorScheme),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
    );
  }

  Widget _buildFloatingActionButton(ColorScheme colorScheme) {
    final totalSelected = selectedConcepts.values
        .fold<int>(0, (sum, concepts) => sum + concepts.length);

    return Container(
      decoration: AppDecorations.glassCard(
        context,
        borderColor: colorScheme.primary,
      ),
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // AI Generation Button
          if (totalSelected > 0)
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => _navigateToAIGeneration(),
                style: OutlinedButton.styleFrom(
                  foregroundColor: colorScheme.secondary,
                  side: BorderSide(color: colorScheme.secondary),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.auto_awesome),
                label: Text(
                  'AI ile Yeni Soru Oluştur',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: colorScheme.secondary,
                        fontWeight: FontWeight.bold,
                      ),
                ),
              ),
            ),
          if (totalSelected > 0) const SizedBox(height: 12),
          
          // Exam Start Button
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: totalSelected > 0
                  ? () {
                      Navigator.pop(context, selectedConcepts);
                    }
                  : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: colorScheme.primary,
                foregroundColor: colorScheme.onPrimary,
                disabledBackgroundColor: colorScheme.surfaceContainerHighest,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    totalSelected > 0
                        ? 'Sınav Oluştur ($totalSelected konu)'
                        : 'Konu Seçin',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: totalSelected > 0
                              ? colorScheme.onPrimary
                              : colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  if (totalSelected > 0) ...[
                    const SizedBox(width: 8),
                    Icon(
                      Icons.arrow_forward,
                      color: colorScheme.onPrimary,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _navigateToAIGeneration() {
    // Get all selected concepts across all subjects
    final allSelectedConcepts = <Concept>[];
    
    for (var subject in subjects) {
      final subjectId = subject.subject.id;
      final selectedConceptIds = selectedConcepts[subjectId] ?? {};
      
      final conceptsForSubject = subject.concepts
          .where((concept) => selectedConceptIds.contains(concept.id))
          .toList();
      
      allSelectedConcepts.addAll(conceptsForSubject);
    }
    
    if (allSelectedConcepts.isEmpty) return;
    
    // Get the first subject that has selected concepts
    String? targetSubject;
    String? targetSubjectId;
    for (var subject in subjects) {
      final subjectId = subject.subject.id;
      if (selectedConcepts[subjectId]?.isNotEmpty ?? false) {
        targetSubject = subject.subject.name;
        targetSubjectId = subjectId;
        break;
      }
    }
    
    if (targetSubject == null || targetSubjectId == null) return;
    
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AIQuestionGenerationScreen(
          examSection: widget.examSection,
          subject: targetSubject!,
          subjectId: targetSubjectId!,
          concepts: allSelectedConcepts,
        ),
      ),
    );
  }

  void _selectAll() {
    setState(() {
      for (var subject in subjects) {
        selectedConcepts[subject.subject.id] =
            subject.concepts.map((c) => c.id).toSet();
      }
    });
  }

  void _clearAll() {
    setState(() {
      for (var subject in subjects) {
        selectedConcepts[subject.subject.id]?.clear();
      }
    });
  }
}

class _SubjectCard extends StatelessWidget {
  final SubjectWithConcepts subjectWithConcepts;
  final bool isExpanded;
  final Set<String> selectedConcepts;
  final VoidCallback onToggleExpand;
  final Function(String) onToggleConcept;
  final VoidCallback onSelectAllSubject;
  final VoidCallback onClearSubject;
  final ColorScheme colorScheme;

  const _SubjectCard({
    required this.subjectWithConcepts,
    required this.isExpanded,
    required this.selectedConcepts,
    required this.onToggleExpand,
    required this.onToggleConcept,
    required this.onSelectAllSubject,
    required this.onClearSubject,
    required this.colorScheme,
  });

  @override
  Widget build(BuildContext context) {
    final selectedCount = selectedConcepts.length;
    final totalCount = subjectWithConcepts.concepts.length;
    final allSelected = selectedCount == totalCount;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: AppDecorations.glassCard(
        context,
        borderColor: selectedCount > 0
            ? colorScheme.primary.withOpacity(0.5)
            : colorScheme.outline.withOpacity(0.3),
      ),
      child: Column(
        children: [
          InkWell(
            onTap: onToggleExpand,
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: _getSubjectColor().withOpacity(0.2),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      _getSubjectIcon(),
                      size: 24,
                      color: _getSubjectColor(),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          subjectWithConcepts.subject.name,
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '$selectedCount / $totalCount konu seçildi',
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(
                                color: selectedCount > 0
                                    ? colorScheme.primary
                                    : colorScheme.onSurfaceVariant,
                              ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    isExpanded
                        ? Icons.keyboard_arrow_up
                        : Icons.keyboard_arrow_down,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ],
              ),
            ),
          ),
          if (isExpanded) ...[
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  // Quick actions for subject
                  Row(
                    children: [
                      Expanded(
                        child: TextButton.icon(
                          onPressed: allSelected ? null : onSelectAllSubject,
                          icon: const Icon(Icons.done_all, size: 16),
                          label: const Text('Tümü'),
                          style: TextButton.styleFrom(
                            foregroundColor: colorScheme.primary,
                          ),
                        ),
                      ),
                      Expanded(
                        child: TextButton.icon(
                          onPressed: selectedCount == 0 ? null : onClearSubject,
                          icon: const Icon(Icons.clear_all, size: 16),
                          label: const Text('Temizle'),
                          style: TextButton.styleFrom(
                            foregroundColor: colorScheme.error,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  // Concepts
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: subjectWithConcepts.concepts.map((concept) {
                      final isSelected = selectedConcepts.contains(concept.id);
                      return FilterChip(
                        label: Text(concept.name),
                        selected: isSelected,
                        onSelected: (_) => onToggleConcept(concept.id),
                        selectedColor: colorScheme.primary.withOpacity(0.3),
                        checkmarkColor: colorScheme.primary,
                        backgroundColor: colorScheme.surfaceContainerHighest,
                        side: BorderSide(
                          color: isSelected
                              ? colorScheme.primary
                              : colorScheme.outline.withOpacity(0.3),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Color _getSubjectColor() {
    switch (subjectWithConcepts.subject.id) {
      case 'mat':
      case 'geo':
        return const Color(0xFF2196F3);
      case 'fiz':
        return const Color(0xFF9C27B0);
      case 'kim':
        return const Color(0xFF4CAF50);
      case 'biy':
        return const Color(0xFF8BC34A);
      case 'tur':
        return const Color(0xFFE91E63);
      case 'tar':
        return const Color(0xFFFF9800);
      case 'cog':
        return const Color(0xFF00BCD4);
      case 'fel':
        return const Color(0xFF673AB7);
      case 'din':
        return const Color(0xFF795548);
      default:
        return const Color(0xFF607D8B);
    }
  }

  IconData _getSubjectIcon() {
    switch (subjectWithConcepts.subject.id) {
      case 'mat':
      case 'geo':
        return Icons.calculate;
      case 'fiz':
        return Icons.science;
      case 'kim':
        return Icons.biotech;
      case 'biy':
        return Icons.nature;
      case 'tur':
        return Icons.menu_book;
      case 'tar':
        return Icons.history_edu;
      case 'cog':
        return Icons.public;
      case 'fel':
        return Icons.psychology;
      case 'din':
        return Icons.mosque;
      default:
        return Icons.book;
    }
  }
}
