import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class FarmNotificationService {
  static final FarmNotificationService instance = FarmNotificationService._init();
  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();

  FarmNotificationService._init();

  Future<void> init() async {
    tz.initializeTimeZones();
    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: androidInit);
    await _plugin.initialize(initSettings);

    final androidPlugin = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    await androidPlugin?.requestNotificationsPermission();
  }

  Future<void> _scheduleAt8AM({
    required int id,
    required DateTime targetDate,
    required String title,
    required String body,
  }) async {
    final scheduled = DateTime(targetDate.year, targetDate.month, targetDate.day, 8, 0);
    if (scheduled.isBefore(DateTime.now())) return;

    final tzDate = tz.TZDateTime.from(scheduled, tz.local);
    const androidDetails = AndroidNotificationDetails(
      'friends_dairy_alerts',
      'Dairy Farm Reminders',
      channelDescription: 'Calving, Dry-off, PD check, Vaccination, Deworming & Milk Withdrawal Alerts',
      importance: Importance.high,
      priority: Priority.high,
    );

    await _plugin.zonedSchedule(
      id,
      title,
      body,
      tzDate,
      const NotificationDetails(android: androidDetails),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
    );
  }

  /// Schedules all breeding & calving milestones from an AI date
  Future<void> scheduleBreedingMilestones({
    required int baseId,
    required String tagId,
    required DateTime aiDate,
  }) async {
    final heatCheck = aiDate.add(const Duration(days: 21));
    final pdCheck = aiDate.add(const Duration(days: 60));
    final dryOff = aiDate.add(const Duration(days: 220));
    final calving = aiDate.add(const Duration(days: 280));

    await _scheduleAt8AM(
      id: baseId * 10 + 1,
      targetDate: heatCheck,
      title: '21-Day Heat Check: Cow $tagId',
      body: 'Observe Cow $tagId today for return-to-heat signs post-AI.',
    );
    await _scheduleAt8AM(
      id: baseId * 10 + 2,
      targetDate: pdCheck,
      title: '60-Day PD Check Due: Cow $tagId',
      body: 'Schedule Pregnancy Diagnosis (PD) check for Cow $tagId today.',
    );
    await _scheduleAt8AM(
      id: baseId * 10 + 3,
      targetDate: dryOff.subtract(const Duration(days: 3)),
      title: 'Upcoming Dry-Off (3 Days): Cow $tagId',
      body: 'Begin dry-off protocol for pregnant Cow $tagId on ${dryOff.toIso8601String().substring(0, 10)}.',
    );
    await _scheduleAt8AM(
      id: baseId * 10 + 4,
      targetDate: calving.subtract(const Duration(days: 7)),
      title: 'Calving Alert (7 Days): Cow $tagId',
      body: 'Move Cow $tagId to maternity pen and prepare calving kit.',
    );
    await _scheduleAt8AM(
      id: baseId * 10 + 5,
      targetDate: calving.subtract(const Duration(days: 1)),
      title: 'Calving Due Tomorrow: Cow $tagId',
      body: 'Expected calving date for Cow $tagId is tomorrow!',
    );
  }

  /// Schedules vaccination or deworming reminders (7 days before and 1 day before)
  Future<void> scheduleHealthDueReminder({
    required int baseId,
    required String type,
    required String productName,
    required String target,
    required DateTime dueDate,
  }) async {
    await _scheduleAt8AM(
      id: 50000 + baseId * 10 + 1,
      targetDate: dueDate.subtract(const Duration(days: 7)),
      title: '$type Due in 7 Days ($target)',
      body: 'Arrange $productName stock for $target (Due: ${dueDate.toIso8601String().substring(0, 10)}).',
    );
    await _scheduleAt8AM(
      id: 50000 + baseId * 10 + 2,
      targetDate: dueDate.subtract(const Duration(days: 1)),
      title: '$type Due Tomorrow ($target)',
      body: 'Administer $productName to $target tomorrow.',
    );
  }

  /// Schedules an alert when a cow's milk is safe to sell again after antibiotic withdrawal
  Future<void> scheduleWithdrawalClearReminder({
    required int baseId,
    required String tagId,
    required String medicineName,
    required DateTime safeMilkDate,
  }) async {
    await _scheduleAt8AM(
      id: 80000 + baseId,
      targetDate: safeMilkDate,
      title: 'Milk Withdrawal Ended: Cow $tagId',
      body: 'Withdrawal period for $medicineName is complete. Cow $tagId milk is safe to sell today.',
    );
  }

  Future<void> showInstantTestNotification() async {
    const androidDetails = AndroidNotificationDetails(
      'friends_dairy_alerts',
      'Dairy Farm Reminders',
      importance: Importance.high,
      priority: Priority.high,
    );
    await _plugin.show(
      99999,
      'Friends Modern Dairy Alerts Active',
      'Offline reminders are enabled for Calving, Dry-Off, PD Checks, Vaccines & Milk Withdrawals.',
      const NotificationDetails(android: androidDetails),
    );
  }
}
