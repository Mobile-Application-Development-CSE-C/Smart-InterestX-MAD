import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'database/database_helper.dart';

class NotificationService {
  static final FlutterLocalNotificationsPlugin notifications =
      FlutterLocalNotificationsPlugin();

  // INITIALIZE NOTIFICATIONS
  static Future<void> initialize() async {
    const AndroidInitializationSettings androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const InitializationSettings settings = InitializationSettings(
      android: androidSettings,
    );

    await notifications.initialize(settings: settings);
  }

  // REQUEST NOTIFICATION PERMISSION
  static Future<void> requestPermission() async {
    final android = notifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();

    await android?.requestNotificationsPermission();
  }

  // DISPLAY TEST NOTIFICATION

  static Future<void> showNotification({
    required String title,
    required String body,
    int? notificationId,
  }) async {
    const AndroidNotificationDetails androidDetails =
        AndroidNotificationDetails(
          'smart_interest_x_channel',
          'SmartInterestX Notifications',
          channelDescription: 'Notifications from all SmartInterestX modules',
          importance: Importance.max,
          priority: Priority.high,
        );

    const NotificationDetails details = NotificationDetails(
      android: androidDetails,
    );

    final int id =
        notificationId ??
        DateTime.now().millisecondsSinceEpoch.remainder(100000);

    await notifications.show(
      id: id,
      title: title,
      body: body,
      notificationDetails: details,
    );
  }

  static Future<void> checkLoanDueDates() async {
    final loans = await DatabaseHelper.instance.getLoans();

    final today = DateTime.now();
    final todayDate = DateTime(today.year, today.month, today.day);

    for (final loan in loans) {
      final dueDateValue = loan['due_date'];

      if (dueDateValue == null) continue;

      final dueDate = DateTime.tryParse(dueDateValue.toString());

      if (dueDate == null) continue;

      final dueDay = DateTime(dueDate.year, dueDate.month, dueDate.day);

      // Check whether the loan is fully paid.
      final loanId = loan['id'] as int;
      final outstanding = await DatabaseHelper.instance.getOutstandingBalance(
        loanId: loanId,
        totalLoanAmount: (loan['amount'] as num).toDouble(),
      );

      if (outstanding <= 0) continue;

      final daysRemaining = dueDay.difference(todayDate).inDays;

      String title;
      String message;

      if (daysRemaining == 2) {
        title = 'Loan Payment Reminder';
        message = 'Payment for ${loan['contact_name']} is due in 2 days.';
      } else if (daysRemaining == 1) {
        title = 'Loan Payment Reminder';
        message = 'Payment for ${loan['contact_name']} is due tomorrow.';
      } else if (daysRemaining == 0) {
        title = 'Loan Payment Due Today';
        message = 'Payment for ${loan['contact_name']} is due today.';
      } else if (daysRemaining < 0) {
        title = 'Overdue Loan Payment';
        message =
            'Payment for ${loan['contact_name']} is overdue. Please update the payment.';
      } else {
        continue;
      }

      final notificationKey =
          'loan_${loan['id']}_${todayDate.toIso8601String().split('T')[0]}';

      final alreadySent = await DatabaseHelper.instance.hasNotificationBeenSent(
        notificationKey,
      );

      if (!alreadySent) {
        await showNotification(
          title: title,
          body: message,
          notificationId: loanId,
        );

        await DatabaseHelper.instance.recordNotification(notificationKey);
      }
    }
  }
}
