import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../models/assessment_model.dart';
import '../models/user_model.dart';
import '../utils/constants.dart';

class FirebaseService {
  static FirebaseService? _instance;
  static FirebaseService get instance => _instance ??= FirebaseService._();
  FirebaseService._();

  final _db = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;

  String? get _uid => _auth.currentUser?.uid;
  User? get currentUser => _auth.currentUser;

  // ── Auth ──────────────────────────────────────────────────────────────────

  Stream<User?> get authState => _auth.authStateChanges();

  Future<UserCredential> signInAnonymously() => _auth.signInAnonymously();

  Future<UserCredential> signInWithEmail(String email, String password) =>
      _auth.signInWithEmailAndPassword(email: email, password: password);

  Future<UserCredential> signUpWithEmail(String email, String password) =>
      _auth.createUserWithEmailAndPassword(email: email, password: password);

  Future<void> signOut() => _auth.signOut();

  Future<void> sendPasswordReset(String email) =>
      _auth.sendPasswordResetEmail(email: email);

  Future<String> uploadProfilePhoto(File file) async {
    final uid = _uid;
    if (uid == null) throw Exception('Not signed in');
    final ref = FirebaseStorage.instance
        .ref()
        .child('profile_photos')
        .child('$uid.jpg');
    final task = await ref.putFile(
      file,
      SettableMetadata(contentType: 'image/jpeg'),
    );
    return task.ref.getDownloadURL();
  }

  Future<UserCredential> signInWithGoogle() async {
    final googleUser = await GoogleSignIn().signIn();
    if (googleUser == null) throw Exception('Google sign-in cancelled');
    final googleAuth = await googleUser.authentication;
    final credential = GoogleAuthProvider.credential(
      accessToken: googleAuth.accessToken,
      idToken: googleAuth.idToken,
    );
    return _auth.signInWithCredential(credential);
  }

  // ── Profile ───────────────────────────────────────────────────────────────

  Future<void> saveProfile(UserProfile profile) async {
    final uid = _uid;
    if (uid == null) return;
    await _db
        .collection(AppConstants.usersCol)
        .doc(uid)
        .set(profile.toMap(), SetOptions(merge: true));
  }

  Future<UserProfile?> getProfile() async {
    final uid = _uid;
    if (uid == null) return null;
    final doc = await _db.collection(AppConstants.usersCol).doc(uid).get();
    if (!doc.exists) return null;
    return UserProfile.fromMap({...doc.data()!, 'uid': uid});
  }

  // ── Assessments ───────────────────────────────────────────────────────────

  Future<void> saveAssessment(Assessment a) async {
    final uid = _uid;
    if (uid == null) return;
    final map = a.toMap();
    map['timestamp'] = FieldValue.serverTimestamp();
    await _db
        .collection(AppConstants.usersCol)
        .doc(uid)
        .collection(AppConstants.assessmentsCol)
        .doc(a.id)
        .set(map);
  }

  Stream<List<Assessment>> assessmentsStream() {
    final uid = _uid;
    if (uid == null) return const Stream.empty();
    return _db
        .collection(AppConstants.usersCol)
        .doc(uid)
        .collection(AppConstants.assessmentsCol)
        .orderBy('timestamp', descending: true)
        .limit(100)
        .snapshots()
        .map(
          (snap) => snap.docs.map((d) {
            final data = d.data();
            final ts = data['timestamp'];
            if (ts is Timestamp) {
              data['timestamp'] = ts.toDate().toIso8601String();
            }
            return Assessment.fromMap({...data, 'id': d.id});
          }).toList(),
        );
  }

  Future<void> markResolved(String assessmentId) async {
    final uid = _uid;
    if (uid == null) return;
    await _db
        .collection(AppConstants.usersCol)
        .doc(uid)
        .collection(AppConstants.assessmentsCol)
        .doc(assessmentId)
        .update({'resolved': true});
  }
}
