import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;
import '../models/job_item.dart';
import '../models/scholarship_item.dart';

class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  final FlutterTts _tts = FlutterTts();

  bool _initialized = false;

  static const String _jobsChannelId = 'rizi_kohlu_jobs_channel';
  static const String _jobsChannelName = 'Kohlu Jobs Alerts';
  static const String _scholarshipsChannelId = 'rizi_kohlu_scholarships_channel';
  static const String _scholarshipsChannelName =
      'Scholarships & Free Schools Alerts';

  Future<void> init() async {
    if (_initialized) return;

    try {
      tz_data.initializeTimeZones();
    } catch (e) {
      debugPrint('Timezone init warning: $e');
    }

    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: androidSettings);

    try {
      await _plugin.initialize(settings: initSettings);
      final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      await androidPlugin?.requestNotificationsPermission();
    } catch (e) {
      debugPrint('Local notifications init error: $e');
    }

    try {
      await _tts.setLanguage('en-US');
      await _tts.setSpeechRate(0.46);
      await _tts.setVolume(1.0);
      await _tts.setPitch(1.0);
    } catch (e) {
      debugPrint('TTS init error: $e');
    }

    _initialized = true;
  }

  Future<void> speak(String message) async {
    try {
      await _tts.stop();
      await _tts.speak(message);
    } catch (e) {
      debugPrint('Voice alert error: $e');
    }
  }

  Future<void> showNewKohluJobAlert(
    JobItem job, {
    bool withVoice = true,
  }) async {
    final id = job.id.hashCode.abs() % 100000;
    final title = 'New Kohlu Job: ${job.title}';
    final body =
        '${job.department} • ${job.education} • Last Date: ${_formatDate(job.lastDate)}';

    try {
      await _plugin.show(
        id: id,
        title: title,
        body: body,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            _jobsChannelId,
            _jobsChannelName,
            importance: Importance.max,
            priority: Priority.high,
            playSound: true,
          ),
        ),
        payload: 'job:${job.id}',
      );
    } catch (e) {
      debugPrint('Failed to show job notification: $e');
    }

    if (withVoice) {
      await speak(
        'New Kohlu government job posted: ${job.title} at ${job.department}.',
      );
    }
  }

  /// Automatically triggered when a new eligible scholarship or free school
  /// matching Kohlu or All Balochistan is added/synced.
  Future<void> showEligibleScholarshipAlert(
    ScholarshipItem item, {
    bool withVoice = true,
  }) async {
    final id = 200000 + (item.id.hashCode.abs() % 100000);
    final label =
        item.isFreeSchoolOrCollege ? 'Free School/College' : 'Scholarship';
    final title = 'Eligible $label: ${item.title}';
    final body =
        '${item.organization} (${item.domicileScope}) • ${item.stipendAmount} • Apply before ${_formatDate(item.lastDate)}';

    try {
      await _plugin.show(
        id: id,
        title: title,
        body: body,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            _scholarshipsChannelId,
            _scholarshipsChannelName,
            importance: Importance.max,
            priority: Priority.high,
            playSound: true,
          ),
        ),
        payload: 'scholarship:${item.id}',
      );
    } catch (e) {
      debugPrint('Failed to show scholarship notification: $e');
    }

    if (withVoice) {
      await speak(
        'Good news! You are eligible for a new $label: ${item.title} by ${item.organization} for ${item.domicileScope}. Tap to apply now.',
      );
    }
  }

  Future<void> showTestAlert({bool withVoice = true}) async {
    try {
      await _plugin.show(
        id: 999001,
        title: 'Test Alert — Rizi Job Locator',
        body: 'Notifications and Voice Alerts are working properly.',
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            _jobsChannelId,
            _jobsChannelName,
            importance: Importance.max,
            priority: Priority.high,
            playSound: true,
          ),
        ),
      );
    } catch (e) {
      debugPrint('Test notification error: $e');
    }

    if (withVoice) {
      await speak(
        'Test alert successful. Kohlu jobs and scholarship voice notifications are active.',
      );
    }
  }

  Future<void> scheduleLastDateReminders(
    JobItem job, {
    required bool isApplied,
  }) async {
    await cancelRemindersForJob(job.id);
    if (isApplied || job.isExpired || !job.isKohluDomicile) return;

    await _scheduleReminderForDaysBefore(job, daysBefore: 3);
    await _scheduleReminderForDaysBefore(job, daysBefore: 1);
  }

  Future<void> _scheduleReminderForDaysBefore(
    JobItem job, {
    required int daysBefore,
  }) async {
    final targetDate = DateTime(
      job.lastDate.year,
      job.lastDate.month,
      job.lastDate.day,
      9,
      0,
    ).subtract(Duration(days: daysBefore));

    if (targetDate.isBefore(DateTime.now())) return;

    final notifId = _reminderId(job.id, daysBefore);
    try {
      await _plugin.zonedSchedule(
        id: notifId,
        title: daysBefore == 1
            ? 'Last Day Tomorrow: ${job.title}'
            : '$daysBefore Days Left: ${job.title}',
        body:
            'Apply before ${_formatDate(job.lastDate)} at ${job.department}.',
        scheduledDate: tz.TZDateTime.from(targetDate, tz.local),
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            _jobsChannelId,
            _jobsChannelName,
            importance: Importance.high,
            priority: Priority.high,
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        payload: 'job:${job.id}',
      );
    } catch (e) {
      debugPrint('Schedule reminder error: $e');
    }
  }

  Future<void> cancelRemindersForJob(String jobId) async {
    try {
      await _plugin.cancel(id: _reminderId(jobId, 3));
      await _plugin.cancel(id: _reminderId(jobId, 1));
    } catch (e) {
      debugPrint('Cancel reminder error: $e');
    }
  }

  int _reminderId(String jobId, int daysBefore) =>
      100000 + ((jobId.hashCode.abs() % 40000) * 2) + (daysBefore == 1 ? 1 : 0);

  String _formatDate(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
}
