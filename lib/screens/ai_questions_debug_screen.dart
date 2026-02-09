import 'package:flutter/material.dart';
import 'dart:convert';
import 'dart:typed_data';

import '../services/ai_question_service.dart';
import '../models/question.dart';

class AIQuestionsDebugScreen extends StatefulWidget {
  const AIQuestionsDebugScreen({super.key});

  @override
  State<AIQuestionsDebugScreen> createState() => _AIQuestionsDebugScreenState();
}

class _AIQuestionsDebugScreenState extends State<AIQuestionsDebugScreen> {
  final AIQuestionService _aiQuestionService = AIQuestionService();
  Map<String, int> stats = {};
  Map<String, List<Question>> allQuestions = {};
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => isLoading = true);
    
    // İstatistikleri al
    stats = await _aiQuestionService.getAIQuestionStats();
    
    // Her ders için soruları yükle
    for (var topic in stats.keys) {
      final questions = await _aiQuestionService.getStoredAIQuestions(topic);
      allQuestions[topic] = questions;
    }
    
    setState(() => isLoading = false);
  }

  Future<void> _clearAll() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Tüm AI Sorularını Sil'),
        content: const Text('Bankadaki tüm AI soruları silinecek. Emin misiniz?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('İptal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Sil'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await _aiQuestionService.clearAllAIQuestions();
      _loadData();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Tüm AI soruları silindi')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('AI Soru Bankası'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadData,
          ),
          IconButton(
            icon: const Icon(Icons.delete_forever),
            onPressed: _clearAll,
          ),
        ],
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : stats.isEmpty
              ? const Center(
                  child: Text(
                    'Henüz AI sorusu üretilmemiş',
                    style: TextStyle(fontSize: 16),
                  ),
                )
              : ListView(
                  children: [
                    // Özet kart
                    Card(
                      margin: const EdgeInsets.all(16),
                      color: Colors.blue[50],
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          children: [
                            Text(
                              'Toplam ${stats.length} ders',
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Toplam ${stats.values.fold(0, (a, b) => a + b)} soru',
                              style: const TextStyle(fontSize: 16),
                            ),
                          ],
                        ),
                      ),
                    ),

                    // Her ders için liste
                    ...stats.entries.map((entry) {
                      final topic = entry.key;
                      final count = entry.value;
                      final questions = allQuestions[topic] ?? [];

                      return ExpansionTile(
                        leading: CircleAvatar(
                          backgroundColor: Colors.blue,
                          child: Text(
                            count.toString(),
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        title: Text(
                          topic,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text('$count soru'),
                        children: questions.map((q) {
                          Uint8List? imageBytes;
                          if (q.imageBase64 != null && q.imageBase64!.isNotEmpty) {
                            try {
                              imageBytes = base64Decode(q.imageBase64!);
                            } catch (e) {
                              print('❌ Debug ekranında görsel çözümlenemedi (${q.id}): $e');
                            }
                          }
                          return Card(
                            margin: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 8,
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Colors.orange,
                                          borderRadius: BorderRadius.circular(4),
                                        ),
                                        child: Text(
                                          'Zorluk: ${q.difficulty}/5',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          'ID: ${q.id}',
                                          style: const TextStyle(
                                            fontSize: 10,
                                            color: Colors.grey,
                                          ),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  if (imageBytes != null) ...[
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(8),
                                      child: Image.memory(
                                        imageBytes,
                                        fit: BoxFit.contain,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                  ],
                                  Text(
                                    q.questionText,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  ...q.options.asMap().entries.map((e) {
                                    final isCorrect = e.key == q.correctAnswer;
                                    return Padding(
                                      padding: const EdgeInsets.symmetric(vertical: 2),
                                      child: Row(
                                        children: [
                                          Text(
                                            '${String.fromCharCode(65 + e.key)}) ',
                                            style: TextStyle(
                                              fontWeight: isCorrect
                                                  ? FontWeight.bold
                                                  : FontWeight.normal,
                                              color: isCorrect
                                                  ? Colors.green
                                                  : Colors.black,
                                            ),
                                          ),
                                          Expanded(
                                            child: Text(
                                              e.value,
                                              style: TextStyle(
                                                fontWeight: isCorrect
                                                    ? FontWeight.bold
                                                    : FontWeight.normal,
                                                color: isCorrect
                                                    ? Colors.green
                                                    : Colors.black,
                                              ),
                                            ),
                                          ),
                                          if (isCorrect)
                                            const Icon(
                                              Icons.check_circle,
                                              color: Colors.green,
                                              size: 16,
                                            ),
                                        ],
                                      ),
                                    );
                                  }),
                                  if (q.explanation != null && q.explanation!.isNotEmpty) ...[
                                    const Divider(),
                                    Row(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        const Icon(
                                          Icons.info_outline,
                                          size: 16,
                                          color: Colors.blue,
                                        ),
                                        const SizedBox(width: 4),
                                        Expanded(
                                          child: Text(
                                            q.explanation ?? '',
                                            style: const TextStyle(
                                              fontSize: 12,
                                              fontStyle: FontStyle.italic,
                                              color: Colors.black87,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          );
                        }).toList(),
                      );
                    }),
                  ],
                ),
    );
  }
}
