import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import '../core/app_constants.dart';
import '../core/app_theme.dart';
import '../models/job_item.dart';
import '../models/scholarship_item.dart';
import '../services/apk_share_service.dart';
import '../services/notification_service.dart';
import '../services/storage_service.dart';

class OwnerPortionScreen extends StatefulWidget {
  final StorageService storage;

  const OwnerPortionScreen({super.key, required this.storage});

  @override
  State<OwnerPortionScreen> createState() => _OwnerPortionScreenState();
}

class _OwnerPortionScreenState extends State<OwnerPortionScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final TextEditingController _feedUrlCtrl = TextEditingController();
  final TextEditingController _apkUrlCtrl = TextEditingController();
  final TextEditingController _newPasswordCtrl = TextEditingController();
  bool _syncingFeed = false;
  bool _updatingPassword = false;
  bool _sharingApk = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(() {
      if (mounted) setState(() {});
    });
    _feedUrlCtrl.text = widget.storage.remoteFeedUrl;
    _apkUrlCtrl.text = widget.storage.apkDownloadUrl;
  }

  @override
  void dispose() {
    _tabController.dispose();
    _feedUrlCtrl.dispose();
    _apkUrlCtrl.dispose();
    _newPasswordCtrl.dispose();
    super.dispose();
  }

  Future<void> _sendTestAlert() async {
    await NotificationService.instance.showTestAlert(
      withVoice: widget.storage.voiceEnabled,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Test notification + voice alert triggered!')),
    );
  }

  Future<void> _syncFeed() async {
    setState(() => _syncingFeed = true);
    try {
      final count = await widget.storage.syncRemoteFeedUrl(_feedUrlCtrl.text);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppTheme.eligibleGreen,
          content: Text('Feed synced! $count new Kohlu alerts sent.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Feed sync failed: $e')),
      );
    } finally {
      if (mounted) setState(() => _syncingFeed = false);
    }
  }

  Future<void> _updatePassword() async {
    final nextPwd = _newPasswordCtrl.text.trim();
    if (nextPwd.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Password must be at least 6 characters.')),
      );
      return;
    }
    setState(() => _updatingPassword = true);
    try {
      await widget.storage.updateOwnerPassword(nextPwd);
      _newPasswordCtrl.clear();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppTheme.eligibleGreen,
          content: Text(
            widget.storage.isFirebaseConnected
                ? 'Owner Firebase Auth password updated successfully!'
                : 'Owner password updated successfully!',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not update password: $e')),
      );
    } finally {
      if (mounted) setState(() => _updatingPassword = false);
    }
  }

  Future<void> _shareApk() async {
    setState(() => _sharingApk = true);
    try {
      await widget.storage.setApkDownloadUrl(_apkUrlCtrl.text);
      final result = await ApkShareService.instance.shareApkOnWhatsApp(
        downloadUrl: widget.storage.apkDownloadUrl,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result)),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not share APK: $e')),
      );
    } finally {
      if (mounted) setState(() => _sharingApk = false);
    }
  }

  Future<void> _showJobEditor({JobItem? existing}) async {
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final deptCtrl = TextEditingController(text: existing?.department ?? '');
    final cityCtrl = TextEditingController(text: existing?.city ?? 'Kohlu');
    final domicileCtrl =
        TextEditingController(text: existing?.domicile ?? 'Kohlu');
    final eduCtrl = TextEditingController(text: existing?.education ?? 'DA');
    final scaleCtrl = TextEditingController(text: existing?.scale ?? 'BPS-11');
    final feeCtrl =
        TextEditingController(text: (existing?.feeAmount ?? 0).toString());
    final vacanciesCtrl =
        TextEditingController(text: (existing?.vacancies ?? 1).toString());
    final descCtrl = TextEditingController(text: existing?.description ?? '');
    DateTime lastDate =
        existing?.lastDate ?? DateTime.now().add(const Duration(days: 10));

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                16,
                16,
                16,
                MediaQuery.of(ctx).viewInsets.bottom + 18,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      existing == null ? 'Add New Job' : 'Edit Job',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: titleCtrl,
                      decoration: const InputDecoration(labelText: 'Job Title'),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: deptCtrl,
                      decoration:
                          const InputDecoration(labelText: 'Department'),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: cityCtrl,
                            decoration:
                                const InputDecoration(labelText: 'City'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: domicileCtrl,
                            decoration:
                                const InputDecoration(labelText: 'Domicile'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: eduCtrl,
                            decoration:
                                const InputDecoration(labelText: 'Education'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: scaleCtrl,
                            decoration:
                                const InputDecoration(labelText: 'Scale'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: feeCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Fee (PKR)',
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: vacanciesCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Vacancies',
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: () async {
                        final picked = await showDatePicker(
                          context: ctx,
                          initialDate: lastDate,
                          firstDate:
                              DateTime.now().subtract(const Duration(days: 30)),
                          lastDate:
                              DateTime.now().add(const Duration(days: 365)),
                        );
                        if (picked != null) {
                          setModalState(() => lastDate = picked);
                        }
                      },
                      icon: const Icon(Icons.calendar_today_outlined),
                      label: Text(
                        'Last Date: ${DateFormat('dd MMM yyyy').format(lastDate)}',
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: descCtrl,
                      maxLines: 3,
                      decoration:
                          const InputDecoration(labelText: 'Description'),
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () async {
                          if (titleCtrl.text.trim().isEmpty ||
                              deptCtrl.text.trim().isEmpty) {
                            return;
                          }
                          final job = JobItem(
                            id: existing?.id ??
                                'job_${DateTime.now().millisecondsSinceEpoch}',
                            title: titleCtrl.text.trim(),
                            department: deptCtrl.text.trim(),
                            city: cityCtrl.text.trim(),
                            domicile: domicileCtrl.text.trim(),
                            education: eduCtrl.text.trim(),
                            lastDate: lastDate,
                            vacancies:
                                int.tryParse(vacanciesCtrl.text.trim()) ?? 1,
                            scale: scaleCtrl.text.trim(),
                            feeAmount: int.tryParse(feeCtrl.text.trim()) ?? 0,
                            description: descCtrl.text.trim(),
                            createdAt: existing?.createdAt ?? DateTime.now(),
                          );
                          await widget.storage.addOrUpdateJob(job);
                          if (ctx.mounted) Navigator.pop(ctx);
                        },
                        icon: const Icon(Icons.cloud_upload_outlined),
                        label: Text(
                          existing == null
                              ? 'Publish Job to Firestore'
                              : 'Save Job Changes',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _showScholarshipEditor({ScholarshipItem? existing}) async {
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final orgCtrl = TextEditingController(text: existing?.organization ?? '');
    final stipendCtrl = TextEditingController(
      text: existing?.stipendAmount ?? 'Full Tuition + Monthly Stipend',
    );
    final minAgeCtrl =
        TextEditingController(text: (existing?.minAge ?? 12).toString());
    final maxAgeCtrl =
        TextEditingController(text: (existing?.maxAge ?? 30).toString());
    final urlCtrl = TextEditingController(
      text: existing?.applyUrl ?? 'https://www.balochistan.gov.pk/',
    );
    final descCtrl = TextEditingController(text: existing?.description ?? '');

    String domicileScope = existing?.domicileScope ?? 'Kohlu';
    String type = existing?.type ?? 'Scholarship';
    String requiredEducation = existing?.requiredEducation ?? 'Matric';
    if (!AppConstants.educationLevels.contains(requiredEducation)) {
      requiredEducation = 'Matric';
    }
    DateTime lastDate =
        existing?.lastDate ?? DateTime.now().add(const Duration(days: 20));

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                16,
                16,
                16,
                MediaQuery.of(ctx).viewInsets.bottom + 18,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      existing == null
                          ? 'Add Scholarship / Free School'
                          : 'Edit Scholarship / Free School',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: titleCtrl,
                      decoration: const InputDecoration(labelText: 'Title'),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: orgCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Organization / School',
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            initialValue: domicileScope,
                            decoration: const InputDecoration(
                              labelText: 'Domicile Scope',
                            ),
                            items: AppConstants.scholarshipDomicileScopes
                                .map(
                                  (scope) => DropdownMenuItem(
                                    value: scope,
                                    child: Text(scope),
                                  ),
                                )
                                .toList(),
                            onChanged: (v) {
                              if (v != null) {
                                setModalState(() => domicileScope = v);
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            initialValue: type,
                            decoration:
                                const InputDecoration(labelText: 'Type'),
                            items: AppConstants.scholarshipTypes
                                .map(
                                  (item) => DropdownMenuItem(
                                    value: item,
                                    child: Text(item),
                                  ),
                                )
                                .toList(),
                            onChanged: (v) {
                              if (v != null) setModalState(() => type = v);
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      initialValue: requiredEducation,
                      decoration: const InputDecoration(
                        labelText: 'Required Education',
                      ),
                      items: AppConstants.educationLevels
                          .map(
                            (edu) => DropdownMenuItem(
                              value: edu,
                              child: Text(edu),
                            ),
                          )
                          .toList(),
                      onChanged: (v) {
                        if (v != null) {
                          setModalState(() => requiredEducation = v);
                        }
                      },
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: minAgeCtrl,
                            keyboardType: TextInputType.number,
                            decoration:
                                const InputDecoration(labelText: 'Min Age'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: maxAgeCtrl,
                            keyboardType: TextInputType.number,
                            decoration:
                                const InputDecoration(labelText: 'Max Age'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: stipendCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Stipend / Benefit Amount',
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: urlCtrl,
                      decoration:
                          const InputDecoration(labelText: 'Apply URL'),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: () async {
                        final picked = await showDatePicker(
                          context: ctx,
                          initialDate: lastDate,
                          firstDate:
                              DateTime.now().subtract(const Duration(days: 30)),
                          lastDate:
                              DateTime.now().add(const Duration(days: 365)),
                        );
                        if (picked != null) {
                          setModalState(() => lastDate = picked);
                        }
                      },
                      icon: const Icon(Icons.calendar_today_outlined),
                      label: Text(
                        'Last Date: ${DateFormat('dd MMM yyyy').format(lastDate)}',
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: descCtrl,
                      maxLines: 3,
                      decoration:
                          const InputDecoration(labelText: 'Description'),
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () async {
                          if (titleCtrl.text.trim().isEmpty ||
                              orgCtrl.text.trim().isEmpty) {
                            return;
                          }
                          final item = ScholarshipItem(
                            id: existing?.id ??
                                'sch_${DateTime.now().millisecondsSinceEpoch}',
                            title: titleCtrl.text.trim(),
                            organization: orgCtrl.text.trim(),
                            domicileScope: domicileScope,
                            type: type,
                            requiredEducation: requiredEducation,
                            minAge: int.tryParse(minAgeCtrl.text.trim()) ?? 10,
                            maxAge: int.tryParse(maxAgeCtrl.text.trim()) ?? 35,
                            stipendAmount: stipendCtrl.text.trim(),
                            lastDate: lastDate,
                            applyUrl: urlCtrl.text.trim(),
                            description: descCtrl.text.trim(),
                            createdAt: existing?.createdAt ?? DateTime.now(),
                          );
                          await widget.storage.addOrUpdateScholarship(item);
                          if (ctx.mounted) Navigator.pop(ctx);
                        },
                        icon: const Icon(Icons.cloud_upload_outlined),
                        label: Text(
                          existing == null
                              ? 'Publish to Firestore & Alert Users'
                              : 'Save Changes',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  /// FIX BUG 1: Hide FAB completely when Settings tab (index 2) is active.
  /// Show contextual Add Job / Add Scholarship FAB on tabs 0 and 1.
  Widget? _buildContextualFab() {
    if (_tabController.index == 0) {
      return FloatingActionButton.extended(
        onPressed: () => _showJobEditor(),
        icon: const Icon(Icons.add),
        label: const Text('Add Job'),
      );
    }
    if (_tabController.index == 1) {
      return FloatingActionButton.extended(
        onPressed: () => _showScholarshipEditor(),
        icon: const Icon(Icons.add),
        label: const Text('Add Scholarship'),
      );
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.storage,
      builder: (context, _) {
        return Scaffold(
          appBar: AppBar(
            title: const Text('Owner Portion'),
            actions: [
              if (widget.storage.isOwnerSignedIn)
                IconButton(
                  tooltip: 'Sign out',
                  icon: const Icon(Icons.logout),
                  onPressed: () async {
                    await widget.storage.signOutOwner();
                    if (context.mounted) Navigator.pop(context);
                  },
                ),
            ],
            bottom: TabBar(
              controller: _tabController,
              tabs: const [
                Tab(icon: Icon(Icons.list_alt), text: 'All Jobs'),
                Tab(icon: Icon(Icons.school), text: 'Scholarships'),
                Tab(icon: Icon(Icons.settings), text: 'Settings'),
              ],
            ),
          ),
          floatingActionButton: _buildContextualFab(),
          body: TabBarView(
            controller: _tabController,
            children: [
              _buildJobsTab(),
              _buildScholarshipsTab(),
              _buildSettingsTab(),
            ],
          ),
          // FIX BUG 2: Wrap bottom button inside SafeArea so Android nav bar never overlaps it!
          bottomNavigationBar: SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: AppTheme.cardBorder)),
              ),
              child: SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton.icon(
                  onPressed: _sharingApk ? null : _shareApk,
                  icon: _sharingApk
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.share),
                  label: const Text('Share App APK on WhatsApp'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.whatsappGreen,
                    foregroundColor: Colors.white,
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildJobsTab() {
    final jobs = widget.storage.allJobsUnfiltered;
    return ListView.separated(
      // Extra bottom padding ensures FAB never hides the last card's buttons
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
      itemCount: jobs.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final job = jobs[index];
        return Card(
          child: ListTile(
            title: Text(
              job.title,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            subtitle: Text(
              '${job.department}\n'
              'Domicile: ${job.domicile} • ${job.isKohluDomicile ? 'Visible to Kohlu Users' : 'Hidden by Filter'}',
            ),
            isThreeLine: true,
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: 'Edit job',
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: () => _showJobEditor(existing: job),
                ),
                IconButton(
                  tooltip: 'Delete job',
                  icon: const Icon(
                    Icons.delete_outline,
                    color: AppTheme.dangerRed,
                  ),
                  onPressed: () => widget.storage.deleteJob(job.id),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildScholarshipsTab() {
    final items = widget.storage.allScholarshipsUnfiltered;
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
      itemCount: items.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final item = items[index];
        return Card(
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: AppTheme.primaryNavy.withValues(alpha: 0.1),
              child: Icon(
                item.isFreeSchoolOrCollege
                    ? Icons.apartment
                    : Icons.card_membership,
                color: AppTheme.primaryNavy,
              ),
            ),
            title: Text(
              item.title,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            subtitle: Text(
              '${item.type} • ${item.domicileScope}\n'
              '${item.requiredEducation} • Age ${item.minAge}-${item.maxAge} • ${item.stipendAmount}',
            ),
            isThreeLine: true,
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: 'Edit scholarship',
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: () => _showScholarshipEditor(existing: item),
                ),
                IconButton(
                  tooltip: 'Delete scholarship',
                  icon: const Icon(
                    Icons.delete_outline,
                    color: AppTheme.dangerRed,
                  ),
                  onPressed: () => widget.storage.deleteScholarship(item.id),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildSettingsTab() {
    return ListView(
      // Extra bottom padding guarantees clear scrolling space on all screen sizes
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Live Sync Status',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Icon(
                      widget.storage.isFirebaseConnected ||
                              widget.storage.hasLiveFeedSynced
                          ? Icons.cloud_done
                          : Icons.sync,
                      color: widget.storage.isFirebaseConnected ||
                              widget.storage.hasLiveFeedSynced
                          ? AppTheme.eligibleGreen
                          : AppTheme.primaryNavy,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        widget.storage.isFirebaseConnected
                            ? 'Connected to Cloud Firestore, Storage & Auth'
                            : (widget.storage.hasLiveFeedSynced
                                ? 'Connected to GitHub Live Feed (Jobs & Scholarships auto-sync)'
                                : 'GitHub Live Feed Ready (Tap Sync Now to check updates)'),
                        style: const TextStyle(fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Card(
          child: SwitchListTile(
            title: const Text(
              'Voice Alert Language',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
            subtitle: const Text(
              'Speak alerts aloud in clear English for jobs & scholarships.',
            ),
            value: widget.storage.voiceEnabled,
            activeThumbColor: AppTheme.primaryNavy,
            onChanged: widget.storage.setVoiceEnabled,
          ),
        ),
        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Test Alert & Voice',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _sendTestAlert,
                    icon: const Icon(Icons.volume_up),
                    label: const Text('Send Test Notification + Voice'),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Automatic Online Jobs & Scholarships Feed',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Auto-syncs live from your GitHub feed.json every time users open the app.',
                  style: TextStyle(color: AppTheme.textMuted, fontSize: 12),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _feedUrlCtrl,
                  decoration: const InputDecoration(
                    hintText: AppConstants.defaultFeedUrl,
                    prefixIcon: Icon(Icons.link),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _syncingFeed ? null : _syncFeed,
                    icon: const Icon(Icons.sync),
                    label: Text(
                      _syncingFeed ? 'Syncing...' : 'Save URL & Sync Now',
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      await Clipboard.setData(
                        ClipboardData(text: widget.storage.exportFeedJson()),
                      );
                      if (!mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          backgroundColor: AppTheme.eligibleGreen,
                          content: Text(
                            'Copied feed.json! Paste it into GitHub main/feed.json to update all users.',
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.copy_all_outlined),
                    label: const Text('Copy Live feed.json for GitHub'),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Direct APK Download Link (WhatsApp Fix)',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Already set to your live GitHub APK URL so WhatsApp downloads always finish on Android.',
                  style: TextStyle(color: AppTheme.textMuted, fontSize: 12),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _apkUrlCtrl,
                  decoration: const InputDecoration(
                    hintText: 'https://.../rizi-job-locator.apk',
                    prefixIcon: Icon(Icons.download_outlined),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      await widget.storage.setApkDownloadUrl(_apkUrlCtrl.text);
                      if (!mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('APK download link saved.')),
                      );
                    },
                    icon: const Icon(Icons.save_outlined),
                    label: const Text('Save APK Link'),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.storage.isFirebaseConnected
                      ? 'Change Owner Password (Firebase Auth)'
                      : 'Change Owner Password',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _newPasswordCtrl,
                  obscureText: true,
                  decoration: const InputDecoration(
                    hintText: 'New Password (min 6 chars)',
                    prefixIcon: Icon(Icons.password),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: _updatingPassword ? null : _updatePassword,
                    child: Text(
                      _updatingPassword ? 'Updating...' : 'Update Password',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
