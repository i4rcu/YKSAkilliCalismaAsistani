import 'package:flutter/material.dart';
import 'dart:async';
import 'dart:typed_data';
import '../models/exam.dart';
import '../services/exam_service.dart';
import '../services/analysis_service.dart';
import '../services/question_history_service.dart';
import 'result_detail_screen.dart';

class ExamScreen extends StatefulWidget {
  final Exam? customExam;
  
  const ExamScreen({super.key, this.customExam});

  @override
  State<ExamScreen> createState() => _ExamScreenState();
}

class _ExamScreenState extends State<ExamScreen> {
  late Exam exam;
  final Map<String, int?> answers = {};
  int currentQuestionIndex = 0;
  Timer? _timer;
  int remainingSeconds = 0;
  
  late final ExamService _examService;
  final AnalysisService _analysisService = AnalysisService();
  final QuestionHistoryService _historyService = QuestionHistoryService();
  
  bool _isInitialized = false;

  @override
  void initState() {
    super.initState();
    _examService = ExamService();
    _initializeExam();
  }

  Future<void> _initializeExam() async {
    // Özel sınav verilmişse onu kullan, yoksa rastgele oluştur
    if (widget.customExam != null) {
      exam = widget.customExam!;
    } else {
      exam = await _examService.createRandomExam('Deneme Sınavı', 40);
    }
    
    setState(() {
      _isInitialized = true;
    });
    
    remainingSeconds = exam.duration * 60;
    
    // Tüm soruların cevaplarını null olarak başlat
    for (var question in exam.questions) {
      answers[question.id] = null;
    }
    
    setState(() {});
    _startTimer();
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (remainingSeconds > 0) {
        setState(() {
          remainingSeconds--;
        });
      } else {
        _timer?.cancel();
        _finishExam();
      }
    });
  }

  String _formatTime(int seconds) {
    int hours = seconds ~/ 3600;
    int minutes = (seconds % 3600) ~/ 60;
    int secs = seconds % 60;
    return '${hours.toString().padLeft(2, '0')}:${minutes.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
  }

  void _finishExam() async {
    _timer?.cancel();
    
    // Çözülen soruları geçmişe ekle (TEKRAR ÇIKMASIN)
    final questionIds = exam.questions.map((q) => q.id).toList();
    await _historyService.markQuestionsAsSolved(questionIds);
    print('📝 ${questionIds.length} soru geçmişe eklendi - bir daha çıkmayacak');
    
    // Sonuçları analiz et
    final result = _analysisService.analyzeExam(exam, answers);
    
    // Sonuç ekranına git
    if (mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => ResultDetailScreen(
            exam: exam,
            result: result,
          ),
        ),
      );
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_isInitialized) {
      return Scaffold(
        appBar: AppBar(title: const Text('Sınav Hazırlanıyor')),
        body: const Center(child: CircularProgressIndicator(color: Colors.blue,)),
      );
    }
    
    // Soru listesi boşsa hata göster
    if (exam.questions.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Hata')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.error_outline, size: 64, color: Colors.red),
                const SizedBox(height: 16),
                const Text(
                  'Soru üretilemedi',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Sorular yüklenemedi. Lütfen internet bağlantınızı kontrol edin ve tekrar deneyin.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                ElevatedButton.icon(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.arrow_back),
                  label: const Text('Geri Dön'),
                ),
              ],
            ),
          ),
        ),
      );
    }
    
    final currentQuestion = exam.questions[currentQuestionIndex];
    final progress = (currentQuestionIndex + 1) / exam.questions.length;
    final Uint8List? questionImageBytes = currentQuestion.imageBytes;
    final bool hasImage = questionImageBytes != null && questionImageBytes.isNotEmpty;
    final bool showTopicChip = !hasImage && currentQuestion.topic.isNotEmpty;

    return WillPopScope(
      onWillPop: () async {
        final shouldExit = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Sınavdan Çık'),
            content: const Text('Sınavdan çıkmak istediğinizden emin misiniz? Cevaplarınız kaydedilmeyecek.'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Hayır'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Evet'),
              ),
            ],
          ),
        );
        return shouldExit ?? false;
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(exam.name),
          actions: [
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: remainingSeconds < 300 ? Colors.red : Colors.blue,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.timer, size: 18, color: Colors.white),
                      const SizedBox(width: 4),
                      Text(
                        _formatTime(remainingSeconds),
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        body: Column(
          children: [
            // İlerleme çubuğu
            LinearProgressIndicator(
              value: progress,
              backgroundColor: Colors.grey[300],
              minHeight: 6,
            ),
            
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Soru bilgisi
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Soru ${currentQuestionIndex + 1}/${exam.questions.length}',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        if (showTopicChip)
                          Chip(
                            label: Text(currentQuestion.topic),
                            backgroundColor: Colors.blue[100],
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    
                    // Soru metni
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (questionImageBytes != null) ...[
                              ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: Image.memory(
                                  questionImageBytes,
                                  fit: BoxFit.contain,
                                  gaplessPlayback: true,
                                ),
                              ),
                              if (currentQuestion.questionText.isNotEmpty)
                                const SizedBox(height: 12),
                            ],
                            if (currentQuestion.questionText.isNotEmpty)
                              Text(
                                currentQuestion.questionText,
                                style: const TextStyle(fontSize: 16),
                              ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    
                    // Şıklar
                    ...List.generate(
                      currentQuestion.options.length,
                      (index) => _OptionButton(
                        option: String.fromCharCode(65 + index), // A, B, C, D, E
                        text: currentQuestion.options[index],
                        isSelected: answers[currentQuestion.id] == index,
                        onTap: () {
                          setState(() {
                            answers[currentQuestion.id] = index;
                          });
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
            
            // Alt navigasyon
            Container(
              padding: const EdgeInsets.all(16.0),
              decoration: BoxDecoration(
                color: Colors.transparent,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 4,
                    offset: const Offset(0, -2),
                  ),
                ],
              ),
              child: Row(
                children: [
                  // Önceki soru
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Colors.blue),
                      ),
                      onPressed: currentQuestionIndex > 0
                          ? () {
                              setState(() {
                                currentQuestionIndex--;
                              });
                            }
                          : null,
                      icon: const Icon(Icons.arrow_back, color: Colors.white,),
                      label: const Text('Önceki',style: TextStyle(color: Colors.white),),
                    ),
                  ),
                  const SizedBox(width: 16),
                  
                  // Sonraki soru veya Bitir
                  Expanded(
                    child: currentQuestionIndex < exam.questions.length - 1
                        ? ElevatedButton.icon(
                            onPressed: () {
                              setState(() {
                                currentQuestionIndex++;
                              });
                            },
                            icon: const Icon(Icons.arrow_forward, color: Colors.white,),
                             style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.blue,

                            ),
                            label: const Text('Sonraki',style: TextStyle(color: Colors.white),),
                          )
                        : ElevatedButton.icon(
                            onPressed: () {
                              showDialog(
                                context: context,
                                builder: (context) => AlertDialog(
                                  title: const Text('Sınavı Bitir'),
                                  content: const Text('Sınavı bitirmek istediğinizden emin misiniz?'),
                                  actions: [
                                    TextButton(
                                      onPressed: () => Navigator.pop(context),
                                      child: const Text('Hayır'),
                                    ),
                                    ElevatedButton(
                                      onPressed: () {
                                        Navigator.pop(context);
                                        _finishExam();
                                      },
                                      child: const Text('Evet, Bitir'),
                                    ),
                                  ],
                                ),
                              );
                            },
                            icon: const Icon(Icons.check),
                            label: const Text('Bitir'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.green,
                            ),
                          ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OptionButton extends StatelessWidget {
  final String option;
  final String text;
  final bool isSelected;
  final VoidCallback onTap;

  const _OptionButton({
    required this.option,
    required this.text,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(16.0),
          decoration: BoxDecoration(
            color: isSelected ? Colors.blue[100] : Colors.transparent,
            border: Border.all(
              color: isSelected ? Colors.blue : Colors.grey[300]!,
              width: 2,
            ),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: isSelected ? Colors.blue : Colors.grey[300],
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    option,
                    style: TextStyle(
                      color: isSelected ? Colors.white : Colors.black,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  text.trim().isEmpty ? 'Seçenek $option' : text,
                  style: TextStyle(
                    color: isSelected ? Colors.black : Colors.white,
                    fontSize: 14,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
