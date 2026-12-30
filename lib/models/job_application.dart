class JobApplication {
  final String id;
  final String jobId;
  final String jobTitle;
  final String department;
  final String fullName;
  final String fatherName;
  final String cnic;
  final String city;
  final String domicile;
  final String education;
  final String dateOfBirth;
  final String phoneNumber;
  final String signaturePath;
  final String signatureUrl;
  final String challanPhotoPath;
  final String challanPhotoUrl;
  final int feeAmount;
  final DateTime appliedAt;
  final String status;
  final bool syncedToCloud;

  const JobApplication({
    required this.id,
    required this.jobId,
    required this.jobTitle,
    required this.department,
    required this.fullName,
    required this.fatherName,
    required this.cnic,
    required this.city,
    required this.domicile,
    required this.education,
    required this.dateOfBirth,
    required this.phoneNumber,
    required this.signaturePath,
    this.signatureUrl = '',
    required this.challanPhotoPath,
    this.challanPhotoUrl = '',
    required this.feeAmount,
    required this.appliedAt,
    required this.status,
    this.syncedToCloud = false,
  });

  JobApplication copyWith({
    String? signatureUrl,
    String? challanPhotoUrl,
    String? status,
    bool? syncedToCloud,
  }) {
    return JobApplication(
      id: id,
      jobId: jobId,
      jobTitle: jobTitle,
      department: department,
      fullName: fullName,
      fatherName: fatherName,
      cnic: cnic,
      city: city,
      domicile: domicile,
      education: education,
      dateOfBirth: dateOfBirth,
      phoneNumber: phoneNumber,
      signaturePath: signaturePath,
      signatureUrl: signatureUrl ?? this.signatureUrl,
      challanPhotoPath: challanPhotoPath,
      challanPhotoUrl: challanPhotoUrl ?? this.challanPhotoUrl,
      feeAmount: feeAmount,
      appliedAt: appliedAt,
      status: status ?? this.status,
      syncedToCloud: syncedToCloud ?? this.syncedToCloud,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'jobId': jobId,
        'jobTitle': jobTitle,
        'department': department,
        'fullName': fullName,
        'fatherName': fatherName,
        'cnic': cnic,
        'city': city,
        'domicile': domicile,
        'education': education,
        'dateOfBirth': dateOfBirth,
        'phoneNumber': phoneNumber,
        'signaturePath': signaturePath,
        'signatureUrl': signatureUrl,
        'challanPhotoPath': challanPhotoPath,
        'challanPhotoUrl': challanPhotoUrl,
        'feeAmount': feeAmount,
        'appliedAt': appliedAt.toIso8601String(),
        'status': status,
        'syncedToCloud': syncedToCloud,
      };

  factory JobApplication.fromMap(Map<String, dynamic> map) => JobApplication(
        id: (map['id'] ?? '').toString(),
        jobId: (map['jobId'] ?? '').toString(),
        jobTitle: (map['jobTitle'] ?? '').toString(),
        department: (map['department'] ?? '').toString(),
        fullName: (map['fullName'] ?? '').toString(),
        fatherName: (map['fatherName'] ?? '').toString(),
        cnic: (map['cnic'] ?? '').toString(),
        city: (map['city'] ?? '').toString(),
        domicile: (map['domicile'] ?? '').toString(),
        education: (map['education'] ?? '').toString(),
        dateOfBirth: (map['dateOfBirth'] ?? '').toString(),
        phoneNumber: (map['phoneNumber'] ?? '').toString(),
        signaturePath: (map['signaturePath'] ?? '').toString(),
        signatureUrl: (map['signatureUrl'] ?? '').toString(),
        challanPhotoPath: (map['challanPhotoPath'] ?? '').toString(),
        challanPhotoUrl: (map['challanPhotoUrl'] ?? '').toString(),
        feeAmount: map['feeAmount'] is int
            ? map['feeAmount'] as int
            : int.tryParse(map['feeAmount']?.toString() ?? '') ?? 0,
        appliedAt: DateTime.tryParse(map['appliedAt']?.toString() ?? '') ??
            DateTime.now(),
        status: (map['status'] ?? 'Applied').toString(),
        syncedToCloud: map['syncedToCloud'] == true,
      );
}
