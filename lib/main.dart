import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'app_scope.dart';
import 'data/store.dart';
import 'data/reminders.dart';
import 'design.dart';
import 'onboarding.dart';
import 'security.dart';
import 'screens/courses.dart';
import 'screens/home.dart';
import 'screens/agenda_views.dart';
import 'screens/items.dart';
import 'screens/calendar.dart';
import 'screens/profile.dart';
import 'screens/timetable.dart';

void main() => runApp(const CampusLife());

class CampusLife extends StatefulWidget {
  const CampusLife({this.storage, this.clock, super.key});
  final CampusStorage? storage;
  final DateTime Function()? clock;

  @override
  State<CampusLife> createState() => _CampusLifeState();
}

class _CampusLifeState extends State<CampusLife> {
  CampusStore? store;
  bool failed = false;
  final navigation = GlobalKey<NavigatorState>();
  AppLifecycleListener? lifecycle;
  Timer? deadlineTimer;
  LockStatus lock = const LockStatus();
  bool locked = false;
  DateTime? backgroundedAt;
  String? queuedReminder;

  bool get native => widget.storage == null;

  @override
  void initState() {
    super.initState();
    if (native) {
      lifecycle = AppLifecycleListener(
        onPause: () {
          backgroundedAt = DateTime.now();
          deadlineTimer?.cancel();
        },
        onResume: onForeground,
      );
      campusPlatform.setMethodCallHandler((call) async {
        if (call.method == 'reminderTapped') await openReminder();
      });
    }
    load();
  }

  Future<void> load() async {
    try {
      final storage = widget.storage ?? await FileCampusStorage.open();
      final next = CampusStore(storage, clock: widget.clock);
      await next.load();
      final loadedLock = native ? await LockStatus.read() : const LockStatus();
      if (!mounted) {
        next.dispose();
        return;
      }
      if (widget.storage == null) {
        await Future<void>.delayed(const Duration(milliseconds: 450));
      }
      if (!mounted) {
        next.dispose();
        return;
      }
      setState(() {
        store = next;
        lock = loadedLock;
        locked = loadedLock.enabled;
      });
      if (native) {
        next.addListener(refreshAlerts);
        startDeadlineClock();
        refreshAlerts();
        WidgetsBinding.instance.addPostFrameCallback((_) => openReminder());
      }
    } catch (_) {
      if (mounted) setState(() => failed = true);
    }
  }

  @override
  void dispose() {
    if (native) campusPlatform.setMethodCallHandler(null);
    lifecycle?.dispose();
    deadlineTimer?.cancel();
    store?.dispose();
    super.dispose();
  }

  void startDeadlineClock() {
    deadlineTimer?.cancel();
    if (store == null) return;
    store?.tickDeadlines();
    deadlineTimer = Timer.periodic(
      const Duration(minutes: 1),
      (_) => store?.tickDeadlines(),
    );
  }

  Future<void> onForeground() async {
    startDeadlineClock();
    refreshAlerts();
    final paused = backgroundedAt;
    backgroundedAt = null;
    if (store != null &&
        paused != null &&
        DateTime.now().difference(paused).inSeconds >= 30) {
      try {
        final current = await LockStatus.read();
        if (!mounted) return;
        setState(() {
          lock = current;
          locked = current.enabled;
        });
        if (locked) FocusManager.instance.primaryFocus?.unfocus();
      } catch (_) {
        if (mounted && lock.enabled) setState(() => locked = true);
      }
    }
    await openReminder();
  }

  Future<void> refreshAlerts() async {
    final current = store;
    if (current == null) return;
    try {
      await syncCampusReminders(current);
    } catch (error) {
      debugPrint('CampusLife could not update reminders: $error');
    }
  }

  Future<void> openReminder() async {
    final nav = navigation.currentState;
    if (!mounted ||
        locked ||
        nav == null ||
        store?.data.settings.onboarded != true) {
      return;
    }
    final destination =
        queuedReminder ??
        await campusPlatform.invokeMethod<String>('reminderTarget');
    if (destination == null || !mounted || !nav.mounted) return;
    if (locked) {
      queuedReminder = destination;
      return;
    }
    queuedReminder = null;
    final parts = destination.split(':');
    if (parts.length < 2) return;
    final id = int.tryParse(parts[1]);
    if (id == null) return;
    if (parts[0] == 'item' && store?.data.item(id) != null) {
      nav.push<void>(MaterialPageRoute(builder: (_) => ItemPage(id)));
    } else if (parts[0] == 'meeting' && parts.length == 3) {
      final millis = int.tryParse(parts[2]);
      if (millis != null) {
        nav.push<void>(
          MaterialPageRoute(
            builder: (_) =>
                MeetingPage(id, DateTime.fromMillisecondsSinceEpoch(millis)),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final loaded = store;
    if (loaded == null) {
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        locale: const Locale('fa'),
        supportedLocales: const [Locale('fa'), Locale('en')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        theme: campusTheme(Brightness.light, true),
        home: failed
            ? Scaffold(
                body: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: CampusEmpty(
                      title: 'خواندن داده‌های محلی ممکن نبود.',
                      action: FilledButton(
                        onPressed: () {
                          setState(() => failed = false);
                          load();
                        },
                        child: const Text('تلاش دوباره'),
                      ),
                    ),
                  ),
                ),
              )
            : const SplashScreen(),
      );
    }
    return CampusScope(
      store: loaded,
      child: ListenableBuilder(
        listenable: loaded,
        builder: (context, _) {
          final settings = loaded.data.settings;
          final locale = Locale(settings.locale);
          final mode = ThemeMode.values.byName(settings.theme);
          return MaterialApp(
            title: 'CampusLife',
            navigatorKey: navigation,
            builder: (context, child) => Stack(
              fit: StackFit.expand,
              children: [
                Offstage(
                  offstage: locked,
                  child: ExcludeFocus(
                    excluding: locked,
                    child: child ?? const SizedBox.shrink(),
                  ),
                ),
                if (locked)
                  LockScreen(
                    status: lock,
                    onUnlock: () {
                      setState(() => locked = false);
                      WidgetsBinding.instance.addPostFrameCallback(
                        (_) => openReminder(),
                      );
                    },
                  ),
              ],
            ),
            debugShowCheckedModeBanner: false,
            locale: locale,
            supportedLocales: const [Locale('fa'), Locale('en')],
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            theme: campusTheme(Brightness.light, locale.languageCode == 'fa'),
            darkTheme: campusTheme(
              Brightness.dark,
              locale.languageCode == 'fa',
            ),
            themeMode: mode,
            home: Builder(
              builder: (context) {
                if (settings.onboarded) return const CampusShell();
                return OnboardingScreen(
                  locale: locale,
                  mode: mode,
                  onLocale: (value) => context.saveCampus(
                    () => loaded.edit((data) {
                      data.settings.locale = value.languageCode;
                    }),
                  ),
                  onTheme: (value) => context.saveCampus(
                    () => loaded.edit((data) {
                      data.settings.theme = value.name;
                    }),
                  ),
                  onFinish: () => context.saveCampus(
                    () => loaded.edit((data) {
                      data.settings.onboarded = true;
                    }),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}

class CampusShell extends StatefulWidget {
  const CampusShell({super.key});

  @override
  State<CampusShell> createState() => _CampusShellState();
}

class _CampusShellState extends State<CampusShell> {
  int tab = 0;

  @override
  Widget build(BuildContext context) {
    final tabs = [
      (context.tr('خانه', 'Home'), Icons.home_outlined, Icons.home_rounded),
      (
        context.tr('برنامه', 'Schedule'),
        Icons.view_week_outlined,
        Icons.view_week,
      ),
      (context.tr('دروس', 'Courses'), Icons.school_outlined, Icons.school),
      (
        context.tr('تقویم', 'Calendar'),
        Icons.calendar_month_outlined,
        Icons.calendar_month,
      ),
      (context.tr('پروفایل', 'Profile'), Icons.person_outline, Icons.person),
    ];
    return Scaffold(
      body: IndexedStack(
        index: tab,
        children: [
          HomePage(openTab: (value) => setState(() => tab = value)),
          const TimetablePage(),
          const CoursesPage(),
          const CalendarPage(),
          const ProfilePage(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (value) => setState(() => tab = value),
        destinations: [
          for (final (label, icon, selected) in tabs)
            NavigationDestination(
              icon: Icon(icon),
              selectedIcon: Icon(selected),
              label: label,
            ),
        ],
      ),
    );
  }
}
