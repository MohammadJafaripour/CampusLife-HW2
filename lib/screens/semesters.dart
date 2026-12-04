import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../data/models.dart';
import '../dates.dart';
import '../design.dart';
import '../forms.dart';
import 'courses.dart';

class SemestersPage extends StatelessWidget {
  const SemestersPage({super.key});

  @override
  Widget build(BuildContext context) {
    final data = context.campus.data;
    final term = data.active;
    final archives = data.semesters.where((term) => term.archived).toList()
      ..sort((a, b) => b.ends.compareTo(a.ends));
    Future<void> start() async {
      if (term != null &&
          !await confirmCampus(
            context,
            context.tr('اتمام نیم‌سال جاری؟', 'End the current semester?'),
            context.tr(
              'دروس و فعالیت‌ها در آرشیو می‌مانند و ترم جدید خالی شروع می‌شود.',
              'Courses and activities will be archived. The new semester starts empty.',
            ),
            context.tr('آرشیو و شروع', 'Archive and start'),
          )) {
        return;
      }
      if (context.mounted) {
        await openCampusForm(context, SemesterForm(archiveId: term?.id));
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: CampusTitle(
          context.tr('مدیریت نیم‌سال‌ها', 'Semesters'),
          subtitle: context.tr('آرشیو و ترم جدید', 'Archive and new terms'),
        ),
      ),
      body: CampusList(
        children: [
          if (term != null)
            CampusCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.tr('ترم جاری', 'Current semester'),
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    termTitle(context, term),
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  Text(
                    '${context.calendarDate(term.starts)} – ${context.calendarDate(term.ends, year: true)}',
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: start,
                          child: Text(
                            context.tr('اتمام نیم‌سال', 'End semester'),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        tooltip: context.tr('ویرایش نیم‌سال', 'Edit semester'),
                        onPressed: () => openCampusForm(
                          context,
                          SemesterForm(existing: term),
                        ),
                        icon: const Icon(Icons.edit_outlined),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          SectionTitle(context.tr('ترم‌های پیشین', 'Past semesters')),
          if (archives.isEmpty)
            CampusEmpty(
              title: context.tr(
                'ترم بایگانی‌شده‌ای وجود ندارد.',
                'No archived semesters.',
              ),
            ),
          for (final archived in archives)
            CampusCard(
              onTap: () =>
                  openCampusPage(context, ArchivedSemesterPage(archived.id)),
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const IconTile(Icons.history),
                title: Text(termTitle(context, archived)),
                subtitle: Text(
                  context.tr(
                    '${context.digits(data.coursesIn(archived.id).length)} درس',
                    '${data.coursesIn(archived.id).length} courses',
                  ),
                ),
                trailing: const Icon(Icons.chevron_right),
              ),
            ),
          FilledButton.icon(
            onPressed: start,
            icon: const Icon(Icons.add),
            label: Text(context.tr('ایجاد نیم‌سال جدید', 'Create semester')),
          ),
        ],
      ),
    );
  }
}

class ArchivedSemesterPage extends StatelessWidget {
  const ArchivedSemesterPage(this.termId, {super.key});
  final int termId;

  @override
  Widget build(BuildContext context) {
    final data = context.campus.data;
    final term = data.semesters.where((term) => term.id == termId).firstOrNull;
    return Scaffold(
      appBar: AppBar(
        title: CampusTitle(
          term == null
              ? context.tr('آرشیو', 'Archive')
              : termTitle(context, term),
        ),
      ),
      body: CampusList(
        children: [
          if (term != null)
            CampusCard(
              child: Text(
                '${context.calendarDate(term.starts)} – ${context.calendarDate(term.ends, year: true)}',
              ),
            ),
          for (final course in data.coursesIn(termId)) CourseCard(course),
          if (data.coursesIn(termId).isEmpty)
            CampusEmpty(title: context.tr('درسی ثبت نشده است.', 'No courses.')),
        ],
      ),
    );
  }
}

class SemesterForm extends StatefulWidget {
  const SemesterForm({this.archiveId, this.existing, super.key});
  final int? archiveId;
  final Semester? existing;

  @override
  State<SemesterForm> createState() => _SemesterFormState();
}

class _SemesterFormState extends State<SemesterForm> {
  late DateTime starts =
      widget.existing?.starts ?? dateOnly(context.campus.now());
  late DateTime ends = widget.existing?.ends ?? relativeDay(starts, 120);
  late String title = widget.existing?.title ?? '';

  @override
  Widget build(BuildContext context) => CampusForm(
    title: widget.existing == null
        ? context.tr('نیم‌سال جدید', 'New semester')
        : context.tr('ویرایش نیم‌سال', 'Edit semester'),
    fields: [
      campusTextField(
        context,
        label: context.tr('نام نیم‌سال', 'Semester name'),
        value: title,
        required: true,
        onSave: (value) => title = value,
      ),
      CampusDateInput(
        label: context.tr('تاریخ شروع', 'Start date'),
        value: starts,
        onChange: (value) => setState(() => starts = value),
      ),
      CampusDateInput(
        label: context.tr('تاریخ پایان', 'End date'),
        value: ends,
        onChange: (value) => setState(() => ends = value),
      ),
    ],
    save: () {
      if (ends.isBefore(starts)) {
        context.showCampusMessage(
          context.tr(
            'تاریخ پایان باید بعد از شروع یا همان روز باشد.',
            'End date must be on or after the start date.',
          ),
        );
        return Future.value(false);
      }
      final store = context.campus;
      return context.saveCampus(
        () => store.edit((data) {
          final active = data.active;
          if (widget.existing != null && active?.id == widget.existing?.id) {
            if (active!.title != title) active.english = null;
            active.title = title;
            active.starts = starts;
            active.ends = ends;
            return;
          }
          if (active?.id != widget.archiveId) {
            throw StateError('Semester changed.');
          }
          if (active != null) active.archived = true;
          data.semesters.add(Semester(data.allocate(), title, starts, ends));
        }),
      );
    },
  );
}
