import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'controllers/expense_controller.dart';
import 'controllers/notification_controller.dart';
import 'controllers/theme_controller.dart';
import 'screens/home/home_screen.dart';
import 'screens/lock/app_lock_screen.dart';
// import 'services/ad_service.dart';
import 'services/auth_service.dart';
import 'services/hive_service.dart';
import 'services/iap_service.dart';
import 'services/local_notification_service.dart';
import 'services/notification_service.dart';
import 'theme/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await EasyLocalization.ensureInitialized();
  await HiveService.init();
  await AuthService.init();
  await NotificationService.init();
  await LocalNotificationService.init();
  await IapService.init();
  // await AdService.init();
  runApp(
    EasyLocalization(
      supportedLocales: const [Locale('en'), Locale('km')],
      path: 'assets/translations',
      fallbackLocale: const Locale('en'),
      startLocale: const Locale('en'),
      child: const ExpenseTrackerApp(),
    ),
  );
}

class ExpenseTrackerApp extends StatelessWidget {
  const ExpenseTrackerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => ExpenseController()..loadExpenses(),
        ),
        ChangeNotifierProvider(
          create: (_) => NotificationController(),
        ),
        ChangeNotifierProvider(
          create: (_) => ThemeController(),
        ),
      ],
      child: Consumer<ThemeController>(
        builder: (context, themeCtrl, _) {
          return MaterialApp(
            title: 'app_title'.tr(),
            debugShowCheckedModeBanner: false,
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode:
                themeCtrl.isDarkMode ? ThemeMode.dark : ThemeMode.light,
            localizationsDelegates: context.localizationDelegates,
            supportedLocales: context.supportedLocales,
            locale: context.locale,
            home: const _AppRoot(),
          );
        },
      ),
    );
  }
}

/// Root widget that decides whether to show the lock screen or the home screen,
/// and triggers the weekly notification check after the first frame.
class _AppRoot extends StatefulWidget {
  const _AppRoot();

  @override
  State<_AppRoot> createState() => _AppRootState();
}

class _AppRootState extends State<_AppRoot> {
  bool _unlocked = false;
  bool isLockEnabled = false;

  @override
  void initState() {
    super.initState();
    if (!isLockEnabled) {
      _unlocked = true;
    }
    // Trigger weekly reminder after the first frame so the controller is ready
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkNotifications());
  }

  Future<void> _checkNotifications() async {
    final ctrl = context.read<NotificationController>();
    await NotificationService.maybePostWeeklyReminder(ctrl);

    // Example one-off welcome announcement (fires only on first ever launch)
    await NotificationService.maybePostAnnouncement(
      controller: ctrl,
      announcementId: 'welcome_v1',
      title: '👋 Welcome to Expense Tracker!',
      body:
          'Track your daily expenses, view analytics, export reports, and keep your budget on track. Tap here to explore!',
    );

    // Request OS-level notification permission, then schedule the weekly reminder
    await LocalNotificationService.requestPermissions();
    await LocalNotificationService.scheduleWeeklyReminder();
  }

  void _onUnlocked() => setState(() => _unlocked = true);

  @override
  Widget build(BuildContext context) {
    if (_unlocked) return const HomeScreen();
    return AppLockScreen(onUnlocked: _onUnlocked);
  }
}
