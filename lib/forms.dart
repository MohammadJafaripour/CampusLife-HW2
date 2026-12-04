import 'package:flutter/material.dart';

import 'dates.dart';
import 'design.dart';

Future<void> openCampusPage(BuildContext context, Widget page) =>
    Navigator.of(context).push<void>(MaterialPageRoute(builder: (_) => page));

Future<bool> confirmCampus(
  BuildContext context,
  String title,
  String message,
  String action,
) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.tr('انصراف', 'Cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(action),
          ),
        ],
      ),
    ) ??
    false;

Future<void> openCampusForm(BuildContext context, Widget form) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      constraints: const BoxConstraints(maxWidth: 600),
      builder: (_) => form,
    );

class CampusForm extends StatefulWidget {
  const CampusForm({
    required this.title,
    required this.fields,
    required this.save,
    this.action,
    super.key,
  });
  final String title;
  final List<Widget> fields;
  final Future<bool> Function() save;
  final String? action;

  @override
  State<CampusForm> createState() => _CampusFormState();
}

class _CampusFormState extends State<CampusForm> {
  final form = GlobalKey<FormState>();
  bool busy = false;

  Future<void> submit() async {
    final state = form.currentState!;
    if (busy || !state.validate()) return;
    state.save();
    setState(() => busy = true);
    final completed = await widget.save();
    if (!mounted) return;
    if (completed) {
      Navigator.pop(context);
    } else {
      setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        18 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Form(
        key: form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              widget.title,
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 16),
            for (final field in widget.fields)
              Padding(padding: const EdgeInsets.only(bottom: 12), child: field),
            FilledButton(
              onPressed: busy ? null : submit,
              child: Text(widget.action ?? context.tr('ذخیره', 'Save')),
            ),
          ],
        ),
      ),
    ),
  );
}

TextFormField campusTextField(
  BuildContext context, {
  required String label,
  String value = '',
  required ValueChanged<String> onSave,
  bool required = false,
  int lines = 1,
  TextInputType? keyboard,
}) => TextFormField(
  initialValue: value,
  minLines: lines,
  maxLines: lines,
  decoration: InputDecoration(labelText: label),
  keyboardType: keyboard,
  validator: required
      ? (input) => (input ?? '').trim().isEmpty
            ? context.tr('این فیلد لازم است.', 'This field is required.')
            : null
      : null,
  onSaved: (input) => onSave((input ?? '').trim()),
);

class CampusDateInput extends StatelessWidget {
  const CampusDateInput({
    required this.label,
    required this.value,
    required this.onChange,
    this.includeTime = false,
    super.key,
  });
  final String label;
  final DateTime value;
  final ValueChanged<DateTime> onChange;
  final bool includeTime;

  @override
  Widget build(BuildContext context) => InputDecorator(
    decoration: InputDecoration(labelText: label),
    child: Wrap(
      spacing: 12,
      children: [
        TextButton.icon(
          icon: const Icon(Icons.event_outlined),
          label: Text(context.calendarDate(value, year: true)),
          onPressed: () async {
            final picked = await pickCampusDate(context, value);
            if (picked != null) {
              onChange(
                DateTime(
                  picked.year,
                  picked.month,
                  picked.day,
                  value.hour,
                  value.minute,
                ),
              );
            }
          },
        ),
        if (includeTime)
          TextButton.icon(
            icon: const Icon(Icons.schedule),
            label: Text(context.clockTime(value)),
            onPressed: () async {
              final picked = await showTimePicker(
                context: context,
                initialTime: TimeOfDay.fromDateTime(value),
              );
              if (picked != null) {
                onChange(
                  DateTime(
                    value.year,
                    value.month,
                    value.day,
                    picked.hour,
                    picked.minute,
                  ),
                );
              }
            },
          ),
      ],
    ),
  );
}

String asciiDigits(String value) {
  const local = '۰۱۲۳۴۵۶۷۸۹٠١٢٣٤٥٦٧٨٩';
  return value.replaceAllMapped(
    RegExp('[۰-۹٠-٩]'),
    (match) => (local.indexOf(match[0]!) % 10).toString(),
  );
}
