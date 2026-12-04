import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'design.dart';
import 'onboarding.dart';

void main() => runApp(const CampusLife());

class CampusLife extends StatefulWidget {
  const CampusLife({super.key});

  @override
  State<CampusLife> createState() => _CampusLifeState();
}

class _CampusLifeState extends State<CampusLife> {
  Locale locale = const Locale('fa');
  ThemeMode mode = ThemeMode.light;
  bool started = false;
  int tab = 0;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'CampusLife',
    debugShowCheckedModeBanner: false,
    locale: locale,
    supportedLocales: const [Locale('fa'), Locale('en')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    theme: campusTheme(Brightness.light, locale.languageCode == 'fa'),
    darkTheme: campusTheme(Brightness.dark, locale.languageCode == 'fa'),
    themeMode: mode,
    home: Builder(
      builder: (context) {
        if (!started) {
          return OnboardingScreen(
            locale: locale,
            mode: mode,
            onLocale: (value) => setState(() => locale = value),
            onTheme: (value) => setState(() => mode = value),
            onFinish: () => setState(() => started = true),
          );
        }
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
          (
            context.tr('پروفایل', 'Profile'),
            Icons.person_outline,
            Icons.person,
          ),
        ];
        return Scaffold(
          appBar: AppBar(title: CampusTitle(tabs[tab].$1)),
          body: const SizedBox.expand(),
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
      },
    ),
  );
}
