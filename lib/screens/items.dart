import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../data/models.dart';
import '../dates.dart';
import '../design.dart';
import '../forms.dart';
import '../documents.dart';
import 'courses.dart';

extension ItemLabels on BuildContext {
  String itemTitle(AcademicItem item) =>
      persian ? item.title : item.english ?? item.title;
  String kindLabel(ItemKind kind) => switch (kind) {
    ItemKind.assignment => tr('تمرین', 'Assignment'),
    ItemKind.project => tr('پروژه', 'Project'),
    ItemKind.phase => tr('فاز پروژه', 'Project phase'),
    ItemKind.exam => tr('آزمون', 'Exam'),
    ItemKind.quiz => tr('کوییز', 'Quiz'),
    ItemKind.event => tr('رویداد', 'Event'),
  };
  String eventCategory(EventCategory category) => switch (category) {
    EventCategory.academic => tr('دانشگاهی', 'Academic'),
    EventCategory.workshop => tr('کارگاه', 'Workshop'),
    EventCategory.seminar => tr('سمینار', 'Seminar'),
    EventCategory.cultural => tr('فرهنگی', 'Cultural'),
    EventCategory.sports => tr('ورزشی', 'Sports'),
    EventCategory.personal => tr('شخصی', 'Personal'),
    EventCategory.other => tr('سایر', 'Other'),
  };
  String examTypeLabel(ExamType type) => switch (type) {
    ExamType.midterm => tr('میان‌ترم', 'Midterm'),
    ExamType.finalExam => tr('پایان‌ترم', 'Final'),
    ExamType.quiz => tr('کوییز', 'Quiz'),
  };
}

IconData itemIcon(ItemKind kind) => switch (kind) {
  ItemKind.assignment => Icons.assignment_outlined,
  ItemKind.project || ItemKind.phase => Icons.account_tree_outlined,
  ItemKind.exam || ItemKind.quiz => Icons.fact_check_outlined,
  ItemKind.event => Icons.event_outlined,
};

Color itemColor(BuildContext context, ItemKind kind) {
  final colors = Theme.of(context).colorScheme;
  return switch (kind) {
    ItemKind.assignment => colors.primary,
    ItemKind.project || ItemKind.phase => colors.tertiary,
    ItemKind.exam || ItemKind.quiz => colors.error,
    ItemKind.event => colors.secondary,
  };
}

class StatusBadge extends StatelessWidget {
  const StatusBadge(this.item, {super.key});
  final AcademicItem item;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = scheme.brightness == Brightness.dark;
    final (label, color) = switch (item.statusAt(context.campus.now())) {
      ItemStatus.completed => (
        context.tr('تکمیل‌شده', 'Completed'),
        dark ? const Color(0xff4ade80) : const Color(0xff15803d),
      ),
      ItemStatus.overdue => (context.tr('دیرکرده', 'Overdue'), scheme.error),
      ItemStatus.extended => (
        context.tr(
          'تمدید تا ${context.calendarDate(item.due!)}',
          'Extended to ${context.calendarDate(item.due!)}',
        ),
        dark ? const Color(0xfffbbf24) : const Color(0xffb45309),
      ),
      ItemStatus.inProgress => (
        context.tr('در حال انجام', 'In progress'),
        scheme.primary,
      ),
      ItemStatus.notStarted => (
        context.tr('شروع‌نشده', 'Not started'),
        scheme.onSurfaceVariant,
      ),
    };
    return DecoratedBox(
      decoration: BoxDecoration(
        color: color.withValues(alpha: .10),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            color: color,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class ActivityTile extends StatelessWidget {
  const ActivityTile(this.item, {this.leadingTime = false, super.key});
  final AcademicItem item;
  final bool leadingTime;

  @override
  Widget build(BuildContext context) {
    final course = context.campus.data.course(item.courseId);
    final due = item.due;
    final title = context.itemTitle(item);
    return CampusCard(
      onTap: () => openCampusPage(context, ItemPage(item.id)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconTile(itemIcon(item.kind), color: itemColor(context, item.kind)),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
                if (course != null || due != null || item.place.isNotEmpty)
                  Text(
                    [
                      if (course != null) courseTitle(context, course),
                      if (due != null && !leadingTime)
                        context.calendarDate(due),
                      if (item.place.isNotEmpty) context.digits(item.place),
                    ].join(' • '),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                if (item.kind == ItemKind.assignment ||
                    item.kind == ItemKind.phase) ...[
                  const SizedBox(height: 6),
                  StatusBadge(item),
                ],
              ],
            ),
          ),
          if (leadingTime && due != null) ...[
            const SizedBox(width: 8),
            Text(
              context.clockTime(due),
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: itemColor(context, item.kind),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class AssignmentPanel extends StatelessWidget {
  const AssignmentPanel(
    this.item, {
    this.readOnly = false,
    this.showTitle = true,
    super.key,
  });
  final AcademicItem item;
  final bool readOnly;
  final bool showTitle;

  @override
  Widget build(BuildContext context) {
    final store = context.campus;
    final isAssignment = item.kind == ItemKind.assignment;
    return CampusCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (showTitle)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: InkWell(
                    onTap: () => openCampusPage(context, ItemPage(item.id)),
                    child: Text(
                      context.itemTitle(item),
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                if (item.due != null)
                  Flexible(
                    child: Align(
                      alignment: AlignmentDirectional.topEnd,
                      child: StatusBadge(item),
                    ),
                  ),
              ],
            ),
          if (item.date != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                context.tr(
                  'مهلت رسمی: ${context.calendarDate(item.date!)} • ${context.clockTime(item.date!)}',
                  'Original due: ${context.calendarDate(item.date!)} • ${context.clockTime(item.date!)}',
                ),
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          if (item.description.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(item.description),
            ),
          if (item.checklist.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              context.tr(
                'چک‌لیست (${context.digits(item.checked)} از ${context.digits(item.checklist.length)})',
                'Checklist (${item.checked} of ${item.checklist.length})',
              ),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            for (final (index, check) in item.checklist.indexed)
              CheckboxListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                title: Text(
                  context.persian ? check.title : check.english ?? check.title,
                  style: TextStyle(
                    decoration: check.done ? TextDecoration.lineThrough : null,
                  ),
                ),
                value: check.done,
                onChanged: readOnly || item.complete
                    ? null
                    : (value) => context.saveCampus(
                        () => store.edit((data) {
                          final updated = data.item(item.id);
                          if (updated != null &&
                              !data.isArchived(updated.courseId) &&
                              index < updated.checklist.length) {
                            updated.checklist[index].done = value ?? false;
                          }
                        }),
                      ),
              ),
            const SizedBox(height: 6),
            LinearProgressIndicator(
              value: item.progress,
              borderRadius: BorderRadius.circular(10),
            ),
          ],
          if (!readOnly) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                if (isAssignment && !item.complete)
                  OutlinedButton.icon(
                    onPressed: () =>
                        openCampusForm(context, ExtensionForm(item)),
                    icon: const Icon(Icons.more_time),
                    label: Text(context.tr('تمدید مهلت', 'Extend deadline')),
                  ),
                TextButton.icon(
                  icon: Icon(item.complete ? Icons.undo : Icons.done),
                  label: Text(
                    item.complete
                        ? context.tr('بازگشایی', 'Reopen')
                        : context.tr('تکمیل', 'Mark complete'),
                  ),
                  onPressed: () => context.saveCampus(
                    () => store.edit((data) {
                      final current = data.item(item.id);
                      if (current != null &&
                          !data.isArchived(current.courseId)) {
                        current.complete = !current.complete;
                      }
                    }),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

double projectProgress(Iterable<AcademicItem> phases) {
  if (phases.isEmpty) return 0;
  return phases.fold<double>(
        0,
        (sum, phase) => sum + (phase.complete ? 1 : phase.progress),
      ) /
      phases.length;
}

class ItemPage extends StatelessWidget {
  const ItemPage(this.id, {super.key});
  final int id;

  @override
  Widget build(BuildContext context) {
    final store = context.campus;
    final data = store.data;
    final item = data.item(id);
    if (item == null) {
      return Scaffold(
        appBar: AppBar(),
        body: CampusEmpty(
          title: context.tr('فعالیت پیدا نشد.', 'Activity not found.'),
        ),
      );
    }
    final course = data.course(item.courseId);
    final readOnly = data.isArchived(item.courseId);
    final phases = data.phasesFor(id);
    final due = item.due;
    final isExam = item.kind == ItemKind.exam || item.kind == ItemKind.quiz;
    final isChecklist =
        item.kind == ItemKind.assignment || item.kind == ItemKind.phase;
    return Scaffold(
      appBar: AppBar(
        title: CampusTitle(
          context.itemTitle(item),
          subtitle: course == null
              ? context.kindLabel(item.kind)
              : courseTitle(context, course),
        ),
        actions: [
          if (!readOnly)
            PopupMenuButton<String>(
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: 'edit',
                  child: Text(context.tr('ویرایش', 'Edit')),
                ),
                PopupMenuItem(
                  value: 'delete',
                  child: Text(context.tr('حذف', 'Delete')),
                ),
              ],
              onSelected: (choice) async {
                if (choice == 'edit') {
                  await openCampusForm(
                    context,
                    AcademicForm(
                      kind: item.kind,
                      existing: item,
                      courseId: item.courseId,
                      parentId: item.parentId,
                    ),
                  );
                  return;
                }
                if (!await confirmCampus(
                  context,
                  context.tr('حذف فعالیت؟', 'Delete activity?'),
                  context.tr(
                    'آیا می‌خواهید این فعالیت را حذف کنید؟',
                    'Remove this activity and its associated checklist or phases?',
                  ),
                  context.tr('حذف', 'Delete'),
                )) {
                  return;
                }
                if (!context.mounted) return;
                if (await context.saveCampus(
                      () => store.edit((data) => data.removeItem(id)),
                    ) &&
                    context.mounted) {
                  Navigator.pop(context);
                }
              },
            ),
        ],
      ),
      body: CampusList(
        children: [
          if (item.poster != null)
            CampusCard(
              padding: EdgeInsets.zero,
              child: CampusImage(item.poster, height: 180, fit: BoxFit.contain),
            ),
          if (isChecklist)
            AssignmentPanel(item, readOnly: readOnly, showTitle: false)
          else
            CampusCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      IconTile(
                        itemIcon(item.kind),
                        color: itemColor(context, item.kind),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          isExam
                              ? context.examTypeLabel(item.examType)
                              : item.kind == ItemKind.event
                              ? context.eventCategory(item.category)
                              : context.kindLabel(item.kind),
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ],
                  ),
                  if (due != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Text(
                        '${context.calendarDate(due, year: true, weekday: true)} • ${context.clockTime(due)}',
                      ),
                    ),
                  if (item.place.isNotEmpty)
                    Text(
                      context.tr(
                        'مکان: ${context.digits(item.place)}',
                        'Location: ${item.place}',
                      ),
                    ),
                  if (item.organizer.isNotEmpty)
                    Text(
                      context.tr(
                        'برگزارکننده: ${item.organizer}',
                        'Organizer: ${item.organizer}',
                      ),
                    ),
                  if (item.seat.isNotEmpty)
                    Text(
                      context.tr(
                        'صندلی: ${context.digits(item.seat)}',
                        'Seat: ${item.seat}',
                      ),
                    ),
                  if (item.description.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(item.description),
                    ),
                ],
              ),
            ),
          if (isExam) PreparationCard(item, readOnly: readOnly),
          if (item.kind == ItemKind.project) ...[
            CampusCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    context.tr(
                      'پیشرفت پروژه • ${context.digits((projectProgress(phases) * 100).round())}٪',
                      'Project progress • ${(projectProgress(phases) * 100).round()}%',
                    ),
                  ),
                  const SizedBox(height: 10),
                  LinearProgressIndicator(
                    value: projectProgress(phases),
                    borderRadius: BorderRadius.circular(10),
                  ),
                ],
              ),
            ),
            SectionTitle(
              context.tr('فازهای پروژه', 'Project phases'),
              action: readOnly
                  ? null
                  : TextButton.icon(
                      icon: const Icon(Icons.add),
                      label: Text(context.tr('افزودن فاز', 'Add phase')),
                      onPressed: () => openCampusForm(
                        context,
                        AcademicForm(
                          kind: ItemKind.phase,
                          parentId: id,
                          courseId: item.courseId,
                        ),
                      ),
                    ),
            ),
            for (final phase in phases) ActivityTile(phase),
            if (phases.isEmpty)
              CampusEmpty(
                title: context.tr(
                  'فازی برای این پروژه ثبت نشده است.',
                  'No phases in this project.',
                ),
              ),
          ],
          if (item.extensions.isNotEmpty) ...[
            SectionTitle(context.tr('تاریخچه تمدیدها', 'Extension history')),
            for (final extension in item.extensions.reversed)
              CampusCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${context.calendarDate(extension.deadline, year: true)} • ${context.clockTime(extension.deadline)}',
                    ),
                    Text(
                      context.tr(
                        'ثبت در ${context.calendarDate(extension.recordedAt)}',
                        'Recorded ${context.calendarDate(extension.recordedAt)}',
                      ),
                    ),
                    if (extension.reason.isNotEmpty) Text(extension.reason),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class PreparationCard extends StatefulWidget {
  const PreparationCard(this.item, {required this.readOnly, super.key});
  final AcademicItem item;
  final bool readOnly;

  @override
  State<PreparationCard> createState() => _PreparationCardState();
}

class _PreparationCardState extends State<PreparationCard> {
  double? preview;

  @override
  Widget build(BuildContext context) {
    final value = preview ?? widget.item.prep.toDouble();
    final store = context.campus;
    return CampusCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.tr(
              'میزان آمادگی • ${context.digits(value.round())}٪',
              'Study progress • ${value.round()}%',
            ),
          ),
          Slider(
            value: value,
            max: 100,
            divisions: 20,
            onChanged: widget.readOnly
                ? null
                : (value) => setState(() => preview = value),
            onChangeEnd: widget.readOnly
                ? null
                : (value) async {
                    await context.saveCampus(
                      () => store.edit(
                        (data) =>
                            data.item(widget.item.id)?.prep = value.round(),
                      ),
                    );
                    if (mounted) setState(() => preview = null);
                  },
          ),
        ],
      ),
    );
  }
}

class ExtensionForm extends StatefulWidget {
  const ExtensionForm(this.item, {super.key});
  final AcademicItem item;

  @override
  State<ExtensionForm> createState() => _ExtensionFormState();
}

class _ExtensionFormState extends State<ExtensionForm> {
  late DateTime date = widget.item.due!.add(const Duration(days: 1));
  String reason = '';

  @override
  Widget build(BuildContext context) {
    final store = context.campus;
    return CampusForm(
      title: context.tr('تمدید مهلت تحویل', 'Extend submission deadline'),
      action: context.tr('ثبت تمدید', 'Save extension'),
      fields: [
        Text(context.itemTitle(widget.item)),
        Text(
          context.tr(
            'مهلت اولیه: ${context.calendarDate(widget.item.date!)}',
            'Original deadline: ${context.calendarDate(widget.item.date!)}',
          ),
        ),
        CampusDateInput(
          label: context.tr('مهلت جدید', 'New deadline'),
          value: date,
          includeTime: true,
          onChange: (value) => setState(() => date = value),
        ),
        campusTextField(
          context,
          label: context.tr('توضیحات اختیاری', 'Optional reason'),
          lines: 2,
          onSave: (value) => reason = value,
        ),
      ],
      save: () {
        final current = store.data.item(widget.item.id);
        if (current == null ||
            current.complete ||
            !date.isAfter(current.due!)) {
          context.showCampusMessage(
            context.tr(
              'مهلت جدید باید بعد از موعد فعلی باشد.',
              'New deadline must be later than the current deadline.',
            ),
          );
          return Future.value(false);
        }
        return context.saveCampus(
          () => store.edit((data) {
            data
                .item(widget.item.id)!
                .extensions
                .add(DeadlineExtension(date, store.now(), reason));
          }),
        );
      },
    );
  }
}

class AcademicForm extends StatefulWidget {
  const AcademicForm({
    required this.kind,
    this.courseId,
    this.parentId,
    this.existing,
    this.initialDate,
    super.key,
  });
  final ItemKind kind;
  final int? courseId;
  final int? parentId;
  final AcademicItem? existing;
  final DateTime? initialDate;

  @override
  State<AcademicForm> createState() => _AcademicFormState();
}

class _AcademicFormState extends State<AcademicForm> {
  late String title = widget.existing?.title ?? '';
  late String description = widget.existing?.description ?? '';
  late String place = widget.existing?.place ?? '';
  late String organizer = widget.existing?.organizer ?? '';
  late String seat = widget.existing?.seat ?? '';
  late String? poster = widget.existing?.poster;
  late EventCategory category =
      widget.existing?.category ?? EventCategory.academic;
  late ExamType type =
      widget.existing?.examType ??
      (widget.kind == ItemKind.quiz ? ExamType.quiz : ExamType.midterm);
  late int? reminders = widget.existing?.remindMinutes;
  late int? selectedCourse = widget.courseId;
  late DateTime date = widget.existing?.date ?? defaultDate();
  late String tasks =
      widget.existing?.checklist.map((item) => item.title).join('\n') ?? '';

  DateTime defaultDate() {
    final today = widget.initialDate ?? context.campus.now();
    return DateTime(
      today.year,
      today.month,
      today.day,
      widget.kind == ItemKind.assignment ? 23 : 14,
      widget.kind == ItemKind.assignment ? 59 : 0,
    );
  }

  @override
  Widget build(BuildContext context) {
    final kind = widget.kind;
    final isEvent = kind == ItemKind.event;
    final isExam = kind == ItemKind.exam || kind == ItemKind.quiz;
    final hasTasks = kind == ItemKind.assignment || kind == ItemKind.phase;
    final store = context.campus;
    final courses = store.data.coursesIn(store.data.active?.id).toList();
    final allowDate =
        kind != ItemKind.project &&
        (widget.existing?.extensions.isEmpty ?? true);
    final location = isEvent || isExam;
    return CampusForm(
      title: widget.existing == null
          ? context.tr(
              'افزودن ${context.kindLabel(kind)}',
              'New ${context.kindLabel(kind).toLowerCase()}',
            )
          : context.tr(
              'ویرایش ${context.kindLabel(kind)}',
              'Edit ${context.kindLabel(kind).toLowerCase()}',
            ),
      fields: [
        campusTextField(
          context,
          label: context.tr('عنوان', 'Title'),
          value: title,
          required: true,
          onSave: (value) => title = value,
        ),
        if (!isEvent && selectedCourse == null ||
            !isEvent && widget.courseId == null)
          DropdownButtonFormField<int>(
            initialValue: selectedCourse,
            isExpanded: true,
            decoration: InputDecoration(labelText: context.tr('درس', 'Course')),
            items: [
              for (final course in courses)
                DropdownMenuItem(
                  value: course.id,
                  child: Text(courseTitle(context, course)),
                ),
            ],
            validator: (course) => course == null
                ? context.tr('درس را انتخاب کنید.', 'Select a course.')
                : null,
            onChanged: (value) => selectedCourse = value,
          ),
        if (isEvent)
          DropdownButtonFormField<EventCategory>(
            initialValue: category,
            decoration: InputDecoration(
              labelText: context.tr('دسته‌بندی', 'Category'),
            ),
            items: [
              for (final entry in EventCategory.values)
                DropdownMenuItem(
                  value: entry,
                  child: Text(context.eventCategory(entry)),
                ),
            ],
            onChanged: (value) => category = value!,
          ),
        if (isExam)
          DropdownButtonFormField<ExamType>(
            initialValue: type,
            decoration: InputDecoration(
              labelText: context.tr('نوع آزمون', 'Assessment type'),
            ),
            items: [
              for (final entry in ExamType.values)
                DropdownMenuItem(
                  value: entry,
                  child: Text(context.examTypeLabel(entry)),
                ),
            ],
            onChanged: (value) => type = value!,
          ),
        if (allowDate)
          CampusDateInput(
            label: hasTasks
                ? context.tr('مهلت تحویل', 'Deadline')
                : context.tr('تاریخ و ساعت', 'Date and time'),
            value: date,
            includeTime: true,
            onChange: (value) => setState(() => date = value),
          ),
        if (location)
          campusTextField(
            context,
            label: context.tr('مکان', 'Location'),
            value: place,
            onSave: (value) => place = value,
          ),
        if (isExam)
          campusTextField(
            context,
            label: context.tr('شماره صندلی', 'Seat number'),
            value: seat,
            onSave: (value) => seat = value,
          ),
        if (isEvent)
          campusTextField(
            context,
            label: context.tr('برگزارکننده', 'Organizer'),
            value: organizer,
            onSave: (value) => organizer = value,
          ),
        campusTextField(
          context,
          label: isExam
              ? context.tr('محدوده مطالب و توضیحات', 'Topics and notes')
              : context.tr('توضیحات', 'Description'),
          value: description,
          lines: 2,
          onSave: (value) => description = value,
        ),
        if (hasTasks)
          campusTextField(
            context,
            label: context.tr(
              'چک‌لیست، هر مورد یک خط',
              'Checklist, one item per line',
            ),
            value: tasks,
            lines: 3,
            onSave: (value) => tasks = value,
          ),
        if (isEvent)
          CampusPhotoField(
            label: context.tr('?????? ?????', 'Choose poster'),
            image: poster,
            onChange: (value) => setState(() => poster = value),
          ),
        if (kind != ItemKind.project)
          ReminderChoice(
            value: reminders,
            onChanged: (value) => reminders = value,
          ),
      ],
      save: () => context.saveCampus(
        () => store.edit((data) {
          final old = widget.existing == null
              ? null
              : data.item(widget.existing!.id);
          if (data.isArchived(selectedCourse)) {
            throw StateError('Archived course.');
          }
          final savedKind = isExam
              ? (type == ExamType.quiz ? ItemKind.quiz : ItemKind.exam)
              : kind;
          final originalChecks = old?.checklist ?? [];
          final newChecks = tasks
              .split('\n')
              .map((value) => value.trim())
              .where((value) => value.isNotEmpty)
              .map((value) {
                final index = originalChecks.indexWhere(
                  (item) => item.title == value,
                );
                return index < 0
                    ? CheckItem(value)
                    : originalChecks.removeAt(index);
              })
              .toList();
          final entry = AcademicItem(
            old?.id ?? data.allocate(),
            savedKind,
            title,
            english: old?.title == title ? old?.english : null,
            courseId: selectedCourse,
            parentId: widget.parentId,
            date: kind == ItemKind.project ? null : date,
            description: description,
            place: place,
            organizer: organizer,
            seat: seat,
            category: category,
            examType: type,
            complete: old?.complete ?? false,
            prep: old?.prep ?? 0,
            remindMinutes: reminders,
            checklist: newChecks,
            extensions: old?.extensions,
            poster: poster,
          );
          final index = data.items.indexWhere((item) => item.id == entry.id);
          if (index < 0) {
            data.items.add(entry);
          } else {
            data.items[index] = entry;
          }
        }),
      ),
    );
  }
}

class ReminderChoice extends StatelessWidget {
  const ReminderChoice({
    required this.value,
    required this.onChanged,
    super.key,
  });
  final int? value;
  final ValueChanged<int?> onChanged;

  @override
  Widget build(BuildContext context) {
    final values = <int, String>{
      -2: context.tr('پیش‌فرض برنامه', 'App default'),
      -1: context.tr('بدون یادآور', 'No reminder'),
      0: context.tr('در زمان فعالیت', 'At the scheduled time'),
      15: context.tr('۱۵ دقیقه قبل', '15 minutes before'),
      60: context.tr('۱ ساعت قبل', '1 hour before'),
      1440: context.tr('۱ روز قبل', '1 day before'),
    };
    if (value != null && !values.containsKey(value)) {
      values[value!] = context.tr(
        '${context.digits(value!)} دقیقه قبل',
        '${value!} minutes before',
      );
    }
    return DropdownButtonFormField<int>(
      initialValue: value ?? -2,
      isExpanded: true,
      decoration: InputDecoration(labelText: context.tr('یادآور', 'Reminder')),
      items: [
        for (final entry in values.entries)
          DropdownMenuItem(value: entry.key, child: Text(entry.value)),
      ],
      onChanged: (value) => onChanged(value == -2 ? null : value),
    );
  }
}
