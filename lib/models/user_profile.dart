import 'dart:convert';

class UserProfile {
  final String fullName;
  final String fatherName;
  final String cnic;
  final String city;
  final String domicile;
  final String education;
  final String dateOfBirth;
  final String phoneNumber;
  final bool isComplete;

  const UserProfile({
    required this.fullName,
    required this.fatherName,
    required this.cnic,
    required this.city,
    required this.domicile,
    required this.education,
    required this.dateOfBirth,
    required this.phoneNumber,
    this.isComplete = false,
  });

  factory UserProfile.empty() => const UserProfile(
        fullName: '',
        fatherName: '',
        cnic: '',
        city: 'Kohlu',
        domicile: 'Kohlu',
        education: 'DA',
        dateOfBirth: '',
        phoneNumber: '',
        isComplete: false,
      );

  /// Calculates age in full years from [dateOfBirth] (supports YYYY-MM-DD or DD/MM/YYYY).
  int? get ageInYears {
    final parsed = parsedDateOfBirth;
    if (parsed == null) return null;
    final now = DateTime.now();
    int age = now.year - parsed.year;
    final hadBirthday = now.month > parsed.month ||
        (now.month == parsed.month && now.day >= parsed.day);
    if (!hadBirthday) age--;
    return age < 0 ? null : age;
  }

  DateTime? get parsedDateOfBirth {
    final raw = dateOfBirth.trim();
    if (raw.isEmpty) return null;
    final iso = DateTime.tryParse(raw);
    if (iso != null) return iso;

    final parts = raw.split(RegExp(r'[/\-]'));
    if (parts.length == 3) {
      final first = int.tryParse(parts[0]);
      final second = int.tryParse(parts[1]);
      final third = int.tryParse(parts[2]);
      if (first != null && second != null && third != null) {
        if (third > 1900 && second >= 1 && second <= 12 && first >= 1 && first <= 31) {
          return DateTime(third, second, first);
        }
        if (first > 1900 && second >= 1 && second <= 12 && third >= 1 && third <= 31) {
          return DateTime(first, second, third);
        }
      }
    }
    return null;
  }

  bool get isKohluDomicile => domicile.trim().toLowerCase() == 'kohlu';

  bool get hasBasicFields =>
      fullName.trim().isNotEmpty &&
      fatherName.trim().isNotEmpty &&
      cnic.trim().isNotEmpty &&
      domicile.trim().isNotEmpty &&
      education.trim().isNotEmpty &&
      phoneNumber.trim().isNotEmpty;

  UserProfile copyWith({
    String? fullName,
    String? fatherName,
    String? cnic,
    String? city,
    String? domicile,
    String? education,
    String? dateOfBirth,
    String? phoneNumber,
    bool? isComplete,
  }) {
    return UserProfile(
      fullName: fullName ?? this.fullName,
      fatherName: fatherName ?? this.fatherName,
      cnic: cnic ?? this.cnic,
      city: city ?? this.city,
      domicile: domicile ?? this.domicile,
      education: education ?? this.education,
      dateOfBirth: dateOfBirth ?? this.dateOfBirth,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      isComplete: isComplete ?? this.isComplete,
    );
  }

  Map<String, dynamic> toMap() => {
        'fullName': fullName,
        'fatherName': fatherName,
        'cnic': cnic,
        'city': city,
        'domicile': domicile,
        'education': education,
        'dateOfBirth': dateOfBirth,
        'phoneNumber': phoneNumber,
        'isComplete': isComplete,
      };

  factory UserProfile.fromMap(Map<String, dynamic> map) => UserProfile(
        fullName: (map['fullName'] ?? '').toString(),
        fatherName: (map['fatherName'] ?? '').toString(),
        cnic: (map['cnic'] ?? '').toString(),
        city: (map['city'] ?? 'Kohlu').toString(),
        domicile: (map['domicile'] ?? 'Kohlu').toString(),
        education: (map['education'] ?? 'DA').toString(),
        dateOfBirth: (map['dateOfBirth'] ?? '').toString(),
        phoneNumber: (map['phoneNumber'] ?? '').toString(),
        isComplete: map['isComplete'] == true,
      );

  String toJson() => jsonEncode(toMap());

  factory UserProfile.fromJson(String source) =>
      UserProfile.fromMap(jsonDecode(source) as Map<String, dynamic>);
}
