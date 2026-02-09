import 'dart:convert';
import 'dart:io';

final _encoder = const JsonEncoder.withIndent('  ');

void main(List<String> args) {
  final root = Directory('lib/Questions Templates');
  if (!root.existsSync()) {
    stderr.writeln('Folder not found: ${root.path}');
    exitCode = 2;
    return;
  }

  final files = root
      .listSync(recursive: true, followLinks: false)
      .whereType<File>()
      .where((f) => f.path.toLowerCase().endsWith('.json'))
      .toList();

  var updated = 0;
  for (final file in files) {
    final bytes = file.readAsBytesSync();
    final raw = utf8.decode(bytes);

    dynamic jsonValue;
    try {
      jsonValue = jsonDecode(raw);
    } catch (e) {
      stderr.writeln('Failed to parse JSON: ${file.path}\n$e');
      exitCode = 1;
      return;
    }

    final formatted = '${_encoder.convert(jsonValue)}\n';
    if (formatted != raw) {
      file.writeAsStringSync(formatted, encoding: utf8);
      updated++;
    }
  }

  stdout.writeln('Formatted $updated / ${files.length} JSON file(s).');
}
