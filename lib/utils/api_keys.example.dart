// Copy this file to `api_keys.dart` and fill in your keys.
// This example is safe to commit.

class ApiKeys {
  static const String huggingFaceApiKey = String.fromEnvironment(
    'HUGGINGFACE_API_KEY',
    defaultValue: '',
  );

  /// Hugging Face dataset id, e.g. "username/dataset".
  static const String huggingFaceDatasetId = String.fromEnvironment(
    'HUGGINGFACE_DATASET_ID',
    defaultValue: 'i4rcu/Questions',
  );

  /// Optional path prefix inside the dataset repo (e.g. "images/").
  static const String huggingFaceDatasetPathPrefix = String.fromEnvironment(
    'HUGGINGFACE_DATASET_PATH_PREFIX',
    defaultValue: 'images',
  );

  /// Optional explicit base URL override.
  static const String huggingFaceDatasetBaseUrl = String.fromEnvironment(
    'HUGGINGFACE_DATASET_BASE_URL',
    defaultValue: '',
  );

  static const String githubToken = String.fromEnvironment(
    'GITHUB_TOKEN',
    defaultValue: '',
  );
}
