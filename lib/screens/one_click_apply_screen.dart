import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import '../core/app_theme.dart';
import '../models/job_item.dart';
import '../services/signature_pad_controller.dart';
import '../services/storage_service.dart';

class OneClickApplyScreen extends StatefulWidget {
  final JobItem job;
  final StorageService storage;

  const OneClickApplyScreen({
    super.key,
    required this.job,
    required this.storage,
  });

  @override
  State<OneClickApplyScreen> createState() => _OneClickApplyScreenState();
}

class _OneClickApplyScreenState extends State<OneClickApplyScreen> {
  final SignaturePadController _signatureController = SignaturePadController();
  final GlobalKey _signatureKey = GlobalKey();
  final ImagePicker _picker = ImagePicker();

  String _challanPath = '';
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _challanPath = widget.storage.getChallanPhoto(widget.job.id);
  }

  @override
  void dispose() {
    _signatureController.dispose();
    super.dispose();
  }

  Future<void> _pickChallan(ImageSource source) async {
    try {
      final picked = await _picker.pickImage(
        source: source,
        imageQuality: 80,
      );
      if (picked == null) return;
      await widget.storage.saveChallanPhoto(widget.job.id, picked.path);
      if (mounted) {
        setState(() {
          _challanPath = widget.storage.getChallanPhoto(widget.job.id);
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not pick photo: $e')),
        );
      }
    }
  }

  Future<void> _submit() async {
    final profile = widget.storage.profile;
    if (!profile.hasBasicFields) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please complete your Profile tab before applying.'),
        ),
      );
      return;
    }

    if (_signatureController.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please draw your finger signature inside the box.'),
        ),
      );
      return;
    }

    if (widget.job.feeAmount > 0 && _challanPath.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Please upload the paid challan photo (PKR ${widget.job.feeAmount}).',
          ),
        ),
      );
      return;
    }

    setState(() => _submitting = true);
    try {
      final box =
          _signatureKey.currentContext?.findRenderObject() as RenderBox?;
      final size = box?.size ?? const Size(600, 180);
      final bytes = await _signatureController.toPngBytes(size);
      if (bytes == null) {
        throw StateError('Signature export returned empty bytes.');
      }

      final app = await widget.storage.submitApplication(
        job: widget.job,
        signatureBytes: bytes,
        challanPhotoPath: _challanPath,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppTheme.eligibleGreen,
          content: Text(
            app.syncedToCloud
                ? 'Application uploaded to Firebase Cloud successfully!'
                : 'Application saved locally (will sync when Firebase is connected).',
          ),
        ),
      );
      Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Submission failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = widget.storage.profile;

    return Scaffold(
      appBar: AppBar(title: const Text('One-Click Apply')),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.job.title,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      widget.job.department,
                      style: const TextStyle(color: AppTheme.textMuted),
                    ),
                    const Divider(height: 20),
                    _AutoField('Full Name', profile.fullName),
                    _AutoField('Father Name', profile.fatherName),
                    _AutoField('CNIC', profile.cnic),
                    _AutoField('Domicile', profile.domicile),
                    _AutoField('Education', profile.education),
                    _AutoField('Phone', profile.phoneNumber),
                    _AutoField('Date of Birth', profile.dateOfBirth),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Finger Signature (PNG Upload)',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                            ),
                          ),
                        ),
                        TextButton.icon(
                          onPressed: _signatureController.clear,
                          icon: const Icon(Icons.clear, size: 18),
                          label: const Text('Clear'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    KeyedSubtree(
                      key: _signatureKey,
                      child: SignaturePadWidget(
                        controller: _signatureController,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.job.feeAmount > 0
                          ? 'Paid Challan Photo (PKR ${widget.job.feeAmount})'
                          : 'Challan Photo (Optional — No Fee)',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 10),
                    if (_challanPath.isNotEmpty &&
                        File(_challanPath).existsSync()) ...[
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Image.file(
                          File(_challanPath),
                          height: 160,
                          width: double.infinity,
                          fit: BoxFit.cover,
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => _pickChallan(ImageSource.camera),
                            icon: const Icon(Icons.camera_alt_outlined),
                            label: const Text('Camera'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => _pickChallan(ImageSource.gallery),
                            icon: const Icon(Icons.photo_library_outlined),
                            label: const Text('Gallery'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _submitting ? null : _submit,
                icon: _submitting
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.cloud_upload_outlined),
                label: Text(
                  _submitting ? 'Submitting...' : 'Submit Application',
                ),
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 52),
                  backgroundColor: AppTheme.eligibleGreen,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AutoField extends StatelessWidget {
  final String label;
  final String value;

  const _AutoField(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: const TextStyle(
                color: AppTheme.textMuted,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value.trim().isEmpty ? 'Not set in Profile' : value,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 13,
                color: value.trim().isEmpty
                    ? AppTheme.dangerRed
                    : AppTheme.inkBlack,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
