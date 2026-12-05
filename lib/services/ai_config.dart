const String kGeminiApiKey = String.fromEnvironment('GEMINI_API_KEY');

const String kEmbeddingModel = 'gemini-embedding-001';
const int kEmbeddingDims = 768;

bool get aiEnabled => kGeminiApiKey.isNotEmpty;
