import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/exam_type.dart';
import '../utils/api_keys.dart';

/// Service to store AI-generated questions to GitHub repository
class GitHubStorageService {
  static const String _repoOwner = 'i4rcu';
  static const String _repoName = 'Questions';
  static const String _branch = 'main';
  
  String? _githubToken;
  
  GitHubStorageService() {
    // Auto-load GitHub token from api_keys.dart
    _githubToken = ApiKeys.githubToken;
  }
  
  /// Set GitHub personal access token for authentication
  void setGitHubToken(String token) {
    _githubToken = token;
  }
  
  /// Upload generated questions to GitHub in the correct structure
  /// 
  /// Structure: exam/section/difficulty/SUBJECT.json
  /// Example: TYT/Easy/Matematik.json or AYT/Say/Medium/Fizik.json
  Future<void> uploadQuestions({
    required ExamSection examSection,
    required String subject,
    required List<Map<String, dynamic>> questions,
  }) async {
    if (_githubToken == null || _githubToken!.isEmpty) {
      throw Exception('GitHub token not set. Please configure GitHub access token first.');
    }
    
    final filePath = _buildFilePath(examSection, subject);
    final fileContent = _formatQuestionsAsJson(questions);
    
    try {
      // First, try to get the file to see if it exists
      final existingContent = await _getFileContent(filePath);
      
      if (existingContent != null) {
        // File exists, merge with existing questions
        await _updateFile(filePath, fileContent, existingContent['sha']);
      } else {
        // File doesn't exist, create new file
        await _createFile(filePath, fileContent);
      }
    } catch (e) {
      throw Exception('Error uploading questions to GitHub: $e');
    }
  }
  
  /// Build the correct file path based on exam section and subject
  String _buildFilePath(ExamSection examSection, String subject) {
    final examType = examSection.examType == ExamType.tyt ? 'TYT' : 'AYT';
    final difficulty = examSection.difficultyLevel.displayName;
    final subjectFileName = _normalizeSubjectFileName(subject);
    
    if (examSection.examType == ExamType.tyt) {
      // TYT structure: TYT/Easy/SUBJECT.json
      return '$examType/$difficulty/$subjectFileName.json';
    } else {
      // AYT structure: AYT/Say/Easy/SUBJECT.json
      final section = examSection.aytType!.value;
      return '$examType/$section/$difficulty/$subjectFileName.json';
    }
  }

  /// Normalize subject names to match the GitHub repo's existing filenames.
  /// This prevents creating new files like "Din Kültürü.json" when the repo uses "DİN.json".
  String _normalizeSubjectFileName(String subject) {
    final s = subject.trim();

    // Common canonical filenames used in the repo.
    const map = {
      'Türkçe': 'TÜRKÇE',
      'Turkce': 'TÜRKÇE',
      'TÜRKÇE': 'TÜRKÇE',

      'Tarih': 'TARİH',
      'TARİH': 'TARİH',

      'Coğrafya': 'COĞRAFYA',
      'Cografya': 'COĞRAFYA',
      'COĞRAFYA': 'COĞRAFYA',

      'Felsefe': 'FELSEFE',
      'FELSEFE': 'FELSEFE',

      'Din': 'DİN',
      'Din Kültürü': 'DİN',
      'Din Kulturu': 'DİN',
      'DİN': 'DİN',

      'Matematik': 'Matematik',
      'Geometri': 'Geometri',
      'Fizik': 'Fizik',
      'Kimya': 'Kimya',
      'Biyoloji': 'Biyoloji',
      'Edebiyat': 'Edebiyat',
      'Mantık': 'Mantık',
      'Mantik': 'Mantık',
      'Psikoloji': 'Psikoloji',
      'Sosyoloji': 'Sosyoloji',
    };

    return map[s] ?? s;
  }
  
  /// Format questions as properly indented JSON
  String _formatQuestionsAsJson(List<Map<String, dynamic>> questions) {
    const encoder = JsonEncoder.withIndent('  ');
    return encoder.convert(questions);
  }
  
  /// Get existing file content from GitHub
  Future<Map<String, dynamic>?> _getFileContent(String filePath) async {
    final url = Uri.parse(
      'https://api.github.com/repos/$_repoOwner/$_repoName/contents/$filePath?ref=$_branch',
    );
    
    final response = await http.get(
      url,
      headers: {
        'Authorization': 'Bearer $_githubToken',
        'Accept': 'application/vnd.github.v3+json',
      },
    );
    
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return {
        'content': utf8.decode(base64Decode(data['content'].replaceAll('\n', ''))),
        'sha': data['sha'],
      };
    } else if (response.statusCode == 404) {
      return null; // File doesn't exist
    } else {
      throw Exception('Failed to check file: ${response.statusCode} - ${response.body}');
    }
  }
  
  /// Create a new file on GitHub
  Future<void> _createFile(String filePath, String content) async {
    final url = Uri.parse(
      'https://api.github.com/repos/$_repoOwner/$_repoName/contents/$filePath',
    );
    
    final response = await http.put(
      url,
      headers: {
        'Authorization': 'Bearer $_githubToken',
        'Accept': 'application/vnd.github.v3+json',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'message': 'Add AI-generated questions for $filePath',
        'content': base64Encode(utf8.encode(content)),
        'branch': _branch,
      }),
    );
    
    if (response.statusCode != 201) {
      throw Exception('Failed to create file: ${response.statusCode} - ${response.body}');
    }
  }
  
  /// Update an existing file on GitHub (merge with existing questions)
  Future<void> _updateFile(String filePath, String newContent, String sha) async {
    // Parse existing and new questions
    final existingQuestions = await _getFileContent(filePath);
    if (existingQuestions == null) {
      throw Exception('File disappeared during update');
    }
    
    final existingList = jsonDecode(existingQuestions['content']) as List<dynamic>;
    final newList = jsonDecode(newContent) as List<dynamic>;

    // Merge questions with simple de-duplication (by question text + options).
    final mergedQuestions = <dynamic>[];
    final seenKeys = <String>{};

    void addIfUnique(dynamic q) {
      if (q is! Map<String, dynamic>) {
        mergedQuestions.add(q);
        return;
      }

      final text = (q['text'] ?? q['questionText'] ?? '').toString().trim();
      final options = q['options'];
      final optionTexts = <String>[];
      if (options is List) {
        for (final opt in options) {
          if (opt is Map<String, dynamic>) {
            optionTexts.add((opt['text'] ?? '').toString().trim());
          } else {
            optionTexts.add(opt.toString().trim());
          }
        }
      }

      final key = '${text.toLowerCase()}|${optionTexts.map((e) => e.toLowerCase()).join('|')}';
      if (text.isNotEmpty && !seenKeys.contains(key)) {
        seenKeys.add(key);
        mergedQuestions.add(q);
      }
    }

    for (final q in existingList) {
      addIfUnique(q);
    }
    for (final q in newList) {
      addIfUnique(q);
    }

    final mergedContent = _formatQuestionsAsJson(
      mergedQuestions.cast<Map<String, dynamic>>(),
    );
    
    final url = Uri.parse(
      'https://api.github.com/repos/$_repoOwner/$_repoName/contents/$filePath',
    );
    
    final response = await http.put(
      url,
      headers: {
        'Authorization': 'Bearer $_githubToken',
        'Accept': 'application/vnd.github.v3+json',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'message': 'Update with new AI-generated questions for $filePath',
        'content': base64Encode(utf8.encode(mergedContent)),
        'sha': sha,
        'branch': _branch,
      }),
    );
    
    if (response.statusCode != 200) {
      throw Exception('Failed to update file: ${response.statusCode} - ${response.body}');
    }
  }
  
  /// Verify if the repository structure exists, create folders if needed
  /// Note: GitHub doesn't have empty folders, so this creates a .gitkeep file
  Future<void> ensureRepositoryStructure() async {
    // Structure to create (Turkish difficulty names)
    final paths = [
      'TYT/Kolay',
      'TYT/Orta',
      'TYT/Zor',
      'AYT/Say/Kolay',
      'AYT/Say/Orta',
      'AYT/Say/Zor',
      'AYT/Soz/Kolay',
      'AYT/Soz/Orta',
      'AYT/Soz/Zor',
      'AYT/Es/Kolay',
      'AYT/Es/Orta',
      'AYT/Es/Zor',
    ];
    
    for (final path in paths) {
      try {
        await _createFile('$path/.gitkeep', '');
      } catch (e) {
        // Ignore errors (folder might already exist)
      }
    }
  }
}
