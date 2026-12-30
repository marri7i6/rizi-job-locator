import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/app_constants.dart';
import '../models/job_application.dart';
import '../models/job_item.dart';
import '../models/scholarship_item.dart';
import '../models/user_profile.dart';
import 'firebase_service.dart';
import 'notification_service.dart';

class StorageService extends ChangeNotifier {
  static const String _profileKey = 'rizi_user_profile_v2';
  static const String _jobsCacheKey = 'rizi_jobs_cache_v2';
  static const String _scholarshipsCacheKey = 'rizi_scholarships_cache_v2';
  static const String _applicationsCacheKey = 'rizi_applications_cache_v2';
  static const String _savedIdsKey = 'rizi_saved_job_ids_v2';
  static const String _savedScholarshipIdsKey = 'rizi_saved_sch_ids_v2';
  static const String _challanPhotosKey = 'rizi_challan_photos_v2';
  static const String _voiceEnabledKey = 'rizi_voice_enabled_v2';
  static const String _feedUrlKey = 'rizi_remote_feed_url_v2';
  static const String _apkUrlKey = 'rizi_apk_download_url_v2';
  static const String _ownerPassHashKey = 'rizi_owner_pass_hash_v2';
  static const String _alertedJobIdsKey = 'rizi_alerted_job_ids_v2';
  static const String _alertedScholarshipIdsKey = 'rizi_alerted_sch_ids_v2';
  static const String _lastSyncKey = 'rizi_last_sync_iso_v2';

  late SharedPreferences _prefs;
  final FirebaseService _firebase = FirebaseService.instance;

  StreamSubscription<List<JobItem>>? _jobsSub;
  StreamSubscription<List<ScholarshipItem>>? _scholarshipsSub;
  StreamSubscription<List<JobApplication>>? _applicationsSub;

  UserProfile _profile = UserProfile.empty();
  List<JobItem> _allJobs = [];
  List<ScholarshipItem> _allScholarships = [];
  Set<String> _savedJobIds = {};
  Set<String> _savedScholarshipIds = {};
  List<JobApplication> _applications = [];
  Map<String, String> _challanPhotosByJobId = {};
  Set<String> _alertedJobIds = {};
  Set<String> _alertedScholarshipIds = {};
  bool _voiceEnabled = true;
  String _remoteFeedUrl = AppConstants.defaultFeedUrl;
  String _apkDownloadUrl = AppConstants.defaultApkDownloadUrl;
  String _ownerPasswordHash = AppConstants.defaultLocalOwnerPasswordHash;
  bool _localOwnerUnlocked = false;
  bool _hasLiveFeedSynced = false;
  DateTime? _lastSyncTime;
  bool _isInitialized = false;
  bool _isFirebaseConnected = false;

  bool get isInitialized => _isInitialized;
  bool get isFirebaseConnected => _isFirebaseConnected;
  bool get hasLiveFeedSynced => _hasLiveFeedSynced;
  bool get isOwnerSignedIn =>
      _isFirebaseConnected ? _firebase.isOwnerSignedIn : _localOwnerUnlocked;
  String? get ownerEmail => _firebase.currentOwnerUser?.email;

  UserProfile get profile => _profile;
  bool get isProfileComplete => _profile.isComplete;

  /// All jobs stored in app (including non-Kohlu jobs visible ONLY in Owner view).
  List<JobItem> get allJobsUnfiltered => List.unmodifiable(_allJobs);

  /// STRICT DOMICILE FILTER: Only returns jobs where Domicile is Kohlu.
  List<JobItem> get kohluJobs {
    final filtered = _allJobs.where((j) => j.isKohluDomicile).toList();
    filtered.sort((a, b) {
      if (a.isExpired != b.isExpired) return a.isExpired ? 1 : -1;
      return a.lastDate.compareTo(b.lastDate);
    });
    return filtered;
  }

  /// Number of non-Kohlu jobs blocked by the strict Domicile Filter.
  int get filteredOutCount => _allJobs.where((j) => !j.isKohluDomicile).length;

  List<JobItem> get savedKohluJobs =>
      kohluJobs.where((j) => _savedJobIds.contains(j.id)).toList();

  /// All scholarships & free schools (unfiltered for Owner view).
  List<ScholarshipItem> get allScholarshipsUnfiltered =>
      List.unmodifiable(_allScholarships);

  /// Scholarships & Free Schools visible to Kohlu users ('Kohlu' or 'All Balochistan').
  List<ScholarshipItem> get visibleScholarships {
    final filtered =
        _allScholarships.where((s) => s.isVisibleToKohluUser).toList();
    filtered.sort((a, b) {
      if (a.isExpired != b.isExpired) return a.isExpired ? 1 : -1;
      final aEligible = a.isEligibleFor(_profile);
      final bEligible = b.isEligibleFor(_profile);
      if (aEligible != bEligible) return aEligible ? -1 : 1;
      return a.lastDate.compareTo(b.lastDate);
    });
    return filtered;
  }

  int get eligibleScholarshipCount =>
      visibleScholarships.where((s) => s.isEligibleFor(_profile)).length;

  List<ScholarshipItem> get savedScholarships => visibleScholarships
      .where((s) => _savedScholarshipIds.contains(s.id))
      .toList();

  List<JobApplication> get applications => List.unmodifiable(_applications);
  bool get voiceEnabled => _voiceEnabled;
  String get remoteFeedUrl => _remoteFeedUrl;
  String get apkDownloadUrl => _apkDownloadUrl;
  DateTime? get lastSyncTime => _lastSyncTime;

  Future<void> init() async {
    if (_isInitialized) return;
    _prefs = await SharedPreferences.getInstance();

    _loadLocalSettingsAndCache();

    // Initialize Firebase (falls back cleanly to GitHub live feed + local cache)
    _isFirebaseConnected = await _firebase.initialize();

    if (_isFirebaseConnected) {
      _attachFirestoreListeners();
    } else {
      // Populate initial offline seed data when cache is empty
      if (_allJobs.isEmpty) {
        _allJobs = _buildInitialSeedJobs();
        await _cacheJobs();
      }
      if (_allScholarships.isEmpty) {
        _allScholarships = _buildInitialSeedScholarships();
        await _cacheScholarships();
      }
    }

    _isInitialized = true;
    notifyListeners();

    await rescheduleAllReminders();
    await _checkAndAlertEligibleScholarships(initialPass: true);

    // Automatically pull live Jobs & Scholarships from GitHub feed.json in background
    if (!_isFirebaseConnected && _remoteFeedUrl.isNotEmpty) {
      unawaited(
        syncRemoteFeedUrl(_remoteFeedUrl).catchError((Object e) {
          debugPrint('Background GitHub feed sync skipped: $e');
          return 0;
        }),
      );
    }
  }

  void _loadLocalSettingsAndCache() {
    final profileRaw = _prefs.getString(_profileKey);
    if (profileRaw != null && profileRaw.isNotEmpty) {
      try {
        _profile = UserProfile.fromJson(profileRaw);
      } catch (e) {
        debugPrint('Error reading profile cache: $e');
      }
    }

    _savedJobIds = (_prefs.getStringList(_savedIdsKey) ?? []).toSet();
    _savedScholarshipIds =
        (_prefs.getStringList(_savedScholarshipIdsKey) ?? []).toSet();
    _alertedJobIds = (_prefs.getStringList(_alertedJobIdsKey) ?? []).toSet();
    _alertedScholarshipIds =
        (_prefs.getStringList(_alertedScholarshipIdsKey) ?? []).toSet();

    _voiceEnabled = _prefs.getBool(_voiceEnabledKey) ?? true;
    final savedFeedUrl = _prefs.getString(_feedUrlKey)?.trim() ?? '';
    _remoteFeedUrl =
        savedFeedUrl.isEmpty ? AppConstants.defaultFeedUrl : savedFeedUrl;
    _apkDownloadUrl =
        _prefs.getString(_apkUrlKey) ?? AppConstants.defaultApkDownloadUrl;
    _ownerPasswordHash = _prefs.getString(_ownerPassHashKey) ??
        AppConstants.defaultLocalOwnerPasswordHash;

    final lastSyncRaw = _prefs.getString(_lastSyncKey);
    if (lastSyncRaw != null) {
      _lastSyncTime = DateTime.tryParse(lastSyncRaw);
    }

    final challansRaw = _prefs.getString(_challanPhotosKey);
    if (challansRaw != null && challansRaw.isNotEmpty) {
      try {
        final decoded = jsonDecode(challansRaw) as Map<String, dynamic>;
        _challanPhotosByJobId =
            decoded.map((k, v) => MapEntry(k, v.toString()));
      } catch (e) {
        debugPrint('Error reading challans cache: $e');
      }
    }

    final appsRaw = _prefs.getString(_applicationsCacheKey);
    if (appsRaw != null && appsRaw.isNotEmpty) {
      try {
        final decoded = jsonDecode(appsRaw) as List<dynamic>;
        _applications = decoded
            .map((e) => JobApplication.fromMap(e as Map<String, dynamic>))
            .toList();
      } catch (e) {
        debugPrint('Error reading applications cache: $e');
      }
    }

    final jobsRaw = _prefs.getString(_jobsCacheKey);
    if (jobsRaw != null && jobsRaw.isNotEmpty) {
      try {
        final decoded = jsonDecode(jobsRaw) as List<dynamic>;
        _allJobs = decoded
            .map((e) => JobItem.fromMap(e as Map<String, dynamic>))
            .toList();
      } catch (e) {
        debugPrint('Error reading jobs cache: $e');
      }
    }

    final schRaw = _prefs.getString(_scholarshipsCacheKey);
    if (schRaw != null && schRaw.isNotEmpty) {
      try {
        final decoded = jsonDecode(schRaw) as List<dynamic>;
        _allScholarships = decoded
            .map((e) => ScholarshipItem.fromMap(e as Map<String, dynamic>))
            .toList();
      } catch (e) {
        debugPrint('Error reading scholarships cache: $e');
      }
    }
  }

  void _attachFirestoreListeners() {
    _jobsSub?.cancel();
    _jobsSub = _firebase.watchJobs().listen(
      (remoteJobs) async {
        final prevIds = _allJobs.map((j) => j.id).toSet();
        _allJobs = remoteJobs;
        _lastSyncTime = DateTime.now();
        await _cacheJobs();
        await _prefs.setString(_lastSyncKey, _lastSyncTime!.toIso8601String());

        for (final job in remoteJobs) {
          if (job.isKohluDomicile) {
            await NotificationService.instance.scheduleLastDateReminders(
              job,
              isApplied: isApplied(job.id),
            );
          }
          if (!prevIds.contains(job.id) &&
              job.isKohluDaAlertMatch &&
              !_alertedJobIds.contains(job.id)) {
            _alertedJobIds.add(job.id);
            await _prefs.setStringList(
              _alertedJobIdsKey,
              _alertedJobIds.toList(),
            );
            await NotificationService.instance.showNewKohluJobAlert(
              job,
              withVoice: _voiceEnabled,
            );
          }
        }
        notifyListeners();
      },
      onError: (Object error) {
        debugPrint('Firestore jobs stream error: $error');
      },
    );

    _scholarshipsSub?.cancel();
    _scholarshipsSub = _firebase.watchScholarships().listen(
      (remoteScholarships) async {
        _allScholarships = remoteScholarships;
        _lastSyncTime = DateTime.now();
        await _cacheScholarships();
        await _prefs.setString(_lastSyncKey, _lastSyncTime!.toIso8601String());
        await _checkAndAlertEligibleScholarships(initialPass: false);
        notifyListeners();
      },
      onError: (Object error) {
        debugPrint('Firestore scholarships stream error: $error');
      },
    );

    _applicationsSub?.cancel();
    _applicationsSub = _firebase.watchApplications().listen(
      (remoteApps) async {
        _applications = remoteApps;
        await _cacheApplications();
        notifyListeners();
      },
      onError: (Object error) {
        debugPrint('Firestore applications stream error: $error');
      },
    );
  }

  /// Checks all scholarships against [UserProfile] and triggers a local + voice
  /// notification for any newly detected eligible Kohlu / All Balochistan item.
  Future<int> _checkAndAlertEligibleScholarships({
    required bool initialPass,
  }) async {
    int alertedCount = 0;
    for (final item in visibleScholarships) {
      if (_alertedScholarshipIds.contains(item.id)) continue;
      if (item.isEligibleFor(_profile)) {
        _alertedScholarshipIds.add(item.id);
        alertedCount++;
        if (!initialPass || alertedCount == 1) {
          await NotificationService.instance.showEligibleScholarshipAlert(
            item,
            withVoice: _voiceEnabled && alertedCount == 1,
          );
        }
      }
    }
    if (alertedCount > 0) {
      await _prefs.setStringList(
        _alertedScholarshipIdsKey,
        _alertedScholarshipIds.toList(),
      );
    }
    return alertedCount;
  }

  // -------------------- PROFILE & SETTINGS (SharedPreferences) --------------------

  Future<void> saveProfile(UserProfile updated) async {
    _profile = updated.copyWith(isComplete: updated.hasBasicFields);
    await _prefs.setString(_profileKey, _profile.toJson());
    notifyListeners();
    // Re-run eligibility alerts when user updates domicile, education, or DOB
    await _checkAndAlertEligibleScholarships(initialPass: false);
  }

  Future<void> setVoiceEnabled(bool enabled) async {
    _voiceEnabled = enabled;
    await _prefs.setBool(_voiceEnabledKey, enabled);
    notifyListeners();
  }

  Future<void> setRemoteFeedUrl(String url) async {
    _remoteFeedUrl = url.trim();
    await _prefs.setString(_feedUrlKey, _remoteFeedUrl);
    notifyListeners();
  }

  Future<void> setApkDownloadUrl(String url) async {
    _apkDownloadUrl = url.trim().isEmpty
        ? AppConstants.defaultApkDownloadUrl
        : url.trim();
    await _prefs.setString(_apkUrlKey, _apkDownloadUrl);
    notifyListeners();
  }

  // -------------------- OWNER AUTH (FIREBASE OR SHA-256 LOCAL LOCK) --------------------

  String _hashPassword(String raw) =>
      sha256.convert(utf8.encode(raw.trim())).toString();

  bool verifyLocalOwnerPassword(String input) {
    if (input.trim().isEmpty) return false;
    return _hashPassword(input) == _ownerPasswordHash;
  }

  Future<void> unlockOwnerLocally(String password) async {
    if (!verifyLocalOwnerPassword(password)) {
      throw ArgumentError('Wrong Owner password. Please try again.');
    }
    _localOwnerUnlocked = true;
    notifyListeners();
  }

  Future<void> signInOwner({
    required String email,
    required String password,
  }) async {
    if (!_isFirebaseConnected) {
      await unlockOwnerLocally(password);
      return;
    }
    await _firebase.signInOwner(email: email, password: password);
    notifyListeners();
  }

  Future<void> signOutOwner() async {
    _localOwnerUnlocked = false;
    if (_isFirebaseConnected) {
      await _firebase.signOutOwner();
    }
    notifyListeners();
  }

  Future<void> updateOwnerPassword(String newPassword) async {
    final cleaned = newPassword.trim();
    if (cleaned.length < 6) {
      throw ArgumentError('Password must be at least 6 characters.');
    }
    if (_isFirebaseConnected) {
      await _firebase.updateOwnerPassword(cleaned);
    } else {
      _ownerPasswordHash = _hashPassword(cleaned);
      await _prefs.setString(_ownerPassHashKey, _ownerPasswordHash);
    }
    notifyListeners();
  }

  // -------------------- SAVED ITEMS --------------------

  bool isSaved(String jobId) => _savedJobIds.contains(jobId);

  Future<void> toggleSaved(String jobId) async {
    if (_savedJobIds.contains(jobId)) {
      _savedJobIds.remove(jobId);
    } else {
      _savedJobIds.add(jobId);
    }
    await _prefs.setStringList(_savedIdsKey, _savedJobIds.toList());
    notifyListeners();
  }

  bool isScholarshipSaved(String scholarshipId) =>
      _savedScholarshipIds.contains(scholarshipId);

  Future<void> toggleScholarshipSaved(String scholarshipId) async {
    if (_savedScholarshipIds.contains(scholarshipId)) {
      _savedScholarshipIds.remove(scholarshipId);
    } else {
      _savedScholarshipIds.add(scholarshipId);
    }
    await _prefs.setStringList(
      _savedScholarshipIdsKey,
      _savedScholarshipIds.toList(),
    );
    notifyListeners();
  }

  // -------------------- FILE STORAGE & APPLICATIONS --------------------

  Future<String> copyFileToAppStorage(String sourcePath, String tag) async {
    final source = File(sourcePath);
    if (!await source.exists()) return sourcePath;
    final dir = await getApplicationDocumentsDirectory();
    final folder = Directory(p.join(dir.path, 'rizi_files'));
    if (!await folder.exists()) {
      await folder.create(recursive: true);
    }
    final ext =
        p.extension(sourcePath).isEmpty ? '.jpg' : p.extension(sourcePath);
    final fileName = '${tag}_${DateTime.now().millisecondsSinceEpoch}$ext';
    final dest = File(p.join(folder.path, fileName));
    await source.copy(dest.path);
    return dest.path;
  }

  Future<String> saveSignatureBytes(Uint8List pngBytes, String jobId) async {
    final dir = await getApplicationDocumentsDirectory();
    final folder = Directory(p.join(dir.path, 'rizi_signatures'));
    if (!await folder.exists()) {
      await folder.create(recursive: true);
    }
    final file = File(
      p.join(
        folder.path,
        'sig_${jobId}_${DateTime.now().millisecondsSinceEpoch}.png',
      ),
    );
    await file.writeAsBytes(pngBytes, flush: true);
    return file.path;
  }

  String getChallanPhoto(String jobId) => _challanPhotosByJobId[jobId] ?? '';

  Future<void> saveChallanPhoto(String jobId, String localPath) async {
    final copied = await copyFileToAppStorage(localPath, 'challan_$jobId');
    _challanPhotosByJobId[jobId] = copied;
    await _prefs.setString(
      _challanPhotosKey,
      jsonEncode(_challanPhotosByJobId),
    );
    notifyListeners();
  }

  bool isApplied(String jobId) => _applications.any((a) => a.jobId == jobId);

  JobApplication? getApplicationForJob(String jobId) {
    try {
      return _applications.firstWhere((a) => a.jobId == jobId);
    } catch (_) {
      return null;
    }
  }

  String getApplyStatus(JobItem job) {
    if (isApplied(job.id)) return 'Applied';
    if (job.isExpired) return 'Last Date Passed';
    return 'Not Applied';
  }

  /// Submits a One-Click Application:
  /// 1. Saves PNG signature & JPG challan locally for instant offline record.
  /// 2. Uploads signatureBytes (PNG) & challanPhotoPath (JPG) to Firebase Storage.
  /// 3. Saves the application (including download URLs) to Cloud Firestore.
  /// 4. Caches locally in SharedPreferences and cancels future reminders.
  Future<JobApplication> submitApplication({
    required JobItem job,
    required Uint8List signatureBytes,
    String? challanPhotoPath,
  }) async {
    final applicationId = 'app_${DateTime.now().millisecondsSinceEpoch}';
    final sigPath = await saveSignatureBytes(signatureBytes, job.id);
    final finalChallanPath =
        challanPhotoPath != null && challanPhotoPath.isNotEmpty
            ? await copyFileToAppStorage(challanPhotoPath, 'challan_${job.id}')
            : getChallanPhoto(job.id);

    String signatureUrl = '';
    String challanPhotoUrl = '';
    bool syncedToCloud = false;

    if (_isFirebaseConnected) {
      try {
        signatureUrl = await _firebase.uploadSignatureBytes(
              pngBytes: signatureBytes,
              applicationId: applicationId,
              jobId: job.id,
            ) ??
            '';
        if (finalChallanPath.isNotEmpty) {
          challanPhotoUrl = await _firebase.uploadChallanPhoto(
                localPath: finalChallanPath,
                applicationId: applicationId,
                jobId: job.id,
              ) ??
              '';
        }
        syncedToCloud = true;
      } catch (e) {
        debugPrint('Firebase Storage upload failed (cached locally): $e');
      }
    }

    final application = JobApplication(
      id: applicationId,
      jobId: job.id,
      jobTitle: job.title,
      department: job.department,
      fullName: _profile.fullName,
      fatherName: _profile.fatherName,
      cnic: _profile.cnic,
      city: _profile.city,
      domicile: _profile.domicile,
      education: _profile.education,
      dateOfBirth: _profile.dateOfBirth,
      phoneNumber: _profile.phoneNumber,
      signaturePath: sigPath,
      signatureUrl: signatureUrl,
      challanPhotoPath: finalChallanPath,
      challanPhotoUrl: challanPhotoUrl,
      feeAmount: job.feeAmount,
      appliedAt: DateTime.now(),
      status: 'Applied',
      syncedToCloud: syncedToCloud,
    );

    if (_isFirebaseConnected && syncedToCloud) {
      try {
        await _firebase.saveApplication(application);
      } catch (e) {
        debugPrint('Firestore application save error: $e');
      }
    }

    _applications.removeWhere((a) => a.jobId == job.id);
    _applications.insert(0, application);
    await _cacheApplications();

    await NotificationService.instance.cancelRemindersForJob(job.id);
    notifyListeners();
    return application;
  }

  // -------------------- JOBS CRUD (FIRESTORE + CACHE) --------------------

  Future<void> addOrUpdateJob(
    JobItem job, {
    bool triggerAlertIfNew = true,
  }) async {
    final idx = _allJobs.indexWhere((j) => j.id == job.id);
    final isNew = idx == -1;
    if (isNew) {
      _allJobs.insert(0, job);
    } else {
      _allJobs[idx] = job;
    }
    await _cacheJobs();

    if (_isFirebaseConnected) {
      await _firebase.upsertJob(job);
    }

    if (job.isKohluDomicile) {
      await NotificationService.instance.scheduleLastDateReminders(
        job,
        isApplied: isApplied(job.id),
      );
    }

    if (isNew &&
        triggerAlertIfNew &&
        job.isKohluDaAlertMatch &&
        !_alertedJobIds.contains(job.id)) {
      _alertedJobIds.add(job.id);
      await _prefs.setStringList(_alertedJobIdsKey, _alertedJobIds.toList());
      await NotificationService.instance.showNewKohluJobAlert(
        job,
        withVoice: _voiceEnabled,
      );
    }

    notifyListeners();
  }

  Future<void> deleteJob(String jobId) async {
    _allJobs.removeWhere((j) => j.id == jobId);
    _savedJobIds.remove(jobId);
    await NotificationService.instance.cancelRemindersForJob(jobId);
    await _prefs.setStringList(_savedIdsKey, _savedJobIds.toList());
    await _cacheJobs();
    if (_isFirebaseConnected) {
      await _firebase.deleteJob(jobId);
    }
    notifyListeners();
  }

  // -------------------- SCHOLARSHIPS & FREE SCHOOLS CRUD --------------------

  Future<void> addOrUpdateScholarship(
    ScholarshipItem item, {
    bool triggerAlertIfEligible = true,
  }) async {
    final idx = _allScholarships.indexWhere((s) => s.id == item.id);
    final isNew = idx == -1;
    if (isNew) {
      _allScholarships.insert(0, item);
    } else {
      _allScholarships[idx] = item;
    }
    await _cacheScholarships();

    if (_isFirebaseConnected) {
      await _firebase.upsertScholarship(item);
    }

    if (isNew &&
        triggerAlertIfEligible &&
        item.isVisibleToKohluUser &&
        item.isEligibleFor(_profile) &&
        !_alertedScholarshipIds.contains(item.id)) {
      _alertedScholarshipIds.add(item.id);
      await _prefs.setStringList(
        _alertedScholarshipIdsKey,
        _alertedScholarshipIds.toList(),
      );
      await NotificationService.instance.showEligibleScholarshipAlert(
        item,
        withVoice: _voiceEnabled,
      );
    }

    notifyListeners();
  }

  Future<void> deleteScholarship(String scholarshipId) async {
    _allScholarships.removeWhere((s) => s.id == scholarshipId);
    _savedScholarshipIds.remove(scholarshipId);
    await _prefs.setStringList(
      _savedScholarshipIdsKey,
      _savedScholarshipIds.toList(),
    );
    await _cacheScholarships();
    if (_isFirebaseConnected) {
      await _firebase.deleteScholarship(scholarshipId);
    }
    notifyListeners();
  }

  // -------------------- REMOTE HTTPS JSON FEED SYNC --------------------

  Future<int> syncRemoteFeedUrl(String url) async {
    final cleaned = url.trim();
    if (cleaned.isEmpty) {
      throw ArgumentError('Please enter a valid HTTPS JSON URL.');
    }
    await setRemoteFeedUrl(cleaned);

    final response = await http
        .get(Uri.parse(cleaned))
        .timeout(const Duration(seconds: 15));
    if (response.statusCode != 200) {
      throw HttpException('Server returned HTTP ${response.statusCode}.');
    }

    final decoded = jsonDecode(response.body);
    final List<dynamic> jobList = decoded is List
        ? decoded
        : (decoded is Map<String, dynamic> && decoded['jobs'] is List
            ? decoded['jobs'] as List<dynamic>
            : <dynamic>[]);

    final List<dynamic> scholarshipList =
        decoded is Map<String, dynamic> && decoded['scholarships'] is List
            ? decoded['scholarships'] as List<dynamic>
            : <dynamic>[];

    final remoteJobs = jobList
        .whereType<Map<String, dynamic>>()
        .map(JobItem.fromMap)
        .toList();

    final remoteScholarships = scholarshipList
        .whereType<Map<String, dynamic>>()
        .map(ScholarshipItem.fromMap)
        .toList();

    int newAlerts = await mergeRemoteJobs(remoteJobs);
    if (remoteScholarships.isNotEmpty) {
      newAlerts += await mergeRemoteScholarships(remoteScholarships);
    }

    _hasLiveFeedSynced = true;
    notifyListeners();
    return newAlerts;
  }

  Future<int> mergeRemoteScholarships(
    List<ScholarshipItem> remoteScholarships,
  ) async {
    int newAlerts = 0;
    for (final item in remoteScholarships) {
      final idx = _allScholarships.indexWhere((s) => s.id == item.id);
      if (idx == -1) {
        _allScholarships.insert(0, item);
        if (_isFirebaseConnected) {
          await _firebase.upsertScholarship(item);
        }
        if (item.isVisibleToKohluUser &&
            item.isEligibleFor(_profile) &&
            !_alertedScholarshipIds.contains(item.id)) {
          newAlerts++;
          _alertedScholarshipIds.add(item.id);
          await NotificationService.instance.showEligibleScholarshipAlert(
            item,
            withVoice: _voiceEnabled && newAlerts == 1,
          );
        }
      } else {
        _allScholarships[idx] = item;
      }
    }
    _lastSyncTime = DateTime.now();
    await _prefs.setString(_lastSyncKey, _lastSyncTime!.toIso8601String());
    await _prefs.setStringList(
      _alertedScholarshipIdsKey,
      _alertedScholarshipIds.toList(),
    );
    await _cacheScholarships();
    notifyListeners();
    return newAlerts;
  }

  /// Generates a ready-to-paste `feed.json` containing all Jobs and Scholarships
  /// so the Owner can paste it into GitHub (`marri7i6/rizi-job-locator/main/feed.json`).
  String exportFeedJson() {
    final payload = {
      'version': 1,
      'updatedAt': DateTime.now().toUtc().toIso8601String(),
      'appName': AppConstants.appName,
      'jobs': _allJobs.map((e) => e.toMap()).toList(),
      'scholarships': _allScholarships.map((e) => e.toMap()).toList(),
    };
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  Future<int> mergeRemoteJobs(List<JobItem> remoteJobs) async {
    int newKohluAlerts = 0;
    for (final job in remoteJobs) {
      final idx = _allJobs.indexWhere((j) => j.id == job.id);
      if (idx == -1) {
        _allJobs.insert(0, job);
        if (_isFirebaseConnected) {
          await _firebase.upsertJob(job);
        }
        if (job.isKohluDomicile) {
          await NotificationService.instance.scheduleLastDateReminders(
            job,
            isApplied: isApplied(job.id),
          );
        }
        if (job.isKohluDaAlertMatch && !_alertedJobIds.contains(job.id)) {
          newKohluAlerts++;
          _alertedJobIds.add(job.id);
          await NotificationService.instance.showNewKohluJobAlert(
            job,
            withVoice: _voiceEnabled && newKohluAlerts == 1,
          );
        }
      } else {
        _allJobs[idx] = job;
      }
    }
    _lastSyncTime = DateTime.now();
    await _prefs.setString(_lastSyncKey, _lastSyncTime!.toIso8601String());
    await _prefs.setStringList(_alertedJobIdsKey, _alertedJobIds.toList());
    await _cacheJobs();
    notifyListeners();
    return newKohluAlerts;
  }

  Future<void> rescheduleAllReminders() async {
    for (final job in kohluJobs) {
      await NotificationService.instance.scheduleLastDateReminders(
        job,
        isApplied: isApplied(job.id),
      );
    }
  }

  Future<void> markLastSyncNow() async {
    _lastSyncTime = DateTime.now();
    await _prefs.setString(_lastSyncKey, _lastSyncTime!.toIso8601String());
    notifyListeners();
  }

  Future<void> _cacheJobs() async {
    await _prefs.setString(
      _jobsCacheKey,
      jsonEncode(_allJobs.map((e) => e.toMap()).toList()),
    );
  }

  Future<void> _cacheScholarships() async {
    await _prefs.setString(
      _scholarshipsCacheKey,
      jsonEncode(_allScholarships.map((e) => e.toMap()).toList()),
    );
  }

  Future<void> _cacheApplications() async {
    await _prefs.setString(
      _applicationsCacheKey,
      jsonEncode(_applications.map((e) => e.toMap()).toList()),
    );
  }

  @override
  void dispose() {
    _jobsSub?.cancel();
    _scholarshipsSub?.cancel();
    _applicationsSub?.cancel();
    super.dispose();
  }

  // -------------------- INITIAL OFFLINE SEED DATA --------------------

  List<JobItem> _buildInitialSeedJobs() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    return [
      JobItem(
        id: 'kohlu_job_001',
        title: 'Junior Clerk (DA / Matric)',
        department: 'District Education Office Kohlu',
        city: 'Kohlu',
        domicile: 'Kohlu',
        education: 'DA',
        lastDate: today.add(const Duration(days: 3)),
        vacancies: 4,
        scale: 'BPS-11',
        feeAmount: 500,
        challanUrl: 'https://www.balochistan.gov.pk/',
        description:
            'Government of Balochistan Education Department invites applications from candidates holding Kohlu domicile for Junior Clerk positions in District Kohlu offices.',
        requirements:
            'Domicile: Kohlu\nEducation: DA / Intermediate or equivalent\nAge Limit: 18 to 28 years\nDocuments: CNIC, Matric Certificate, DA Certificate, Domicile, Passport Photo.',
        applyInstructions:
            'Fill the One Click Apply form, sign inside the Sign Here box, upload the paid Challan photo, and submit.',
        isGovernment: true,
        createdAt: today.subtract(const Duration(days: 4)),
      ),
      JobItem(
        id: 'kohlu_job_002',
        title: 'Field Assistant (Health Center)',
        department: 'District Health Department Kohlu',
        city: 'Kohlu',
        domicile: 'Kohlu',
        education: 'DA',
        lastDate: today.add(const Duration(days: 1)),
        vacancies: 6,
        scale: 'BPS-09',
        feeAmount: 300,
        challanUrl: 'https://www.balochistan.gov.pk/',
        description:
            'Urgent government vacancies at Basic Health Units across Kohlu district for local Kohlu domicile holders with DA education.',
        requirements:
            'Domicile: Kohlu Only\nEducation: DA / Matric with Science\nAge Limit: 18 to 30 years\nMust be resident of Kohlu.',
        applyInstructions:
            'Deposit PKR 300 challan fee, upload challan photo in app, and complete One Click Apply with your finger signature.',
        isGovernment: true,
        createdAt: today.subtract(const Duration(days: 6)),
      ),
      JobItem(
        id: 'kohlu_job_003',
        title: 'Sub Engineer / Technical Helper',
        department: 'Public Health Engineering Kohlu',
        city: 'Kohlu',
        domicile: 'Kohlu',
        education: 'DA',
        lastDate: today.add(const Duration(days: 10)),
        vacancies: 3,
        scale: 'BPS-07',
        feeAmount: 0,
        challanUrl: '',
        description:
            'Free government recruitment for water supply monitoring and technical support staff in Kohlu district. No challan fee required.',
        requirements:
            'Domicile: Kohlu\nEducation: DA / Diploma\nNo application fee\nAge Limit: 18 to 32 years.',
        applyInstructions:
            'No fee required. Review auto-filled details, draw your signature, and tap Submit.',
        isGovernment: true,
        createdAt: today.subtract(const Duration(days: 1)),
      ),
      JobItem(
        id: 'kohlu_job_004',
        title: 'Data Entry Operator',
        department: 'Deputy Commissioner Office Kohlu',
        city: 'Kohlu',
        domicile: 'Kohlu',
        education: 'DA',
        lastDate: today.add(const Duration(days: 14)),
        vacancies: 2,
        scale: 'BPS-12',
        feeAmount: 700,
        challanUrl: 'https://www.balochistan.gov.pk/',
        description:
            'Applications are invited from eligible candidates with Kohlu domicile for Data Entry Operator post at DC Office Kohlu.',
        requirements:
            'Domicile: Kohlu\nEducation: DA / Basic Computer Knowledge\nAge Limit: 20 to 30 years.',
        applyInstructions:
            'Submit challan fee PKR 700, upload clear photo of bank receipt, and submit form with signature.',
        isGovernment: true,
        createdAt: today,
      ),
      JobItem(
        id: 'other_job_quetta_001',
        title: 'Stenographer (Quetta Only)',
        department: 'Civil Secretariat Quetta',
        city: 'Quetta',
        domicile: 'Quetta',
        education: 'BA/BSc',
        lastDate: today.add(const Duration(days: 9)),
        vacancies: 5,
        scale: 'BPS-14',
        feeAmount: 600,
        description: 'Hidden from Kohlu user feed because Domicile is Quetta.',
        isGovernment: true,
        createdAt: today,
      ),
      JobItem(
        id: 'other_job_sibi_002',
        title: 'Naib Qasid (Sibi Only)',
        department: 'Revenue Office Sibi',
        city: 'Sibi',
        domicile: 'Sibi',
        education: 'Matric',
        lastDate: today.add(const Duration(days: 7)),
        vacancies: 3,
        scale: 'BPS-02',
        feeAmount: 0,
        description: 'Hidden from Kohlu user feed because Domicile is Sibi.',
        isGovernment: true,
        createdAt: today,
      ),
    ];
  }

  List<ScholarshipItem> _buildInitialSeedScholarships() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    return [
      ScholarshipItem(
        id: 'sch_kohlu_001',
        title: 'Balochistan Education Endowment Fund (BEEF)',
        organization: 'Government of Balochistan',
        domicileScope: 'All Balochistan',
        type: 'Scholarship',
        requiredEducation: 'Matric',
        minAge: 14,
        maxAge: 28,
        stipendAmount: 'PKR 36,000 / year + Tuition',
        lastDate: today.add(const Duration(days: 20)),
        applyUrl: 'https://beef.org.pk/',
        description:
            'Fully funded provincial merit and need-based scholarship covering tuition fees and annual stipend for students holding Balochistan domicile.',
        createdAt: today,
      ),
      ScholarshipItem(
        id: 'sch_kohlu_002',
        title: 'Free Residential Cadet Admission — Kohlu Quota',
        organization: 'Cadet College Kohlu',
        domicileScope: 'Kohlu',
        type: 'Free School/College',
        requiredEducation: 'Primary',
        minAge: 11,
        maxAge: 16,
        stipendAmount: '100% Free Tuition & Hostel',
        lastDate: today.add(const Duration(days: 15)),
        applyUrl: 'https://www.balochistan.gov.pk/',
        description:
            'Special free admission quota with hostel and books for deserving students belonging strictly to Kohlu district.',
        createdAt: today.subtract(const Duration(days: 1)),
      ),
      ScholarshipItem(
        id: 'sch_kohlu_003',
        title: 'Kohlu Youth Technical Training & Stipend',
        organization: 'B-TEVTA & District Kohlu',
        domicileScope: 'Kohlu',
        type: 'Free School/College',
        requiredEducation: 'DA',
        minAge: 16,
        maxAge: 32,
        stipendAmount: 'Free Course + PKR 6,000 / month',
        lastDate: today.add(const Duration(days: 12)),
        applyUrl: 'https://www.balochistan.gov.pk/',
        description:
            'Free 6-month IT, Solar, and Electrician diploma training with monthly stipend exclusively for Kohlu domicile holders.',
        createdAt: today.subtract(const Duration(days: 2)),
      ),
      ScholarshipItem(
        id: 'sch_bal_004',
        title: 'HEC Balochistan Undergraduate Scholarship',
        organization: 'Higher Education Commission (HEC)',
        domicileScope: 'All Balochistan',
        type: 'Scholarship',
        requiredEducation: 'FA/FSc',
        minAge: 17,
        maxAge: 26,
        stipendAmount: 'Full Tuition + PKR 10,000 / month',
        lastDate: today.add(const Duration(days: 25)),
        applyUrl: 'https://www.hec.gov.pk/',
        description:
            'Undergraduate scholarship for students from Balochistan covering full university tuition, hostel allowance, and books.',
        createdAt: today.subtract(const Duration(days: 3)),
      ),
    ];
  }
}
