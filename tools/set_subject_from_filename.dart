import 'dart:convert';
import 'dart:io';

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
  var subjectsChanged = 0;
  var filesSkipped = 0;

  for (final file in jsonFiles) {
    final subjectFromFilename = _basenameWithoutExtension(file.path);

    final raw = await file.readAsString();
    dynamic decoded;
    try {
      decoded = jsonDecode(raw);
    } catch (e) {
      stderr.writeln('Skipping (invalid JSON): ${file.path}\n$e');
      filesSkipped++;
      continue;
    }

    var changedInFile = 0;
    _walkAndUpdateSubject(decoded, subjectFromFilename, (count) {
      changedInFile += count;
    });

    if (changedInFile == 0) {
      filesSkipped++;
      continue;
    }

    final formatted = '${const JsonEncoder.withIndent('  ').convert(decoded)}\n';
    await file.writeAsString(formatted);

    filesChanged++;
    subjectsChanged += changedInFile;
    stdout.writeln(
      'Updated ${file.path} -> subject="$subjectFromFilename" ($changedInFile changes)',
    );
  }

  stdout.writeln(
    'Done. Files changed: $filesChanged, subject updates: $subjectsChanged, files unchanged/skipped: $filesSkipped',
  );
}

void _walkAndUpdateSubject(
  dynamic node,
  String subject,
  void Function(int changedCount) onChanged,
) {
  if (node is List) {
    for (final item in node) {
      _walkAndUpdateSubject(item, subject, onChanged);
    }
    return;
  }

  if (node is Map) {
    if (node.containsKey('subject') && node['subject'] != subject) {
      node['subject'] = subject;
      onChanged(1);
    }

    for (final value in node.values) {
      _walkAndUpdateSubject(value, subject, onChanged);
    }
  }
}

String _basenameWithoutExtension(String path) {
  var normalized = path.replaceAll('\\', '/');
  final lastSlash = normalized.lastIndexOf('/');
  if (lastSlash != -1) {
    normalized = normalized.substring(lastSlash + 1);
  }
  final lastDot = normalized.lastIndexOf('.');
  if (lastDot <= 0) return normalized;
  return normalized.substring(0, lastDot);
}
