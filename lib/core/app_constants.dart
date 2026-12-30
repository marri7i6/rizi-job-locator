class AppConstants {
  AppConstants._();

  static const String appName = 'Rizi Job Locator';
  static const String appTagline =
      'Strict Kohlu Domicile • Govt Jobs • Scholarships & Free Schools';
  static const String strictDomicile = 'Kohlu';
  static const String provinceScope = 'All Balochistan';

  /// Default email hint for Firebase Auth Owner login (create this user in Firebase Console).
  static const String defaultOwnerEmailHint = 'owner@rizikohlu.pk';

  /// Direct HTTPS fallback link for APK sharing if no local APK file is bundled.
  static const String defaultApkDownloadUrl =
      'https://raw.githubusercontent.com/marri7i6/rizi-job-locator/apk/rizi-job-locator.apk';

  /// Live GitHub JSON feed URL for instant Jobs & Scholarships updates without Firebase.
  static const String defaultFeedUrl =
      'https://raw.githubusercontent.com/marri7i6/rizi-job-locator/main/feed.json';

  /// SHA-256 hash of initial local Owner password (can be changed anytime in Settings).
  static const String defaultLocalOwnerPasswordHash =
      '70cae0b71f4a09c9d949b11af9ebc4cfe165a22c486ec7609df3525158f20d33';

  /// Firestore collection names.
  static const String jobsCollection = 'jobs';
  static const String scholarshipsCollection = 'scholarships';
  static const String applicationsCollection = 'applications';

  /// Firebase Storage folder names.
  static const String signaturesStorageFolder = 'applications/signatures';
  static const String challansStorageFolder = 'applications/challans';

  /// Shared education levels ordered from lowest to highest for eligibility comparison.
  static const List<String> educationLevels = [
    'Primary',
    'Middle',
    'Matric',
    'DA',
    'FA/FSc',
    'Diploma',
    'BA/BSc',
    'BS/MA/MSc',
  ];

  static const List<String> scholarshipDomicileScopes = [
    'Kohlu',
    'All Balochistan',
  ];

  static const List<String> scholarshipTypes = [
    'Scholarship',
    'Free School/College',
  ];

  /// Returns an ordinal rank for an education label to check eligibility.
  static int educationRank(String raw) {
    final value = raw.trim().toLowerCase();
    if (value.isEmpty) return 0;
    if (RegExp(r'\b(phd|mphil|m\.phil)\b').hasMatch(value)) return 8;
    if (RegExp(r'\b(bs|b\.s|ma|m\.a|msc|m\.sc|master|masters|graduate)\b')
        .hasMatch(value)) {
      return 7;
    }
    if (RegExp(r'\b(ba|b\.a|bsc|b\.sc|bachelor|bachelors)\b').hasMatch(value)) {
      return 6;
    }
    if (RegExp(r'\b(diploma|dae|d\.a\.e)\b').hasMatch(value)) return 5;
    if (RegExp(r'\b(fa|f\.a|fsc|f\.sc|inter|intermediate|ics|i\.com)\b')
        .hasMatch(value)) {
      return 4;
    }
    if (RegExp(r'\b(da|d\.a|matric|ssc|s\.s\.c)\b').hasMatch(value)) return 3;
    if (RegExp(r'\b(middle)\b').hasMatch(value)) return 2;
    if (RegExp(r'\b(primary)\b').hasMatch(value)) return 1;
    return 0;
  }

  /// Checks whether [userEducation] meets [requiredEducation].
  static bool meetsEducationRequirement(
    String userEducation,
    String requiredEducation,
  ) {
    final req = requiredEducation.trim().toLowerCase();
    if (req.isEmpty || req == 'any' || req == 'all') return true;
    final user = userEducation.trim().toLowerCase();
    if (user.isEmpty) return false;
    if (user == req || user.contains(req) || req.contains(user)) return true;

    final userRank = educationRank(userEducation);
    final reqRank = educationRank(requiredEducation);
    if (userRank > 0 && reqRank > 0) {
      return userRank >= reqRank;
    }
    return false;
  }
}
