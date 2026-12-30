import 'package:flutter_test/flutter_test.dart';
import 'package:rizi_kohlu_app/models/scholarship_item.dart';
import 'package:rizi_kohlu_app/models/user_profile.dart';

void main() {
  test('Scholarship eligibility matches Kohlu domicile, education, and age', () {
    final profile = UserProfile(
      fullName: 'Ali Marri',
      fatherName: 'Khan Marri',
      cnic: '54400-1234567-1',
      city: 'Kohlu',
      domicile: 'Kohlu',
      education: 'DA',
      dateOfBirth: '2004-05-10',
      phoneNumber: '03001234567',
      isComplete: true,
    );

    final eligibleItem = ScholarshipItem(
      id: 'sch_1',
      title: 'Kohlu Merit Scholarship',
      organization: 'District Education Kohlu',
      domicileScope: 'Kohlu',
      type: 'Scholarship',
      requiredEducation: 'Matric',
      minAge: 16,
      maxAge: 28,
      stipendAmount: 'PKR 30,000 / year',
      lastDate: DateTime.now().add(const Duration(days: 10)),
      applyUrl: 'https://beef.org.pk/',
      description: 'Test scholarship for Kohlu students.',
      createdAt: DateTime.now(),
    );

    final result = eligibleItem.checkEligibility(profile);
    expect(result.isEligible, isTrue);

    final nonKohluProfile = profile.copyWith(domicile: 'Quetta');
    final blockedResult = eligibleItem.checkEligibility(nonKohluProfile);
    expect(blockedResult.isEligible, isFalse);
  });
}
