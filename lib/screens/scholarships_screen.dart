import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/app_theme.dart';
import '../models/scholarship_item.dart';
import '../services/storage_service.dart';

class ScholarshipsScreen extends StatefulWidget {
  final StorageService storage;
  final VoidCallback onOpenProfile;

  const ScholarshipsScreen({
    super.key,
    required this.storage,
    required this.onOpenProfile,
  });

  @override
  State<ScholarshipsScreen> createState() => _ScholarshipsScreenState();
}

class _ScholarshipsScreenState extends State<ScholarshipsScreen> {
  String _filter = 'All';

  @override
  Widget build(BuildContext context) {
    final profile = widget.storage.profile;
    final allItems = widget.storage.visibleScholarships;
    final eligibleCount = widget.storage.eligibleScholarshipCount;

    final filtered = allItems.where((item) {
      if (_filter == 'Eligible Only') return item.isEligibleFor(profile);
      if (_filter == 'Scholarships') return !item.isFreeSchoolOrCollege;
      if (_filter == 'Free Schools') return item.isFreeSchoolOrCollege;
      return true;
    }).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      children: [
        _EligibilitySummaryBanner(
          domicile: profile.domicile,
          education: profile.education,
          age: profile.ageInYears,
          eligibleCount: eligibleCount,
          totalCount: allItems.length,
          onEditProfile: widget.onOpenProfile,
        ),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: ['All', 'Eligible Only', 'Scholarships', 'Free Schools']
                .map(
                  (label) => Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(label),
                      selected: _filter == label,
                      selectedColor: AppTheme.primaryNavy,
                      labelStyle: TextStyle(
                        color: _filter == label
                            ? Colors.white
                            : AppTheme.inkBlack,
                        fontWeight: FontWeight.w600,
                      ),
                      onSelected: (_) => setState(() => _filter = label),
                    ),
                  ),
                )
                .toList(),
          ),
        ),
        const SizedBox(height: 12),
        if (filtered.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  const Icon(
                    Icons.school_outlined,
                    size: 42,
                    color: AppTheme.textMuted,
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'No matching scholarships or free schools',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Complete your Profile (domicile, education & Date of Birth) for automatic eligibility matching.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppTheme.textMuted),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: widget.onOpenProfile,
                    icon: const Icon(Icons.person_outline),
                    label: const Text('Update Profile'),
                  ),
                ],
              ),
            ),
          )
        else
          ...filtered.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _ScholarshipCard(
                item: item,
                storage: widget.storage,
                onOpenProfile: widget.onOpenProfile,
              ),
            ),
          ),
      ],
    );
  }
}

class _EligibilitySummaryBanner extends StatelessWidget {
  final String domicile;
  final String education;
  final int? age;
  final int eligibleCount;
  final int totalCount;
  final VoidCallback onEditProfile;

  const _EligibilitySummaryBanner({
    required this.domicile,
    required this.education,
    required this.age,
    required this.eligibleCount,
    required this.totalCount,
    required this.onEditProfile,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.primaryNavy,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.school, color: AppTheme.accentGold, size: 22),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Scholarships & Free Schools',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppTheme.eligibleGreen,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '$eligibleCount / $totalCount Eligible',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Auto-checking: Domicile ${domicile.isEmpty ? 'Not Set' : domicile} • '
            'Education ${education.isEmpty ? 'Not Set' : education} • '
            'Age ${age?.toString() ?? 'Add DOB'}',
            style: const TextStyle(color: Color(0xFFD6E3EE), fontSize: 12),
          ),
          if (age == null) ...[
            const SizedBox(height: 8),
            InkWell(
              onTap: onEditProfile,
              child: const Text(
                'Tap here to add your Date of Birth for accurate eligibility alerts →',
                style: TextStyle(
                  color: AppTheme.accentGold,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ScholarshipCard extends StatelessWidget {
  final ScholarshipItem item;
  final StorageService storage;
  final VoidCallback onOpenProfile;

  const _ScholarshipCard({
    required this.item,
    required this.storage,
    required this.onOpenProfile,
  });

  Future<void> _openApplyUrl(BuildContext context) async {
    final url = item.applyUrl.trim();
    if (url.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No external apply URL provided.')),
      );
      return;
    }
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not open $url')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final result = item.checkEligibility(storage.profile);
    final isSaved = storage.isScholarshipSaved(item.id);
    final formattedDate = DateFormat('dd MMM yyyy').format(item.lastDate);

    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: result.isEligible
              ? AppTheme.eligibleGreen
              : AppTheme.cardBorder,
          width: result.isEligible ? 1.8 : 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (result.isEligible)
              Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: AppTheme.eligibleGreenBg,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.check_circle,
                      color: AppTheme.eligibleGreen,
                      size: 16,
                    ),
                    SizedBox(width: 5),
                    Text(
                      'Eligible - Apply Now',
                      style: TextStyle(
                        color: AppTheme.eligibleGreen,
                        fontWeight: FontWeight.w800,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.title,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.inkBlack,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        item.organization,
                        style: const TextStyle(
                          color: AppTheme.textMuted,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => storage.toggleScholarshipSaved(item.id),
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
                _Tag(
                  label: item.type,
                  color: item.isFreeSchoolOrCollege
                      ? const Color(0xFF1D4ED8)
                      : AppTheme.primaryNavy,
                ),
                _Tag(label: item.domicileScope, color: const Color(0xFF475569)),
                _Tag(
                  label: 'Edu: ${item.requiredEducation}',
                  color: const Color(0xFF475569),
                ),
                _Tag(
                  label: 'Age: ${item.minAge}-${item.maxAge}',
                  color: const Color(0xFF475569),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: AppTheme.surfaceBg,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.card_giftcard,
                    size: 18,
                    color: AppTheme.accentGold,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      item.stipendAmount,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                        color: AppTheme.inkBlack,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              item.description,
              style: const TextStyle(
                color: AppTheme.inkBlack,
                fontSize: 13,
                height: 1.35,
              ),
            ),
            if (!result.isEligible && result.reasons.isNotEmpty) ...[
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF7ED),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFFDBA74)),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.info_outline,
                      size: 16,
                      color: Color(0xFFC2410C),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        result.reasons.join(' • '),
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF9A3412),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Text(
                    item.isExpired
                        ? 'Closed: $formattedDate'
                        : 'Last Date: $formattedDate',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: item.isExpired
                          ? AppTheme.dangerRed
                          : AppTheme.textMuted,
                    ),
                  ),
                ),
                if (item.applyUrl.isNotEmpty && !item.isExpired)
                  ElevatedButton.icon(
                    onPressed: () => _openApplyUrl(context),
                    icon: const Icon(Icons.open_in_new, size: 16),
                    label: Text(
                      result.isEligible ? 'Apply Now' : 'View Portal',
                    ),
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(0, 42),
                      backgroundColor: result.isEligible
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

class _Tag extends StatelessWidget {
  final String label;
  final Color color;

  const _Tag({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}
