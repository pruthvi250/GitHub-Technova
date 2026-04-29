import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/assessment_model.dart';
import '../models/user_model.dart';
import '../services/ai_service.dart';
import '../services/firebase_service.dart';
import '../services/gemini_disease_service.dart';
import '../services/local_storage_service.dart';
import '../services/ml_service.dart';
import '../services/voice_service.dart';

// ── Services ──────────────────────────────────────────────────────────────────

final aiServiceProvider = Provider((_) => AiService());
final firebaseServiceProvider = Provider((_) => FirebaseService.instance);
final localStorageProvider = Provider((_) => LocalStorageService.instance);
final voiceServiceProvider = Provider((_) => VoiceService.instance);

// ── Auth ──────────────────────────────────────────────────────────────────────

final authStateProvider = StreamProvider<User?>(
  (ref) => FirebaseService.instance.authState,
);

// ── User Profile ──────────────────────────────────────────────────────────────

class UserProfileNotifier extends StateNotifier<UserProfile?> {
  UserProfileNotifier() : super(null) {
    _loadLocal();
  }

  void _loadLocal() {
    final local = LocalStorageService.instance.getProfile();
    if (local != null) state = local;
  }

  Future<void> save(UserProfile profile) async {
    state = profile;
    await LocalStorageService.instance.saveProfile(profile);
    await FirebaseService.instance.saveProfile(profile);
  }

  /// Called after sign-in — fetches from Firestore and merges with local
  Future<void> loadFromFirebase() async {
    final current = state;

    // If we already have a complete local profile, just push it to Firestore
    // (in case it wasn't synced yet) and return — don't overwrite with remote
    if (current != null && current.isComplete) {
      await FirebaseService.instance.saveProfile(current);
      return;
    }

    final remote = await FirebaseService.instance.getProfile();
    if (remote != null && remote.name.isNotEmpty) {
      // Merge: keep whichever has more data per field
      if (current != null) {
        final merged = UserProfile(
          uid: remote.uid,
          name: remote.name.isNotEmpty ? remote.name : current.name,
          age: remote.age > 0 ? remote.age : current.age,
          gender: remote.gender.isNotEmpty ? remote.gender : current.gender,
          bloodGroup: remote.bloodGroup.isNotEmpty
              ? remote.bloodGroup
              : current.bloodGroup,
          height: remote.height.isNotEmpty ? remote.height : current.height,
          email: remote.email.isNotEmpty ? remote.email : current.email,
          photoUrl: remote.photoUrl.isNotEmpty
              ? remote.photoUrl
              : current.photoUrl,
          emergencyContact: remote.emergencyContact.isNotEmpty
              ? remote.emergencyContact
              : current.emergencyContact,
          medicalHistory: remote.medicalHistory.isNotEmpty
              ? remote.medicalHistory
              : current.medicalHistory,
          allergies: remote.allergies.isNotEmpty
              ? remote.allergies
              : current.allergies,
          createdAt: remote.createdAt ?? current.createdAt,
        );
        state = merged;
        await LocalStorageService.instance.saveProfile(merged);
      } else {
        state = remote;
        await LocalStorageService.instance.saveProfile(remote);
      }
    } else {
      // No Firestore doc yet — use Firebase Auth display name as fallback
      final user = FirebaseService.instance.currentUser;
      if (user != null && (current == null || current.name.isEmpty)) {
        final displayName = user.displayName ?? '';
        if (displayName.isNotEmpty) {
          final minimal = UserProfile(
            uid: user.uid,
            name: displayName,
            age: current?.age ?? 0,
            gender: current?.gender ?? '',
            email: user.email ?? '',
          );
          state = minimal;
          await FirebaseService.instance.saveProfile(minimal);
          await LocalStorageService.instance.saveProfile(minimal);
        }
      }
    }
  }

  void clear() => state = null;
}

final userProfileProvider =
    StateNotifierProvider<UserProfileNotifier, UserProfile?>(
      (_) => UserProfileNotifier(),
    );

// ── Assessments ───────────────────────────────────────────────────────────────

class AssessmentsNotifier extends StateNotifier<List<Assessment>> {
  AssessmentsNotifier() : super([]) {
    _loadLocal();
  }

  void _loadLocal() {
    state = LocalStorageService.instance.getAssessments();
  }

  Future<Assessment> analyze({
    required List<String> symptoms,
    required List<String> muscleIds,
    required UserProfile profile,
    required AiService ai,
  }) async {
    // Run local AI scoring
    Assessment assessment = ai.analyze(
      symptoms: symptoms,
      muscleIds: muscleIds,
      profile: profile,
    );

    // Run ML prediction (CSV-trained model via Flask server)
    final mlResult = await MlService.instance.predict(symptoms);
    if (mlResult != null) {
      // ML server responded — use its disease name directly from label encoder
      assessment = assessment.copyWith(
        predictedDisease: mlResult.disease,
        mlConfidence: mlResult.confidence,
        mlBestModel: mlResult.bestModel,
        mlRiskLevel: mlResult.riskLevel,
        mlModelAccuracies: mlResult.modelAccuracies,
        mlAlternatives: mlResult.alternatives
            .map((a) => {'disease': a.disease, 'confidence': a.confidence})
            .toList(),
      );
    } else {
      // ML server offline or returned nothing — fall back to Gemini
      final geminiResult = await GeminiDiseaseService.instance.predict(
        symptoms,
      );
      if (geminiResult != null) {
        assessment = assessment.copyWith(
          predictedDisease: geminiResult.disease,
          mlConfidence: geminiResult.confidence,
          mlBestModel: 'Gemini AI',
          mlRiskLevel: geminiResult.riskLevel,
          // No model accuracies or alternatives from Gemini
          mlModelAccuracies: {},
          mlAlternatives: [],
        );
      }
    }

    await LocalStorageService.instance.saveAssessment(assessment);
    state = [assessment, ...state];

    try {
      await FirebaseService.instance.saveAssessment(assessment);
      await LocalStorageService.instance.markSynced(assessment.id);
    } catch (_) {}

    return assessment;
  }

  Future<void> syncPending() async {
    final unsynced = LocalStorageService.instance.getUnsynced();
    for (final a in unsynced) {
      try {
        await FirebaseService.instance.saveAssessment(a);
        await LocalStorageService.instance.markSynced(a.id);
      } catch (_) {}
    }
  }

  void refresh() => _loadLocal();
}

final assessmentsProvider =
    StateNotifierProvider<AssessmentsNotifier, List<Assessment>>(
      (_) => AssessmentsNotifier(),
    );

// ── Health Trends ─────────────────────────────────────────────────────────────

final healthTrendsProvider = Provider<HealthTrends>((ref) {
  final assessments = ref.watch(assessmentsProvider);
  return AiService().computeTrends(assessments);
});

// ── Voice State ───────────────────────────────────────────────────────────────

final isListeningProvider = StateProvider<bool>((_) => false);
final voicePartialProvider = StateProvider<String>((_) => '');

// ── Selected Symptoms ─────────────────────────────────────────────────────────

final selectedSymptomsProvider = StateProvider<List<String>>((_) => []);
