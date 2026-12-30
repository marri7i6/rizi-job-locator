import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import '../core/app_constants.dart';
import '../core/app_theme.dart';
import '../models/user_profile.dart';
import '../services/storage_service.dart';
import 'owner_login_screen.dart';

class ProfileScreen extends StatefulWidget {
  final StorageService storage;

  const ProfileScreen({super.key, required this.storage});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _fatherCtrl;
  late final TextEditingController _cnicCtrl;
  late final TextEditingController _cityCtrl;
  late final TextEditingController _domicileCtrl;
  late final TextEditingController _dobCtrl;
  late final TextEditingController _phoneCtrl;
  late String _education;

  @override
  void initState() {
    super.initState();
    final p = widget.storage.profile;
    _nameCtrl = TextEditingController(text: p.fullName);
    _fatherCtrl = TextEditingController(text: p.fatherName);
    _cnicCtrl = TextEditingController(text: p.cnic);
    _cityCtrl = TextEditingController(text: p.city);
    _domicileCtrl = TextEditingController(text: p.domicile);
    _dobCtrl = TextEditingController(text: p.dateOfBirth);
    _phoneCtrl = TextEditingController(text: p.phoneNumber);
    _education = AppConstants.educationLevels.contains(p.education)
        ? p.education
        : 'DA';
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _fatherCtrl.dispose();
    _cnicCtrl.dispose();
    _cityCtrl.dispose();
    _domicileCtrl.dispose();
    _dobCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDob() async {
    final now = DateTime.now();
    final initial = widget.storage.profile.parsedDateOfBirth ??
        DateTime(now.year - 20, 1, 1);
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(1960),
      lastDate: DateTime(now.year - 5),
    );
    if (picked != null) {
      _dobCtrl.text = DateFormat('yyyy-MM-dd').format(picked);
      setState(() {});
    }
  }

  Future<void> _saveProfile() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final updated = UserProfile(
      fullName: _nameCtrl.text.trim(),
      fatherName: _fatherCtrl.text.trim(),
      cnic: _cnicCtrl.text.trim(),
      city: _cityCtrl.text.trim(),
      domicile: _domicileCtrl.text.trim(),
      education: _education,
      dateOfBirth: _dobCtrl.text.trim(),
      phoneNumber: _phoneCtrl.text.trim(),
    );
    await widget.storage.saveProfile(updated);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: AppTheme.eligibleGreen,
        content: Text(
          'Profile saved! ${widget.storage.eligibleScholarshipCount} eligible scholarships found.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final agePreview = UserProfile.empty()
        .copyWith(dateOfBirth: _dobCtrl.text.trim())
        .ageInYears;

    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Your One-Click Apply Profile',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Used to auto-fill job forms and automatically check Scholarship & Free School eligibility.',
                    style: TextStyle(color: AppTheme.textMuted, fontSize: 12),
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _nameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Full Name',
                      prefixIcon: Icon(Icons.person_outline),
                    ),
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? 'Required' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _fatherCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Father Name',
                      prefixIcon: Icon(Icons.family_restroom_outlined),
                    ),
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? 'Required' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _cnicCtrl,
                    decoration: const InputDecoration(
                      labelText: 'CNIC / B-Form',
                      prefixIcon: Icon(Icons.credit_card_outlined),
                    ),
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? 'Required' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _phoneCtrl,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'Phone Number',
                      prefixIcon: Icon(Icons.phone_outlined),
                    ),
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? 'Required' : null,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _cityCtrl,
                          decoration: const InputDecoration(labelText: 'City'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextFormField(
                          controller: _domicileCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Domicile',
                          ),
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? 'Required'
                              : null,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: _education,
                    decoration: const InputDecoration(
                      labelText: 'Education',
                      prefixIcon: Icon(Icons.school_outlined),
                    ),
                    items: AppConstants.educationLevels
                        .map(
                          (edu) => DropdownMenuItem(
                            value: edu,
                            child: Text(edu),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      if (value != null) setState(() => _education = value);
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _dobCtrl,
                    readOnly: true,
                    onTap: _pickDob,
                    decoration: InputDecoration(
                      labelText: agePreview == null
                          ? 'Date of Birth (YYYY-MM-DD)'
                          : 'Date of Birth (Age: $agePreview yrs)',
                      prefixIcon: const Icon(Icons.cake_outlined),
                      suffixIcon: const Icon(Icons.calendar_today_outlined),
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _saveProfile,
                      icon: const Icon(Icons.save_outlined),
                      label: const Text('Save Profile & Check Eligibility'),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Card(
            child: SwitchListTile(
              title: const Text(
                'Voice Notifications',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: const Text(
                'Speak alerts for new Kohlu jobs & eligible scholarships',
              ),
              value: widget.storage.voiceEnabled,
              activeThumbColor: AppTheme.primaryNavy,
              onChanged: widget.storage.setVoiceEnabled,
            ),
          ),
          const SizedBox(height: 14),
          Card(
            child: ListTile(
              leading: const CircleAvatar(
                backgroundColor: AppTheme.primaryNavy,
                child: Icon(
                  Icons.admin_panel_settings,
                  color: AppTheme.accentGold,
                ),
              ),
              title: const Text(
                'Owner Portion',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
              subtitle: Text(
                widget.storage.isFirebaseConnected
                    ? 'Firebase Auth protected (Email / Password)'
                    : 'Manage Jobs, Scholarships, Settings & APK Share',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => OwnerLoginScreen(storage: widget.storage),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
