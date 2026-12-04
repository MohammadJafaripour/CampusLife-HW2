import 'package:flutter/material.dart';

import 'design.dart';

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Stack(
        fit: StackFit.expand,
        children: [
          const Align(
            alignment: Alignment.topCenter,
            child: Padding(
              padding: EdgeInsets.only(top: 22),
              child: Chip(label: Text('CampusLife v1.0')),
            ),
          ),
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Image.asset(campusLogo, width: 126, height: 126),
                Text(
                  context.tr('کمپس‌لایف', 'CampusLife'),
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                if (context.persian) const Text('CampusLife'),
              ],
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(width: 120, child: LinearProgressIndicator()),
                  const SizedBox(height: 12),
                  Text(context.tr('در حال بارگذاری…', 'Loading…')),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({
    required this.locale,
    required this.mode,
    required this.onLocale,
    required this.onTheme,
    required this.onFinish,
    super.key,
  });
  final Locale locale;
  final ThemeMode mode;
  final ValueChanged<Locale> onLocale;
  final ValueChanged<ThemeMode> onTheme;
  final VoidCallback onFinish;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  bool preferences = false;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: preferences
        ? AppBar(
            leading: BackButton(
              onPressed: () => setState(() => preferences = false),
            ),
            title: Text(context.tr('زبان و پوسته', 'Language and appearance')),
          )
        : null,
    body: SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: preferences
                  ? [
                      Text(
                        context.tr(
                          'زبان و ظاهر برنامه را انتخاب کنید.',
                          'Choose the language and appearance.',
                        ),
                      ),
                      const SizedBox(height: 24),
                      LanguageChoice(
                        locale: widget.locale,
                        onChanged: widget.onLocale,
                      ),
                      const SizedBox(height: 20),
                      Text(context.tr('پوسته برنامه', 'Appearance')),
                      const SizedBox(height: 8),
                      ThemeChoice(mode: widget.mode, onChanged: widget.onTheme),
                      const SizedBox(height: 24),
                      FilledButton(
                        onPressed: widget.onFinish,
                        child: Text(
                          context.tr('شروع استفاده', 'Start using CampusLife'),
                        ),
                      ),
                    ]
                  : [
                      Image.asset(campusLogo, width: 156, height: 156),
                      const SizedBox(height: 24),
                      Text(
                        context.tr('کمپس‌لایف', 'CampusLife'),
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.headlineLarge
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        context.tr(
                          'مدیریت آفلاین زندگی دانشگاهی',
                          'Manage your college life offline',
                        ),
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        context.tr(
                          'کلاس‌ها، تکالیف، پروژه‌ها و امتحانات خود را مدیریت کنید.',
                          'Organize classes, assignments, projects, and exams.',
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 32),
                      FilledButton(
                        onPressed: () => setState(() => preferences = true),
                        child: Text(context.tr('شروع', 'Get started')),
                      ),
                      TextButton(
                        onPressed: widget.onFinish,
                        child: Text(
                          context.tr('ورود بدون تنظیمات', 'Skip setup'),
                        ),
                      ),
                    ],
            ),
          ),
        ),
      ),
    ),
  );
}

class LanguageChoice extends StatelessWidget {
  const LanguageChoice({
    required this.locale,
    required this.onChanged,
    super.key,
  });
  final Locale locale;
  final ValueChanged<Locale> onChanged;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    children: [
      ChoiceChip(
        label: const Text('فارسی'),
        selected: locale.languageCode == 'fa',
        onSelected: (_) => onChanged(const Locale('fa')),
      ),
      ChoiceChip(
        label: const Text('English'),
        selected: locale.languageCode == 'en',
        onSelected: (_) => onChanged(const Locale('en')),
      ),
    ],
  );
}

class ThemeChoice extends StatelessWidget {
  const ThemeChoice({required this.mode, required this.onChanged, super.key});
  final ThemeMode mode;
  final ValueChanged<ThemeMode> onChanged;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    children: [
      for (final (value, label) in [
        (ThemeMode.light, context.tr('روشن', 'Light')),
        (ThemeMode.dark, context.tr('تاریک', 'Dark')),
        (ThemeMode.system, context.tr('سیستم', 'System')),
      ])
        ChoiceChip(
          label: Text(label),
          selected: mode == value,
          onSelected: (_) => onChanged(value),
        ),
    ],
  );
}
