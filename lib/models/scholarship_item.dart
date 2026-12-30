import '../core/app_constants.dart';
import 'user_profile.dart';

class EligibilityResult {
  final bool isEligible;
  final List<String> reasons;

  const EligibilityResult({
    required this.isEligible,
    required this.reasons,
  });
}

class ScholarshipItem {
  final String id;
  final String title;
  final String organization;

  /// Must be 'Kohlu' or 'All Balochistan'.
  final String domicileScope;

  /// Must be 'Scholarship' or 'Free School/College'.
  final String type;

  final String requiredEducation;
  final int minAge;
  final int maxAge;
  final String stipendAmount;
  final DateTime lastDate;
  final String applyUrl;
  final String description;
  final DateTime createdAt;

  const ScholarshipItem({
    required this.id,
    required this.title,
    required this.organization,
    required this.domicileScope,
    required this.type,
    required this.requiredEducation,
    required this.minAge,
    required this.maxAge,
    required this.stipendAmount,
    required this.lastDate,
    required this.applyUrl,
    required this.description,
    required this.createdAt,
  });

  bool get isKohluScope => domicileScope.trim().toLowerCase() == 'kohlu';

  bool get isBalochistanScope =>
      domicileScope.trim().toLowerCase() == 'all balochistan';

  bool get isVisibleToKohluUser => isKohluScope || isBalochistanScope;

  bool get isFreeSchoolOrCollege =>
      type.trim().toLowerCase().contains('school') ||
      type.trim().toLowerCase().contains('college');

  bool get isExpired {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final deadline = DateTime(lastDate.year, lastDate.month, lastDate.day);
    return deadline.isBefore(today);
  }

  int get daysRemaining {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final deadline = DateTime(lastDate.year, lastDate.month, lastDate.day);
    return deadline.difference(today).inDays;
  }

  /// Automatic Eligibility Checker comparing this scholarship/free school
  /// against the user's domicile, education, and dateOfBirth/age.
  EligibilityResult checkEligibility(UserProfile profile) {
    final reasons = <String>[];

    if (isExpired) {
      reasons.add('Last date has passed');
    }

    // 1. Domicile check
    final userDomicile = profile.domicile.trim().toLowerCase();
    if (isKohluScope) {
      if (userDomicile != 'kohlu') {
        reasons.add('Requires Kohlu domicile');
      }
    } else if (isBalochistanScope) {
      if (userDomicile.isEmpty) {
        reasons.add('Set your domicile in Profile');
      }
    } else if (userDomicile != domicileScope.trim().toLowerCase()) {
      reasons.add('Requires $domicileScope domicile');
    }

    // 2. Education check
    if (!AppConstants.meetsEducationRequirement(
      profile.education,
      requiredEducation,
    )) {
      reasons.add('Needs $requiredEducation education');
    }

    // 3. Age check (derived from profile.dateOfBirth)
    final age = profile.ageInYears;
    if (age == null) {
      // Allow tentative match only if user hasn't entered DOB? No — enforce clearly
      // so the badge reflects verified eligibility when DOB is filled.
      reasons.add('Add Date of Birth in Profile');
    } else {
      if (age < minAge) {
        reasons.add('Minimum age is $minAge (you are $age)');
      } else if (age > maxAge) {
        reasons.add('Maximum age is $maxAge (you are $age)');
      }
    }

    return EligibilityResult(
      isEligible: reasons.isEmpty,
      reasons: reasons,
    );
  }

  bool isEligibleFor(UserProfile profile) => checkEligibility(profile).isEligible;

  ScholarshipItem copyWith({
    String? id,
    String? title,
    String? organization,
    String? domicileScope,
    String? type,
    String? requiredEducation,
    int? minAge,
    int? maxAge,
    String? stipendAmount,
    DateTime? lastDate,
    String? applyUrl,
    String? description,
    DateTime? createdAt,
  }) {
    return ScholarshipItem(
      id: id ?? this.id,
      title: title ?? this.title,
      organization: organization ?? this.organization,
      domicileScope: domicileScope ?? this.domicileScope,
      type: type ?? this.type,
      requiredEducation: requiredEducation ?? this.requiredEducation,
      minAge: minAge ?? this.minAge,
      maxAge: maxAge ?? this.maxAge,
      stipendAmount: stipendAmount ?? this.stipendAmount,
      lastDate: lastDate ?? this.lastDate,
      applyUrl: applyUrl ?? this.applyUrl,
      description: description ?? this.description,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'title': title,
        'organization': organization,
        'domicileScope': domicileScope,
        'type': type,
        'requiredEducation': requiredEducation,
        'minAge': minAge,
        'maxAge': maxAge,
        'stipendAmount': stipendAmount,
        'lastDate': lastDate.toIso8601String(),
        'applyUrl': applyUrl,
        'description': description,
        'createdAt': createdAt.toIso8601String(),
      };

  factory ScholarshipItem.fromMap(Map<String, dynamic> map) => ScholarshipItem(
        id: (map['id'] ?? '').toString(),
        title: (map['title'] ?? '').toString(),
        organization: (map['organization'] ?? '').toString(),
        domicileScope: (map['domicileScope'] ?? 'Kohlu').toString(),
        type: (map['type'] ?? 'Scholarship').toString(),
        requiredEducation: (map['requiredEducation'] ?? 'Matric').toString(),
        minAge: _parseInt(map['minAge'], fallback: 10),
        maxAge: _parseInt(map['maxAge'], fallback: 35),
        stipendAmount: (map['stipendAmount'] ?? 'Full Tuition Free').toString(),
        lastDate: _parseDate(map['lastDate']) ??
            DateTime.now().add(const Duration(days: 14)),
        applyUrl: (map['applyUrl'] ?? '').toString(),
        description: (map['description'] ?? '').toString(),
        createdAt: _parseDate(map['createdAt']) ?? DateTime.now(),
      );

  static DateTime? _parseDate(dynamic value) {
    if (value == null) return null;
    if (value is DateTime) return value;
    if (value is int) return DateTime.fromMillisecondsSinceEpoch(value);
    final str = value.toString().trim();
    if (str.isEmpty) return null;
    return DateTime.tryParse(str);
  }

  static int _parseInt(dynamic value, {int fallback = 0}) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? fallback;
  }
}
