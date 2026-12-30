class JobItem {
  final String id;
  final String title;
  final String department;
  final String city;
  final String domicile;
  final String education;
  final DateTime lastDate;
  final int vacancies;
  final String scale;
  final int feeAmount;
  final String challanUrl;
  final String description;
  final String requirements;
  final String applyInstructions;
  final bool isGovernment;
  final DateTime createdAt;

  const JobItem({
    required this.id,
    required this.title,
    required this.department,
    required this.city,
    required this.domicile,
    required this.education,
    required this.lastDate,
    this.vacancies = 1,
    this.scale = '',
    this.feeAmount = 0,
    this.challanUrl = '',
    this.description = '',
    this.requirements = '',
    this.applyInstructions = '',
    this.isGovernment = true,
    required this.createdAt,
  });

  bool get isKohluDomicile => domicile.trim().toLowerCase() == 'kohlu';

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

  bool get isKohluDaAlertMatch {
    final edu = education.trim().toLowerCase();
    return isKohluDomicile &&
        !isExpired &&
        (edu.contains('da') || edu.contains('matric') || edu.contains('inter'));
  }

  JobItem copyWith({
    String? id,
    String? title,
    String? department,
    String? city,
    String? domicile,
    String? education,
    DateTime? lastDate,
    int? vacancies,
    String? scale,
    int? feeAmount,
    String? challanUrl,
    String? description,
    String? requirements,
    String? applyInstructions,
    bool? isGovernment,
    DateTime? createdAt,
  }) {
    return JobItem(
      id: id ?? this.id,
      title: title ?? this.title,
      department: department ?? this.department,
      city: city ?? this.city,
      domicile: domicile ?? this.domicile,
      education: education ?? this.education,
      lastDate: lastDate ?? this.lastDate,
      vacancies: vacancies ?? this.vacancies,
      scale: scale ?? this.scale,
      feeAmount: feeAmount ?? this.feeAmount,
      challanUrl: challanUrl ?? this.challanUrl,
      description: description ?? this.description,
      requirements: requirements ?? this.requirements,
      applyInstructions: applyInstructions ?? this.applyInstructions,
      isGovernment: isGovernment ?? this.isGovernment,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'title': title,
        'department': department,
        'city': city,
        'domicile': domicile,
        'education': education,
        'lastDate': lastDate.toIso8601String(),
        'vacancies': vacancies,
        'scale': scale,
        'feeAmount': feeAmount,
        'challanUrl': challanUrl,
        'description': description,
        'requirements': requirements,
        'applyInstructions': applyInstructions,
        'isGovernment': isGovernment,
        'createdAt': createdAt.toIso8601String(),
      };

  factory JobItem.fromMap(Map<String, dynamic> map) => JobItem(
        id: (map['id'] ?? '').toString(),
        title: (map['title'] ?? '').toString(),
        department: (map['department'] ?? '').toString(),
        city: (map['city'] ?? '').toString(),
        domicile: (map['domicile'] ?? '').toString(),
        education: (map['education'] ?? '').toString(),
        lastDate: _parseDate(map['lastDate']) ??
            DateTime.now().add(const Duration(days: 7)),
        vacancies: _parseInt(map['vacancies'], fallback: 1),
        scale: (map['scale'] ?? '').toString(),
        feeAmount: _parseInt(map['feeAmount'], fallback: 0),
        challanUrl: (map['challanUrl'] ?? '').toString(),
        description: (map['description'] ?? '').toString(),
        requirements: (map['requirements'] ?? '').toString(),
        applyInstructions: (map['applyInstructions'] ?? '').toString(),
        isGovernment: map['isGovernment'] != false,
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
