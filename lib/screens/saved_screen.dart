import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import '../core/app_theme.dart';
import '../services/storage_service.dart';
import 'one_click_apply_screen.dart';

class SavedScreen extends StatelessWidget {
  final StorageService storage;

  const SavedScreen({super.key, required this.storage});

  @override
  Widget build(BuildContext context) {
    final savedJobs = storage.savedKohluJobs;
    final savedScholarships = storage.savedScholarships;
    final applications = storage.applications;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      children: [
        const Text(
          'Submitted Applications',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        if (applications.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'No submitted applications yet.',
                style: TextStyle(color: AppTheme.textMuted),
              ),
            ),
          )
        else
          ...applications.map(
            (app) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Card(
                child: ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: AppTheme.eligibleGreenBg,
                    child: Icon(
                      Icons.check_circle,
                      color: AppTheme.eligibleGreen,
                    ),
                  ),
                  title: Text(
                    app.jobTitle,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    '${app.department}\n'
                    'Applied: ${DateFormat('dd MMM yyyy').format(app.appliedAt)} • '
                    '${app.syncedToCloud ? 'Cloud Synced' : 'Saved Locally'}',
                  ),
                  isThreeLine: true,
                ),
              ),
            ),
          ),
        const SizedBox(height: 16),
        const Text(
          'Saved Kohlu Jobs',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        if (savedJobs.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Tap the bookmark icon on any Kohlu job to save it here.',
                style: TextStyle(color: AppTheme.textMuted),
              ),
            ),
          )
        else
          ...savedJobs.map(
            (job) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Card(
                child: ListTile(
                  title: Text(
                    job.title,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    '${job.department} • Last Date: ${DateFormat('dd MMM').format(job.lastDate)}',
                  ),
                  trailing: ElevatedButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) => OneClickApplyScreen(
                            job: job,
                            storage: storage,
                          ),
                        ),
                      );
                    },
                    child: const Text('Apply'),
                  ),
                ),
              ),
            ),
          ),
        const SizedBox(height: 16),
        const Text(
          'Saved Scholarships & Free Schools',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        if (savedScholarships.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Tap the bookmark icon on any scholarship to save it here.',
                style: TextStyle(color: AppTheme.textMuted),
              ),
            ),
          )
        else
          ...savedScholarships.map(
            (sch) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Card(
                child: ListTile(
                  leading: const Icon(
                    Icons.school,
                    color: AppTheme.primaryNavy,
                  ),
                  title: Text(
                    sch.title,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    '${sch.organization} • ${sch.domicileScope} • ${sch.stipendAmount}',
                  ),
                  trailing: IconButton(
                    icon: const Icon(
                      Icons.bookmark,
                      color: AppTheme.accentGold,
                    ),
                    onPressed: () => storage.toggleScholarshipSaved(sch.id),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
