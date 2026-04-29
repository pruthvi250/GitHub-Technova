import 'package:google_generative_ai/google_generative_ai.dart';

/// Uses Gemini to predict the most likely disease when the ML model
/// returns no result (server offline) or an unrecognised label.
class GeminiDiseaseService {
  static const _apiKey = 'AIzaSyBUls0StXYTH1bpw_FQlIISw9RU4VNJ2J0';

  static final GeminiDiseaseService instance = GeminiDiseaseService._();
  GeminiDiseaseService._();

  final _model = GenerativeModel(
    model: 'gemini-2.5-flash',
    apiKey: _apiKey,
  );

  /// Returns a [GeminiDiseasePrediction] or null on failure.
  Future<GeminiDiseasePrediction?> predict(List<String> symptoms) async {
    if (symptoms.isEmpty) return null;
    try {
      // Strip intensity/duration metadata for a clean symptom list
      final clean = symptoms
          .map((s) => s.replaceAll(RegExp(r'\(.*?\)'), '').trim())
          .where((s) => s.isNotEmpty)
          .join(', ');

      final response = await _model.generateContent([
        Content.text('''
You are a medical diagnosis assistant.
Patient symptoms: $clean

Based ONLY on these symptoms, predict the single most likely disease or condition.

Reply in EXACTLY this format (no extra text, no markdown):
DISEASE: <disease name>
RISK: <low|medium|high>
CONFIDENCE: <0-100>
REASON: <one sentence explanation>
'''),
      ]);

      final text = response.text?.trim() ?? '';
      return GeminiDiseasePrediction._parse(text);
    } catch (_) {
      return null;
    }
  }
}

class GeminiDiseasePrediction {
  final String disease;
  final String riskLevel; // 'low' | 'medium' | 'high'
  final double confidence; // 0.0 – 1.0
  final String reason;

  const GeminiDiseasePrediction({
    required this.disease,
    required this.riskLevel,
    required this.confidence,
    required this.reason,
  });

  factory GeminiDiseasePrediction._parse(String text) {
    String disease = 'Unknown';
    String risk = 'low';
    double conf = 0.6;
    String reason = '';

    for (final line in text.split('\n')) {
      final l = line.trim();
      if (l.startsWith('DISEASE:')) {
        disease = l.substring(8).trim();
      } else if (l.startsWith('RISK:')) {
        final r = l.substring(5).trim().toLowerCase();
        if (['low', 'medium', 'high'].contains(r)) risk = r;
      } else if (l.startsWith('CONFIDENCE:')) {
        final n = int.tryParse(l.substring(11).trim()) ?? 60;
        conf = (n.clamp(0, 100)) / 100.0;
      } else if (l.startsWith('REASON:')) {
        reason = l.substring(7).trim();
      }
    }

    return GeminiDiseasePrediction(
      disease: disease,
      riskLevel: risk,
      confidence: conf,
      reason: reason,
    );
  }
}
