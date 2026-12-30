import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import '../core/app_constants.dart';
import '../models/job_application.dart';
import '../models/job_item.dart';
import '../models/scholarship_item.dart';

class FirebaseService {
  FirebaseService._();
  static final FirebaseService instance = FirebaseService._();

  bool _isReady = false;
  String? _initError;

  bool get isReady => _isReady;
  String? get initError => _initError;

  FirebaseFirestore? get _firestore =>
      _isReady ? FirebaseFirestore.instance : null;
  FirebaseStorage? get _storage =>
      _isReady ? FirebaseStorage.instance : null;
  FirebaseAuth? get _auth => _isReady ? FirebaseAuth.instance : null;

  User? get currentOwnerUser => _auth?.currentUser;
  bool get isOwnerSignedIn => _auth?.currentUser != null;

  /// Initializes Firebase. If `google-services.json` / `firebase_options.dart`
  /// is not yet configured in the project, the app degrades gracefully to
  /// SharedPreferences offline cache mode instead of crashing at startup.
  Future<bool> initialize() async {
    if (_isReady) return true;
    try {
      await Firebase.initializeApp();
      _isReady = true;
      _initError = null;
      debugPrint('Firebase initialized successfully.');
      return true;
    } catch (e) {
      _isReady = false;
      _initError = e.toString();
      debugPrint(
        'Firebase not configured yet (running in offline cache mode): $e',
      );
      return false;
    }
  }

  // -------------------- REAL-TIME FIRESTORE STREAMS --------------------

  Stream<List<JobItem>> watchJobs() {
    final db = _firestore;
    if (db == null) return const Stream.empty();
    return db
        .collection(AppConstants.jobsCollection)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((doc) => JobItem.fromMap({...doc.data(), 'id': doc.id}))
              .toList(),
        );
  }

  Stream<List<ScholarshipItem>> watchScholarships() {
    final db = _firestore;
    if (db == null) return const Stream.empty();
    return db
        .collection(AppConstants.scholarshipsCollection)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map(
                (doc) =>
                    ScholarshipItem.fromMap({...doc.data(), 'id': doc.id}),
              )
              .toList(),
        );
  }

  Stream<List<JobApplication>> watchApplications() {
    final db = _firestore;
    if (db == null) return const Stream.empty();
    return db
        .collection(AppConstants.applicationsCollection)
        .orderBy('appliedAt', descending: true)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map(
                (doc) => JobApplication.fromMap({...doc.data(), 'id': doc.id}),
              )
              .toList(),
        );
  }

  // -------------------- FIRESTORE WRITE OPERATIONS --------------------

  Future<void> upsertJob(JobItem job) async {
    final db = _firestore;
    if (db == null) return;
    await db
        .collection(AppConstants.jobsCollection)
        .doc(job.id)
        .set(job.toMap(), SetOptions(merge: true));
  }

  Future<void> deleteJob(String jobId) async {
    final db = _firestore;
    if (db == null) return;
    await db.collection(AppConstants.jobsCollection).doc(jobId).delete();
  }

  Future<void> upsertScholarship(ScholarshipItem item) async {
    final db = _firestore;
    if (db == null) return;
    await db
        .collection(AppConstants.scholarshipsCollection)
        .doc(item.id)
        .set(item.toMap(), SetOptions(merge: true));
  }

  Future<void> deleteScholarship(String scholarshipId) async {
    final db = _firestore;
    if (db == null) return;
    await db
        .collection(AppConstants.scholarshipsCollection)
        .doc(scholarshipId)
        .delete();
  }

  Future<void> saveApplication(JobApplication application) async {
    final db = _firestore;
    if (db == null) return;
    await db
        .collection(AppConstants.applicationsCollection)
        .doc(application.id)
        .set(application.toMap(), SetOptions(merge: true));
  }

  // -------------------- FIREBASE STORAGE UPLOADS --------------------

  Future<String?> uploadSignatureBytes({
    required Uint8List pngBytes,
    required String applicationId,
    required String jobId,
  }) async {
    final storage = _storage;
    if (storage == null) return null;
    final ref = storage.ref().child(
          '${AppConstants.signaturesStorageFolder}/${jobId}_$applicationId.png',
        );
    final metadata = SettableMetadata(contentType: 'image/png');
    await ref.putData(pngBytes, metadata);
    return ref.getDownloadURL();
  }

  Future<String?> uploadChallanPhoto({
    required String localPath,
    required String applicationId,
    required String jobId,
  }) async {
    final storage = _storage;
    if (storage == null || localPath.trim().isEmpty) return null;
    final file = File(localPath);
    if (!await file.exists()) return null;

    final ref = storage.ref().child(
          '${AppConstants.challansStorageFolder}/${jobId}_$applicationId.jpg',
        );
    final metadata = SettableMetadata(contentType: 'image/jpeg');
    await ref.putFile(file, metadata);
    return ref.getDownloadURL();
  }

  // -------------------- FIREBASE AUTH (OWNER PORTION) --------------------

  Future<UserCredential> signInOwner({
    required String email,
    required String password,
  }) async {
    final auth = _auth;
    if (auth == null) {
      throw FirebaseAuthException(
        code: 'firebase-not-configured',
        message:
            'Firebase is not connected yet. Add google-services.json and rebuild.',
      );
    }
    return auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password.trim(),
    );
  }

  Future<void> signOutOwner() async {
    await _auth?.signOut();
  }

  Future<void> updateOwnerPassword(String newPassword) async {
    final user = _auth?.currentUser;
    if (user == null) {
      throw FirebaseAuthException(
        code: 'not-signed-in',
        message: 'Please sign in as Owner before updating the password.',
      );
    }
    await user.updatePassword(newPassword.trim());
  }

  Future<void> sendOwnerPasswordReset(String email) async {
    final auth = _auth;
    if (auth == null) {
      throw FirebaseAuthException(
        code: 'firebase-not-configured',
        message: 'Firebase is not connected yet.',
      );
    }
    await auth.sendPasswordResetEmail(email: email.trim());
  }
}
