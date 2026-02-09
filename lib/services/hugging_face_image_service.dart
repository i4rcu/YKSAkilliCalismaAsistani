import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../utils/api_keys.dart';

class HuggingFaceImageService {
  const HuggingFaceImageService();

  Future<Uint8List> fetchImageBytesById(String id) async {
    final baseUrl = _baseUrl;
    if (baseUrl.isEmpty) {
      throw Exception(
        'Hugging Face dataset base URL is not configured. '
        'Set HUGGINGFACE_DATASET_BASE_URL or HUGGINGFACE_DATASET_ID (and optional HUGGINGFACE_DATASET_PATH_PREFIX).',
      );
    }

    final headers = <String, String>{'Accept': 'image/*'};
    if (ApiKeys.huggingFaceApiKey.trim().isNotEmpty) {
      headers['Authorization'] = 'Bearer ${ApiKeys.huggingFaceApiKey.trim()}';
    }

    final fileName = id.toLowerCase().endsWith('.png') ? id : '$id.png';
    final url = _joinUrl(baseUrl, fileName);
    final response = await http.get(Uri.parse(url), headers: headers);

    if (response.statusCode == 200 && response.bodyBytes.isNotEmpty) {
      return Uint8List.fromList(response.bodyBytes);
    }

    if (response.statusCode == 401 || response.statusCode == 403) {
      throw Exception(
        'Hugging Face image request not authorized ($url): ${response.statusCode} ${response.reasonPhrase}',
      );
    }

    throw Exception(
      'Image not found for id="$id" at $url (status=${response.statusCode})',
    );
  }

  String get _baseUrl {
    final explicit = ApiKeys.huggingFaceDatasetBaseUrl.trim();
    if (explicit.isNotEmpty) {
      return explicit;
    }

    final datasetId = ApiKeys.huggingFaceDatasetId.trim();
    if (datasetId.isEmpty) return '';

    final prefix = ApiKeys.huggingFaceDatasetPathPrefix.trim();
    final root = 'https://huggingface.co/datasets/$datasetId/resolve/main/';
    return prefix.isEmpty ? root : _joinUrl(root, prefix);
  }

  String _joinUrl(String base, String path) {
    final b = base.endsWith('/') ? base : '$base/';
    final p = path.startsWith('/') ? path.substring(1) : path;
    return '$b$p';
  }
}
