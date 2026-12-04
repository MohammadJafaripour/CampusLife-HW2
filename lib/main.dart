import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'app_scope.dart';
import 'data/store.dart';
import 'design.dart';
import 'onboarding.dart';
import 'forms.dart';
import 'screens/courses.dart';
import 'screens/home.dart';
import 'screens/calendar.dart';
import 'screens/semesters.dart';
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

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final storage = widget.storage ?? await FileCampusStorage.open();
      final next = CampusStore(storage, clock: widget.clock);
      await next.load();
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
      setState(() => store = next);
    } catch (_) {
      if (mounted) setState(() => failed = true);
    }
  }

  @override
  void dispose() {
    store?.dispose();
    super.dispose();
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
          Scaffold(
            appBar: AppBar(title: CampusTitle(tabs[4].$1)),
            body: CampusList(
              children: [
                CampusCard(
                  onTap: () => openCampusPage(context, const SemestersPage()),
                  child: Text(context.tr('مدیریت نیم‌سال‌ها', 'Semesters')),
                ),
              ],
            ),
          ),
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
