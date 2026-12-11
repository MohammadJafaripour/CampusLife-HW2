import 'package:flutter/material.dart';

extension CampusText on BuildContext {
  bool get persian => Localizations.localeOf(this).languageCode == 'fa';
  String tr(String fa, String en) => persian ? fa : en;
  String grade(double value) {
    final number = digits(value.toStringAsFixed(2));
    return persian ? number.replaceAll('.', '٫') : number;
  }

  String digits(Object value) {
    final text = value.toString();
    if (!persian) return text;
    return text.replaceAllMapped(RegExp(r'[0-9]'), (match) {
      return '۰۱۲۳۴۵۶۷۸۹'[int.parse(match[0]!)];
    });
  }
}

const campusLogo = 'assets/brand/campuslife.png';

ThemeData campusTheme(Brightness brightness, bool persian) {
  final dark = brightness == Brightness.dark;
  final blue = dark ? const Color(0xff8ab4f8) : const Color(0xff2563eb);
  final background = dark ? const Color(0xff10141d) : const Color(0xfff8fafc);
  final surface = dark ? const Color(0xff171e2a) : Colors.white;
  final ink = dark ? const Color(0xfff1f5f9) : const Color(0xff0f172a);
  final muted = dark ? const Color(0xffaab6c5) : const Color(0xff475569);
  final line = dark ? const Color(0xff303b4c) : const Color(0xffe2e8f0);
  final scheme = ColorScheme.fromSeed(seedColor: blue, brightness: brightness)
      .copyWith(
        primary: blue,
        onPrimary: dark ? const Color(0xff10223d) : Colors.white,
        primaryContainer: dark
            ? const Color(0xff233b63)
            : const Color(0xffeff6ff),
        onPrimaryContainer: dark
            ? const Color(0xffd6e5ff)
            : const Color(0xff1d4ed8),
        secondary: dark ? const Color(0xff5eead4) : const Color(0xff0d9488),
        tertiary: dark ? const Color(0xffc084fc) : const Color(0xff7c3aed),
        surface: surface,
        onSurface: ink,
        onSurfaceVariant: muted,
        surfaceContainerHighest: dark
            ? const Color(0xff202a39)
            : const Color(0xfff1f5f9),
        outlineVariant: line,
        error: dark ? const Color(0xfff87171) : const Color(0xffdc2626),
      );
  final radius = BorderRadius.circular(12);
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: background,
    fontFamily: persian ? 'Vazirmatn' : 'Inter',
    fontFamilyFallback: const ['Vazirmatn', 'Inter'],
    appBarTheme: AppBarTheme(
      backgroundColor: surface,
      foregroundColor: ink,
      surfaceTintColor: Colors.transparent,
      toolbarHeight: 72,
      centerTitle: false,
      elevation: 0,
      shape: Border(bottom: BorderSide(color: line)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: surface,
      border: OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: line),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 48),
        shape: RoundedRectangleBorder(borderRadius: radius),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: surface,
      indicatorColor: scheme.primaryContainer,
      height: 72,
      labelTextStyle: const WidgetStatePropertyAll(
        TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
      ),
    ),
  );
}

class CampusTitle extends StatelessWidget {
  const CampusTitle(this.title, {this.subtitle, super.key});
  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
      ),
      if (subtitle != null)
        Text(
          subtitle!,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 12,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
    ],
  );
}

class CampusCard extends StatelessWidget {
  const CampusCard({
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(14),
    super.key,
  });
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final shape = RoundedRectangleBorder(
      side: BorderSide(color: scheme.outlineVariant),
      borderRadius: BorderRadius.circular(16),
    );
    return Material(
      color: scheme.surface,
      shape: shape,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

class CampusList extends StatelessWidget {
  const CampusList({
    required this.children,
    this.padding = const EdgeInsets.fromLTRB(16, 16, 16, 28),
    super.key,
  });
  final List<Widget> children;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 650),
      child: ListView.separated(
        padding: padding,
        itemCount: children.length,
        itemBuilder: (_, index) => children[index],
        separatorBuilder: (_, _) => const SizedBox(height: 12),
      ),
    ),
  );
}

class CampusEmpty extends StatelessWidget {
  const CampusEmpty({
    required this.title,
    this.icon = Icons.inbox_outlined,
    this.action,
    super.key,
  });
  final String title;
  final IconData icon;
  final Widget? action;

  @override
  Widget build(BuildContext context) => CampusCard(
    padding: const EdgeInsets.all(24),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: Theme.of(context).colorScheme.primary, size: 32),
        const SizedBox(height: 10),
        Text(title, textAlign: TextAlign.center),
        if (action != null) ...[const SizedBox(height: 12), action!],
      ],
    ),
  );
}

class IconTile extends StatelessWidget {
  const IconTile(this.icon, {this.color, super.key});
  final IconData icon;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final tint = color ?? Theme.of(context).colorScheme.primary;
    return Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(
        color: tint.withValues(alpha: .12),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(icon, color: tint, size: 22),
    );
  }
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.title, {this.action, super.key});
  final String title;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Text(
          title,
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
        ),
      ),
      ?action,
    ],
  );
}
