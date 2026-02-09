import '../models/exam.dart';
import '../models/question.dart';
import '../models/subject.dart';
import 'package:uuid/uuid.dart';
import 'github_question_service.dart';

class ExamService {
  final _uuid = const Uuid();
  late final GitHubQuestionService _gitHubQuestionService;
  
  ExamService({GitHubQuestionService? gitHubQuestionService}) {
    _gitHubQuestionService = gitHubQuestionService ?? GitHubQuestionService();
  }

  // All subjects now use GitHub
  // ignore: unused_field
  static const Set<String> _githubEnabledSubjects = {'mat', 'tur', 'fiz', 'kim', 'biy', 'tar', 'cog', 'fel', 'geo', 'ede', 'man', 'psi', 'din', 'sos'};


  
  // Dersler
  static final List<Subject> _subjects = [
    Subject(
      id: 'mat',
      name: 'Matematik',
      category: 'Sayısal',
    ),
    Subject(
      id: 'fiz',
      name: 'Fizik',
      category: 'Sayısal',
    ),
    Subject(
      id: 'kim',
      name: 'Kimya',
      category: 'Sayısal',
    ),
    Subject(
      id: 'biy',
      name: 'Biyoloji',
      category: 'Sayısal',
    ),
    Subject(
      id: 'geo',
      name: 'Geometri',
      category: 'Sayısal',
    ),
    Subject(
      id: 'tur',
      name: 'Türkçe',
      category: 'Sözel',
    ),
    Subject(
      id: 'cog',
      name: 'Coğrafya',
      category: 'Sözel',
    ),
    Subject(
      id: 'fel',
      name: 'Felsefe',
      category: 'Sözel',
    ),
    Subject(
      id: 'tar',
      name: 'Tarih',
      category: 'Sözel',
    ),
    Subject(
      id: 'ede',
      name: 'Edebiyat',
      category: 'Sözel',
    ),
    Subject(
      id: 'man',
      name: 'Mantık',
      category: 'Sözel',
    ),
    Subject(
      id: 'psi',
      name: 'Psikoloji',
      category: 'Sözel',
    ),
    Subject(
      id: 'din',
      name: 'Din Kültürü',
      category: 'Sözel',
    ),
    Subject(
      id: 'sos',
      name: 'Sosyoloji',
      category: 'Sözel',
    ),
  ];

  // 100 soru için hedef dağılım
  static const Map<String, int> _baseSubjectWeights = {
    'mat': 30,
    'tur': 30,
    'fiz': 15,
    'kim': 7,
    'biy': 8,
    'geo': 10,
    'cog': 3,
    'fel': 3,
    'tar': 4,
    'ede': 15,
    'man': 3,
    'psi': 3,
    'din': 5,
    'sos': 5,
  };

  List<Subject> getSubjects() {
    return _subjects;
  }

  /// Allocate [totalQuestions] across the given [subjectIds] using the same
  /// weighting logic as `createCustomExam`.
  ///
  /// If the selected subjects have no configured weights, it falls back to
  /// equal distribution.
  Map<String, int> allocateQuestionsBySubject({
    required int totalQuestions,
    required List<String> subjectIds,
  }) {
    return _allocateQuestionsBySubject(
      totalQuestions: totalQuestions,
      subjectIds: subjectIds,
    );
  }

  // Rastgele deneme sınavı oluştur
  Future<Exam> createRandomExam(String name, int questionCount) async {
    final subjectIds = _subjects.map((s) => s.id).toList();
    return createCustomExam(
      name,
      subjectIds,
      questionCount,
      duration: 120,
    );
  }

  // Derslere göre özelleştirilmiş deneme oluştur
  Future<Exam> createCustomExam(
    String name,
    List<String> subjectIds,
    int questionCount, {
    int? targetDifficulty,
    int? difficulty,
    int duration = 90,
  }) async {
    final questions = <Question>[];

    final normalizedSubjectIds = subjectIds
        .where((id) => _baseSubjectWeights.containsKey(id))
        .toSet()
        .toList();

    if (normalizedSubjectIds.isEmpty || questionCount <= 0) {
      return Exam(
        id: _uuid.v4(),
        name: name,
        createdAt: DateTime.now(),
        questions: const [],
        duration: duration,
      );
    }

    final allocation = _allocateQuestionsBySubject(
      totalQuestions: questionCount,
      subjectIds: normalizedSubjectIds,
    );

    print('📊 Question allocation for $questionCount questions:');
    for (final entry in allocation.entries) {
      print('  ${entry.key}: ${entry.value} questions');
    }

    for (final entry in allocation.entries) {
      final subjectId = entry.key;
      final count = entry.value;
      if (count <= 0) continue;

      // Load questions from GitHub
      final githubQuestions = await _gitHubQuestionService.getQuestionsForTopic(
        subjectId,
        count,
        targetDifficulty: difficulty ?? targetDifficulty,
      );
      
      print('  🌐 $subjectId: loaded ${githubQuestions.length}/$count questions');

      // Add loaded questions
      questions.addAll(githubQuestions);
    }

    questions.shuffle();
    
    print('🎲 Total questions before final limit: ${questions.length}');
    print('🎯 Returning ${questions.length > questionCount ? questionCount : questions.length} questions');

    return Exam(
      id: _uuid.v4(),
      name: name,
      createdAt: DateTime.now(),
      questions: questions.take(questionCount).toList(),
      duration: duration,
    );
  }

  Map<String, int> _allocateQuestionsBySubject({
    required int totalQuestions,
    required List<String> subjectIds,
  }) {
    final Map<String, int> weights = {
      for (final id in subjectIds) id: _baseSubjectWeights[id] ?? 0,
    };

    final int totalWeight = weights.values.fold(0, (a, b) => a + b);
    if (totalWeight <= 0) {
      // Eşit dağıtım
      final per = totalQuestions ~/ subjectIds.length;
      final rem = totalQuestions % subjectIds.length;
      return {
        for (int i = 0; i < subjectIds.length; i++)
          subjectIds[i]: per + (i < rem ? 1 : 0),
      };
    }

    final Map<String, int> base = {};
    final List<_Remainder> remainders = [];

    int allocated = 0;
    for (final id in subjectIds) {
      final w = weights[id] ?? 0;
      final exact = (totalQuestions * w) / totalWeight;
      final floored = exact.floor();
      base[id] = floored;
      allocated += floored;
      remainders.add(_Remainder(id: id, frac: exact - floored, weight: w));
    }

    int remaining = totalQuestions - allocated;
    remainders.sort((a, b) {
      final byFrac = b.frac.compareTo(a.frac);
      if (byFrac != 0) return byFrac;
      final byWeight = (b.weight).compareTo(a.weight);
      if (byWeight != 0) return byWeight;
      return a.id.compareTo(b.id);
    });

    int idx = 0;
    while (remaining > 0 && remainders.isNotEmpty) {
      final id = remainders[idx % remainders.length].id;
      base[id] = (base[id] ?? 0) + 1;
      remaining--;
      idx++;
    }

    return base;
  }
}

class _Remainder {
  final String id;
  final double frac;
  final int weight;

  _Remainder({
    required this.id,
    required this.frac,
    required this.weight,
  });
}
