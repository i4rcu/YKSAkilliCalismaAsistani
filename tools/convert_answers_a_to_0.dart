import 'dart:convert';
import 'dart:io';

const Map<String, int> _letterToIndex = {
  'A': 0,
  'B': 1,
  'C': 2,
  'D': 3,
  'E': 4,
};

Future<void> main(List<String> args) async {
  final directoryPath = args.isNotEmpty ? args.first : 'lib/question_with_photo';
  final directory = Directory(directoryPath);

  if (!directory.existsSync()) {
    stderr.writeln('Directory not found: $directoryPath');
    exitCode = 2;
    return;
  }

  final jsonFiles = directory
      .listSync(recursive: false, followLinks: false)
      .whereType<File>()
      .where((f) => f.path.toLowerCase().endsWith('.json'))
      .toList()
    ..sort((a, b) => a.path.compareTo(b.path));

  if (jsonFiles.isEmpty) {
    stdout.writeln('No .json files found under: $directoryPath');
    return;
  }

  var filesChanged = 0;
  var answersChanged = 0;
  var filesUnchanged = 0;
  var filesSkippedInvalidJson = 0;

  for (final file in jsonFiles) {
    final raw = await file.readAsString();

    dynamic decoded;
    try {
      decoded = jsonDecode(raw);
    } catch (e) {
      stderr.writeln('Skipping (invalid JSON): ${file.path}\n$e');
      filesSkippedInvalidJson++;
      continue;
    }

    var changedInFile = 0;
    _walkAndNormalizeAnswers(decoded, (count) {
      changedInFile += count;
    });

    if (changedInFile == 0) {
      filesUnchanged++;
      continue;
    }

    final formatted = '${const JsonEncoder.withIndent('  ').convert(decoded)}\n';
    await file.writeAsString(formatted);

    filesChanged++;
    answersChanged += changedInFile;
    stdout.writeln('Updated ${file.path} ($changedInFile answer changes)');
  }

  stdout.writeln(
    'Done. Files changed: $filesChanged, answer updates: $answersChanged, files unchanged: $filesUnchanged, invalid JSON skipped: $filesSkippedInvalidJson',
  );
}

void _walkAndNormalizeAnswers(dynamic node, void Function(int changedCount) onChanged) {
  if (node is List) {
    for (final item in node) {
      _walkAndNormalizeAnswers(item, onChanged);
    }
    return;
  }

  if (node is Map) {
    // The user asked specifically for `answer`.
    if (node.containsKey('answer')) {
      final normalized = _normalizeAnswerValue(node['answer']);
      if (normalized != null && node['answer'] != normalized) {
        node['answer'] = normalized;
        onChanged(1);
      }
    }

    // Also normalize `correctAnswer` if present (harmless; keeps data consistent).
    if (node.containsKey('correctAnswer')) {
      final normalized = _normalizeAnswerValue(node['correctAnswer']);
      if (normalized != null && node['correctAnswer'] != normalized) {
        node['correctAnswer'] = normalized;
        onChanged(1);
      }
    }

    for (final value in node.values) {
      _walkAndNormalizeAnswers(value, onChanged);
    }
  }
}

int? _normalizeAnswerValue(dynamic value) {
  if (value == null) return null;

  if (value is int) {
    if (value >= 0 && value <= 4) return value;
    return null;
  }

  final s = value.toString().trim();
  if (s.isEmpty) return null;

  // Numeric strings "0".."4"
  final asInt = int.tryParse(s);
  if (asInt != null) {
    if (asInt >= 0 && asInt <= 4) return asInt;
    return null;
  }

  // Letter strings A..E (case-insensitive)
  if (s.length == 1) {
    final upper = s.toUpperCase();
    return _letterToIndex[upper];
  }

  return null;
}
