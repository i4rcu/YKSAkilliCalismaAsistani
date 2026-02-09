import 'dart:convert';
import 'dart:io';

final _encoder = const JsonEncoder.withIndent('  ');

bool _isQuestionObject(dynamic v) => v is Map<String, dynamic> && v.containsKey('text') && v.containsKey('options');

Map<String, dynamic> _stripQuestionFields(Map<String, dynamic> q) {
  q.remove('formula');
  q.remove('learningObjective');
  q.remove('keywords');
  return q;
}

dynamic _transform(dynamic value) {
  if (value is List) {
    for (var i = 0; i < value.length; i++) {
      value[i] = _transform(value[i]);
    }
    return value;
  }

  if (value is Map) {
    final map = value.cast<String, dynamic>();
    if (_isQuestionObject(map)) {
      _stripQuestionFields(map);
      return map;
    }

    for (final key in map.keys.toList()) {
      map[key] = _transform(map[key]);
    }
    return map;
  }

  return value;
}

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
    final raw = utf8.decode(file.readAsBytesSync());

    dynamic jsonValue;
    try {
      jsonValue = jsonDecode(raw);
    } catch (e) {
      stderr.writeln('Failed to parse JSON: ${file.path}\n$e');
      exitCode = 1;
      return;
    }

    final transformed = _transform(jsonValue);
    final formatted = '${_encoder.convert(transformed)}\n';

    if (formatted != raw) {
      file.writeAsStringSync(formatted, encoding: utf8);
      updated++;
    }
  }

  stdout.writeln('Stripped fields + formatted $updated / ${files.length} JSON file(s).');
}
