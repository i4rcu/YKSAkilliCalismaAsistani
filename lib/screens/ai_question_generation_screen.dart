import 'package:flutter/material.dart';
import '../models/exam_type.dart';
import '../models/concept.dart';
import '../models/exam_question_config.dart';
import '../services/ai_question_generator_service.dart';
import '../services/github_storage_service.dart';
import '../theme/app_theme.dart';

class AIQuestionGenerationScreen extends StatefulWidget {
  final ExamSection examSection;
  final String subject;
  final String subjectId;
  final List<Concept> concepts;

  const AIQuestionGenerationScreen({
    super.key,
    required this.examSection,
    required this.subject,
    required this.subjectId,
    required this.concepts,
  });

  @override
  State<AIQuestionGenerationScreen> createState() =>
      _AIQuestionGenerationScreenState();
}

class _AIQuestionGenerationScreenState
    extends State<AIQuestionGenerationScreen> {
  final _aiService = AIQuestionGeneratorService();
  final _storageService = GitHubStorageService();
  late final TextEditingController _questionCountController;

  bool _isGenerating = false;
  String? _errorMessage;
  List<Map<String, dynamic>>? _generatedQuestions;

  @override
  void initState() {
    super.initState();
    // Get proper question count from config
    final defaultCount = ExamQuestionConfig.getQuestionCount(
      widget.examSection,
      widget.subjectId,
    );
    _questionCountController = TextEditingController(
      text: defaultCount > 0 ? defaultCount.toString() : '10',
    );
  }

  @override
  void dispose() {
    _questionCountController.dispose();
    super.dispose();
  }

  Future<void> _generateQuestions() async {
    print('--- [AI GENERATE QUESTIONS BUTTON PRESSED] ---');
    setState(() {
      _isGenerating = true;
      _errorMessage = null;
      _generatedQuestions = null;
    });

    try {
      final questionCount = int.tryParse(_questionCountController.text);
      print('Generating $questionCount questions for subject: ${widget.subject}, section: ${widget.examSection.displayName}');

      final questions = await _aiService.generateQuestions(
        examSection: widget.examSection,
        subject: widget.subject,
        subjectId: widget.subjectId,
        concepts: widget.concepts,
        questionCount: questionCount,
        persistToLocalTemplates: true,
      );

      print('Questions generated: ${questions.length}');
      setState(() {
        _generatedQuestions = questions;
        _isGenerating = false;
      });
    } catch (e) {
      print('Error during question generation: $e');
      setState(() {
        _errorMessage = e.toString();
        _isGenerating = false;
      });
    }
  }

  Future<void> _uploadToGitHub() async {
    print('--- [UPLOAD TO GITHUB BUTTON PRESSED] ---');
    if (_generatedQuestions == null) {
      print('No generated questions to upload.');
      return;
    }

    setState(() {
      _isGenerating = true;
      _errorMessage = null;
    });

    try {
      print('Uploading ${_generatedQuestions!.length} questions to GitHub for subject: ${widget.subject}, section: ${widget.examSection.displayName}');
      await _storageService.uploadQuestions(
        examSection: widget.examSection,
        subject: widget.subject,
        questions: _generatedQuestions!,
      );

      print('Upload to GitHub successful.');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Sorular başarıyla GitHub\'a yüklendi!'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      print('Error during upload to GitHub: $e');
      setState(() {
        _errorMessage = 'GitHub yükleme hatası: $e';
        _isGenerating = false;
      });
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
                                'AI Soru Oluşturma',
                                style: Theme.of(
                                  context,
                                ).textTheme.headlineSmall,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${widget.subject} - ${widget.examSection.displayName}',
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
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Content
              Expanded(
                child: Container(
                  decoration: AppDecorations.glassCard(context),
                  padding: const EdgeInsets.all(20),
                  child: _generatedQuestions == null
                      ? _buildGenerationForm(colorScheme)
                      : _buildQuestionPreview(colorScheme),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGenerationForm(ColorScheme colorScheme) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Selected concepts
          Text(
            'Seçili Konular:',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: colorScheme.secondary,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: widget.concepts.map((concept) {
              return Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: colorScheme.secondary.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: colorScheme.secondary.withOpacity(0.5),
                  ),
                ),
                child: Text(
                  concept.name,
                  style: TextStyle(color: colorScheme.onSurface, fontSize: 12),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 24),

          // Question count input
          Text(
            'Soru Sayısı:',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: colorScheme.secondary,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _questionCountController,
            keyboardType: TextInputType.number,
            style: TextStyle(color: colorScheme.onSurface),
            decoration: InputDecoration(
              filled: true,
              fillColor: colorScheme.surface.withOpacity(0.3),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: colorScheme.secondary),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(
                  color: colorScheme.secondary.withOpacity(0.5),
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: colorScheme.secondary, width: 2),
              ),
            ),
          ),
          const SizedBox(height: 24),

          // Error message
          if (_errorMessage != null) ...[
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
            const SizedBox(height: 16),
          ],

          // Generate button
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _isGenerating ? null : _generateQuestions,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                backgroundColor: colorScheme.secondary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: _isGenerating
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                  : Text(
                      'Soruları Oluştur',
                      style: TextStyle(
                        color: colorScheme.onSecondary,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuestionPreview(ColorScheme colorScheme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${_generatedQuestions!.length} soru oluşturuldu',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            color: colorScheme.secondary,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 16),

        Expanded(
          child: ListView.builder(
            itemCount: _generatedQuestions!.length,
            itemBuilder: (context, index) {
              final question = _generatedQuestions![index];
              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: colorScheme.surface.withOpacity(0.3),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: colorScheme.secondary.withOpacity(0.3),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${index + 1}. ${question['text']}',
                      style: TextStyle(
                        color: colorScheme.onSurface,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Konu: ${question['topic']}',
                      style: TextStyle(
                        color: colorScheme.secondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),

        const SizedBox(height: 16),

        // Upload button
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: _isGenerating ? null : _uploadToGitHub,
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
              backgroundColor: Colors.green,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: _isGenerating
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  )
                : const Text(
                    'GitHub\'a Yükle',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
          ),
        ),
      ],
    );
  }
}
