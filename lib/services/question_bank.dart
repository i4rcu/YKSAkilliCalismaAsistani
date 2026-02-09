import 'dart:math';
import '../models/question.dart';

class QuestionBank {
  // Gerçek YKS soru örnekleri ve konuları
  
  static final Map<String, List<QuestionTemplate>> _questionTemplates = {
    // MATEMATİK
    'Kümeler': [
      QuestionTemplate(
        topic: 'Kümeler',
        subjectId: 'mat',
        questionTemplate: 'A = {x | x ∈ Z, -3 ≤ x ≤ 5} kümesi için s(A) kaçtır?',
        options: ['7', '8', '9', '10', '11'],
        correctAnswer: 2,
        explanation: 'A kümesinde -3, -2, -1, 0, 1, 2, 3, 4, 5 olmak üzere 9 eleman vardır.',
        difficulty: 1,
      ),
      QuestionTemplate(
        topic: 'Kümeler',
        subjectId: 'mat',
        questionTemplate: 'A ∩ B = ∅ ve A ∪ B = {1,2,3,4,5,6} ise A ve B kümelerinin eleman sayıları toplamı en az kaç olabilir?',
        options: ['6', '7', '8', '9', '10'],
        correctAnswer: 0,
        explanation: 'Kesişimleri boş küme olduğundan birbirinden farklı elemanlar içerirler. Minimum durumda her küme 3\'er eleman içerir.',
        difficulty: 3,
      ),
    ],
    
    'Fonksiyonlar': [
      QuestionTemplate(
        topic: 'Fonksiyonlar',
        subjectId: 'mat',
        questionTemplate: 'f(x) = 2x - 3 fonksiyonu için f⁻¹(5) kaçtır?',
        options: ['2', '3', '4', '5', '6'],
        correctAnswer: 2,
        explanation: 'f(x) = 5 ⟹ 2x - 3 = 5 ⟹ 2x = 8 ⟹ x = 4',
        difficulty: 2,
      ),
      QuestionTemplate(
        topic: 'Fonksiyonlar',
        subjectId: 'mat',
        questionTemplate: 'f: R → R, f(x) = x² - 4x + 3 fonksiyonunun görüntü kümesi aşağıdakilerden hangisidir?',
        options: ['[-1, ∞)', '[0, ∞)', '[1, ∞)', '[3, ∞)', 'R'],
        correctAnswer: 0,
        explanation: 'Parabolün tepe noktası (2, -1) olduğundan minimum değer -1\'dir. Görüntü kümesi [-1, ∞)',
        difficulty: 3,
      ),
    ],

    'Türev': [
      QuestionTemplate(
        topic: 'Türev',
        subjectId: 'mat',
        questionTemplate: 'f(x) = x³ - 6x² + 9x + 2 fonksiyonunun yerel maksimum noktası kaçtır?',
        options: ['x = 1', 'x = 2', 'x = 3', 'x = -1', 'x = 0'],
        correctAnswer: 0,
        explanation: 'f\'(x) = 3x² - 12x + 9 = 0 ⟹ x² - 4x + 3 = 0 ⟹ x = 1 veya x = 3. İkinci türev testi ile x = 1 maksimum nokta.',
        difficulty: 4,
      ),
    ],

    // FİZİK
    'Hareket': [
      QuestionTemplate(
        topic: 'Hareket',
        subjectId: 'fiz',
        questionTemplate: 'Bir cisim 20 m/s hızla atıldığında 40 metre yüksekliğe çıkıyor. Yerçekimi ivmesi kaç m/s²\'dir? (Hava direnci ihmal edilecek)',
        options: ['5', '8', '10', '12', '15'],
        correctAnswer: 2,
        explanation: 'v² = v₀² - 2gh ⟹ 0 = (20)² - 2g(40) ⟹ g = 400/80 = 5 m/s² (yukarı yön için)',
        difficulty: 3,
      ),
      QuestionTemplate(
        topic: 'Hareket',
        subjectId: 'fiz',
        questionTemplate: 'Düzgün hızlanan bir araç 5 saniyede hızını 10 m/s\'den 30 m/s\'ye çıkarıyor. İvmesi kaç m/s²\'dir?',
        options: ['2', '3', '4', '5', '6'],
        correctAnswer: 2,
        explanation: 'a = Δv/Δt = (30-10)/5 = 20/5 = 4 m/s²',
        difficulty: 1,
      ),
    ],

    'Kuvvet': [
      QuestionTemplate(
        topic: 'Kuvvet',
        subjectId: 'fiz',
        questionTemplate: '2 kg kütleli bir cisme 10 N kuvvet uygulanıyor. Cismin ivmesi kaç m/s²\'dir?',
        options: ['2', '4', '5', '8', '20'],
        correctAnswer: 2,
        explanation: 'F = ma ⟹ a = F/m = 10/2 = 5 m/s²',
        difficulty: 1,
      ),
    ],

    // KİMYA
    'Atom ve Periyodik Sistem': [
      QuestionTemplate(
        topic: 'Atom ve Periyodik Sistem',
        subjectId: 'kim',
        questionTemplate: 'Bir elementin atom numarası 17\'dir. Bu element periyodik tablonun hangi grubundadır?',
        options: ['15. grup', '16. grup', '17. grup', '18. grup', '1. grup'],
        correctAnswer: 2,
        explanation: '17 elektronu olan element Klor (Cl) olup, halojenler grubunda (17. grup) yer alır.',
        difficulty: 2,
      ),
    ],

    'Kimyasal Bağlar': [
      QuestionTemplate(
        topic: 'Kimyasal Bağlar',
        subjectId: 'kim',
        questionTemplate: 'H₂O molekülünde kaç tane polar kovalent bağ vardır?',
        options: ['1', '2', '3', '4', '5'],
        correctAnswer: 1,
        explanation: 'Su molekülünde oksijen ile iki hidrojen atomu arasında 2 polar kovalent bağ bulunur.',
        difficulty: 1,
      ),
    ],

    // BİYOLOJİ
    'Hücre': [
      QuestionTemplate(
        topic: 'Hücre',
        subjectId: 'biy',
        questionTemplate: 'Protein sentezinin gerçekleştiği organelin adı nedir?',
        options: ['Mitokondri', 'Ribozom', 'Golgi', 'Lizozom', 'Kloroplast'],
        correctAnswer: 1,
        explanation: 'Protein sentezi ribozomlarda gerçekleşir.',
        difficulty: 1,
      ),
    ],

    'Genetik': [
      QuestionTemplate(
        topic: 'Genetik',
        subjectId: 'biy',
        questionTemplate: 'İnsanda kaç çift homolog kromozom bulunur?',
        options: ['22', '23', '44', '46', '92'],
        correctAnswer: 1,
        explanation: 'İnsanda 23 çift (46 adet) kromozom bulunur.',
        difficulty: 1,
      ),
    ],

    // TÜRKÇE
    'Anlatım Teknikleri': [
      QuestionTemplate(
        topic: 'Anlatım Teknikleri',
        subjectId: 'tur',
        questionTemplate: 'Bir olayın, konunun veya durumun ayrıntılı olarak anlatılması hangi anlatım tekniğidir?',
        options: ['Özetleme', 'Betimleme', 'Öyküleme', 'Tanımlama', 'Açıklama'],
        correctAnswer: 1,
        explanation: 'Betimleme, bir nesne, olay veya durumu ayrıntılarıyla canlandırma tekniğidir.',
        difficulty: 1,
      ),
    ],

    'Paragraf': [
      QuestionTemplate(
        topic: 'Paragraf',
        subjectId: 'tur',
        questionTemplate: 'Bir paragrafta ana düşünceyi destekleyen cümlelere ne ad verilir?',
        options: ['Giriş cümlesi', 'Sonuç cümlesi', 'Ana fikir', 'Yardımcı düşünce', 'Konu cümlesi'],
        correctAnswer: 3,
        explanation: 'Yardımcı düşünceler, ana düşünceyi destekleyen, açıklayan cümlelerdir.',
        difficulty: 1,
      ),
    ],
  };

  static List<Question> generateQuestionsForTopic(String topic, int count, {int? targetDifficulty}) {
    final templates = _questionTemplates[topic];
    if (templates == null || templates.isEmpty) {
      return [];
    }

    final random = Random();
    final questions = <Question>[];
    
    for (int i = 0; i < count; i++) {
      final template = templates[random.nextInt(templates.length)];
      
      // Hedef zorluk seviyesi varsa ona yakın sorular seç
      if (targetDifficulty != null) {
        final suitableTemplates = templates
            .where((t) => (t.difficulty - targetDifficulty).abs() <= 1)
            .toList();
        if (suitableTemplates.isNotEmpty) {
          final selectedTemplate = suitableTemplates[random.nextInt(suitableTemplates.length)];
          questions.add(_createQuestionFromTemplate(selectedTemplate, i));
          continue;
        }
      }
      
      questions.add(_createQuestionFromTemplate(template, i));
    }

    return questions;
  }

  static Question _createQuestionFromTemplate(QuestionTemplate template, int index) {
    return Question(
      id: 'q_${DateTime.now().millisecondsSinceEpoch}_$index',
      subjectId: template.subjectId,
      topic: template.topic,
      questionText: template.questionTemplate,
      options: template.options,
      correctAnswer: template.correctAnswer,
      explanation: template.explanation,
      difficulty: template.difficulty,
    );
  }

  static List<String> getAllTopics() {
    return _questionTemplates.keys.toList();
  }

  static bool hasQuestionsForTopic(String topic) {
    return _questionTemplates.containsKey(topic) && 
           _questionTemplates[topic]!.isNotEmpty;
  }
}

class QuestionTemplate {
  final String topic;
  final String subjectId;
  final String questionTemplate;
  final List<String> options;
  final int correctAnswer;
  final String explanation;
  final int difficulty;

  QuestionTemplate({
    required this.topic,
    required this.subjectId,
    required this.questionTemplate,
    required this.options,
    required this.correctAnswer,
    required this.explanation,
    required this.difficulty,
  });
}
