import 'dart:convert';
import 'package:http/http.dart' as http;

class MlPrediction {
  final String disease;
  final double confidence;
  final String bestModel;
  final String riskLevel; // 'low' | 'medium' | 'high'
  final Map<String, double> modelAccuracies;
  final List<MlAlternative> alternatives;

  const MlPrediction({
    required this.disease,
    required this.confidence,
    required this.bestModel,
    required this.riskLevel,
    required this.modelAccuracies,
    required this.alternatives,
  });

  factory MlPrediction.fromJson(Map<String, dynamic> j) => MlPrediction(
        disease: j['disease'] ?? 'Unknown',
        confidence: (j['confidence'] ?? 0.0).toDouble(),
        bestModel: j['best_model'] ?? '',
        riskLevel: j['risk_level'] ?? 'low',
        modelAccuracies: Map<String, double>.from(
          (j['model_accuracies'] as Map? ?? {}).map(
            (k, v) => MapEntry(k.toString(), (v as num).toDouble()),
          ),
        ),
        alternatives: (j['alternatives'] as List? ?? [])
            .map((e) => MlAlternative.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
      );
}

class MlAlternative {
  final String disease;
  final double confidence;
  const MlAlternative({required this.disease, required this.confidence});

  factory MlAlternative.fromJson(Map<String, dynamic> j) => MlAlternative(
        disease: j['disease'] ?? '',
        confidence: (j['confidence'] ?? 0.0).toDouble(),
      );
}

class MlService {
  // Change this to your machine's IP when testing on a physical device
  static const String _baseUrl = 'http://10.0.2.2:5000';

  static final MlService instance = MlService._();
  MlService._();

  Future<MlPrediction?> predict(List<String> symptoms) async {
    try {
      final res = await http
          .post(
            Uri.parse('$_baseUrl/predict'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'symptoms': symptoms}),
          )
          .timeout(const Duration(seconds: 10));

      if (res.statusCode == 200) {
        return MlPrediction.fromJson(
            jsonDecode(res.body) as Map<String, dynamic>);
      }
    } catch (_) {
      // Server unavailable — return null, caller handles gracefully
    }
    return null;
  }

  /// Returns true if [symptom] is a known medical symptom in the dataset.
  /// Falls back to true when the server is unreachable (offline-friendly).
  Future<bool> validateSymptom(String symptom) async {
    try {
      final res = await http
          .post(
            Uri.parse('$_baseUrl/validate'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'symptom': symptom}),
          )
          .timeout(const Duration(seconds: 6));

      if (res.statusCode == 200) {
        final json = jsonDecode(res.body) as Map<String, dynamic>;
        return json['valid'] == true;
      }
    } catch (_) {
      // Server offline — allow through so app still works without backend
      return true;
    }
    return true;
  }
}
