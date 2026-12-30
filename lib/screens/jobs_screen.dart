import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import '../core/app_theme.dart';
import '../models/job_item.dart';
import '../services/storage_service.dart';
import 'one_click_apply_screen.dart';

class JobsScreen extends StatelessWidget {
  final StorageService storage;

  const JobsScreen({super.key, required this.storage});

  @override
  Widget build(BuildContext context) {
    final jobs = storage.kohluJobs;
    final blocked = storage.filteredOutCount;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      children: [
        _StatusBanner(
          isFirebaseConnected: storage.isFirebaseConnected,
          hasLiveFeedSync: storage.hasLiveFeedSynced,
          blockedCount: blocked,
          jobCount: jobs.length,
        ),
        const SizedBox(height: 14),
        if (jobs.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Column(
                children: [
                  Icon(Icons.work_outline, size: 42, color: AppTheme.textMuted),
                  SizedBox(height: 10),
                  Text(
                    'No Kohlu domicile jobs found yet.',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'New jobs posted by the Owner appear here automatically.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppTheme.textMuted),
                  ),
                ],
              ),
            ),
          )
        else
          ...jobs.map(
            (job) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _JobCard(job: job, storage: storage),
            ),
          ),
      ],
    );
  }
}

class _StatusBanner extends StatelessWidget {
  final bool isFirebaseConnected;
  final bool hasLiveFeedSync;
  final int blockedCount;
  final int jobCount;

  const _StatusBanner({
    required this.isFirebaseConnected,
    required this.hasLiveFeedSync,
    required this.blockedCount,
    required this.jobCount,
  });

  @override
  Widget build(BuildContext context) {
    final syncLabel = isFirebaseConnected
        ? 'Live Firestore Sync'
        : (hasLiveFeedSync ? 'Live GitHub Feed Sync' : 'Cached Mode (Auto-Sync Ready)');

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.primaryNavy,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.verified_user,
              color: AppTheme.accentGold,
              size: 24,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Strict Kohlu Filter Active ($jobCount jobs)',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '$blockedCount non-Kohlu jobs blocked • $syncLabel',
                  style: const TextStyle(
                    color: Color(0xFFD6E3EE),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _JobCard extends StatelessWidget {
  final JobItem job;
  final StorageService storage;

  const _JobCard({required this.job, required this.storage});

  @override
  Widget build(BuildContext context) {
    final isSaved = storage.isSaved(job.id);
    final isApplied = storage.isApplied(job.id);
    final status = storage.getApplyStatus(job);
    final formattedDate = DateFormat('dd MMM yyyy').format(job.lastDate);

    Color statusBg = const Color(0xFFE8F0F7);
    Color statusFg = AppTheme.primaryNavy;
    if (isApplied) {
      statusBg = AppTheme.eligibleGreenBg;
      statusFg = AppTheme.eligibleGreen;
    } else if (job.isExpired) {
      statusBg = const Color(0xFFFDECEC);
      statusFg = AppTheme.dangerRed;
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        job.title,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.inkBlack,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        job.department,
                        style: const TextStyle(
                          color: AppTheme.textMuted,
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => storage.toggleSaved(job.id),
                  tooltip: isSaved ? 'Remove bookmark' : 'Save job',
                  icon: Icon(
                    isSaved ? Icons.bookmark : Icons.bookmark_border,
                    color: isSaved ? AppTheme.accentGold : AppTheme.textMuted,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _InfoChip(
                  icon: Icons.location_on_outlined,
                  label: job.domicile,
                ),
                _InfoChip(
                  icon: Icons.school_outlined,
                  label: job.education,
                ),
                if (job.scale.isNotEmpty)
                  _InfoChip(icon: Icons.badge_outlined, label: job.scale),
                _InfoChip(
                  icon: Icons.payments_outlined,
                  label:
                      job.feeAmount <= 0 ? 'Free' : 'PKR ${job.feeAmount}',
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: statusBg,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    status,
                    style: TextStyle(
                      color: statusFg,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
            if (job.description.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                job.description,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppTheme.inkBlack,
                  fontSize: 13,
                  height: 1.35,
                ),
              ),
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Text(
                    job.isExpired
                        ? 'Closed: $formattedDate'
                        : 'Last Date: $formattedDate (${job.daysRemaining}d left)',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: job.isExpired
                          ? AppTheme.dangerRed
                          : AppTheme.textMuted,
                    ),
                  ),
                ),
                ElevatedButton.icon(
                  onPressed: job.isExpired
                      ? null
                      : () {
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
                  icon: Icon(
                    isApplied ? Icons.check_circle_outline : Icons.flash_on,
                    size: 18,
                  ),
                  label: Text(isApplied ? 'View / Re-apply' : 'One-Click Apply'),
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(0, 42),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    backgroundColor: isApplied
                        ? AppTheme.eligibleGreen
                        : AppTheme.primaryNavy,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _InfoChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: AppTheme.surfaceBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.cardBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppTheme.primaryNavy),
          const SizedBox(width: 4),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppTheme.inkBlack,
            ),
          ),
        ],
      ),
    );
  }
}
