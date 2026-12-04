import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../data/models.dart';
import '../dates.dart';
import '../design.dart';
import '../forms.dart';
import 'course_detail.dart';

enum CourseFilter { all, projects, saturdayMonday }

String courseTitle(BuildContext context, Course course) =>
    context.persian ? course.title : course.english ?? course.title;
String teacherName(BuildContext context, Course course) => context.persian
    ? course.instructor
    : course.instructorEn ?? course.instructor;
String termTitle(BuildContext context, Semester term) =>
    context.digits(context.persian ? term.title : term.english ?? term.title);

class CoursesPage extends StatefulWidget {
  const CoursesPage({super.key});

  @override
  State<CoursesPage> createState() => _CoursesPageState();
}

class _CoursesPageState extends State<CoursesPage> {
  String query = '';
  CourseFilter filter = CourseFilter.all;

  @override
  Widget build(BuildContext context) {
    final data = context.campus.data;
    final active = data.active;
    final courses = data.coursesIn(active?.id).toList();
    final credits = courses.fold(0, (sum, course) => sum + course.credits);
    final visible = courses.where((course) {
      final haystack = [
        course.title,
        course.english,
        course.code,
        course.instructor,
        course.instructorEn,
      ].join(' ').toLowerCase();
      if (!haystack.contains(query.trim().toLowerCase())) return false;
      return switch (filter) {
        CourseFilter.all => true,
        CourseFilter.projects =>
          data.itemsFor(course.id).any((item) => item.kind == ItemKind.project),
        CourseFilter.saturdayMonday => data.meetings.any(
          (meeting) =>
              meeting.courseId == course.id &&
              [
                DateTime.saturday,
                DateTime.monday,
              ].contains(meeting.anchor.weekday),
        ),
      };
    });
    return Scaffold(
      appBar: AppBar(
        title: CampusTitle(
          context.tr('دروس تحصیلی', 'Courses'),
          subtitle: context.tr(
            '${context.digits(courses.length)} درس • ${context.digits(credits)} واحد',
            '${courses.length} courses • $credits credits',
          ),
        ),
        actions: [
          IconButton(
            tooltip: context.tr('افزودن درس', 'Add course'),
            onPressed: active == null
                ? null
                : () => openCampusForm(context, CourseForm(termId: active.id)),
            icon: const Icon(Icons.add),
          ),
        ],
      ),
      body: CampusList(
        children: [
          TextField(
            onChanged: (value) => setState(() => query = value),
            decoration: InputDecoration(
              hintText: context.tr('جستجوی درس…', 'Search courses…'),
              prefixIcon: const Icon(Icons.search),
            ),
          ),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final (mode, label) in [
                (CourseFilter.all, context.tr('همه', 'All')),
                (
                  CourseFilter.saturdayMonday,
                  context.tr('شنبه/دوشنبه', 'Sat/Mon'),
                ),
                (
                  CourseFilter.projects,
                  context.tr('دارای پروژه', 'Has project'),
                ),
              ])
                FilterChip(
                  label: Text(label),
                  selected: mode == filter,
                  onSelected: (_) => setState(() => filter = mode),
                ),
            ],
          ),
          for (final course in visible) CourseCard(course),
          if (visible.isEmpty)
            CampusEmpty(
              title: courses.isEmpty
                  ? context.tr(
                      'درسی برای این نیم‌سال ثبت نشده است.',
                      'No courses in this semester.',
                    )
                  : context.tr('درسی پیدا نشد.', 'No matching courses.'),
              icon: Icons.school_outlined,
            ),
        ],
      ),
    );
  }
}

class CourseCard extends StatelessWidget {
  const CourseCard(this.course, {super.key});
  final Course course;

  @override
  Widget build(BuildContext context) {
    final data = context.campus.data;
    final activities = data.itemsFor(course.id);
    final exercises = activities
        .where((item) => item.kind == ItemKind.assignment)
        .length;
    final projects = activities
        .where((item) => item.kind == ItemKind.project)
        .length;
    final meetings = data.meetings.where((item) => item.courseId == course.id);
    final meeting = meetings.firstOrNull;
    final days = meetings
        .map((item) => item.anchor.weekday)
        .toSet()
        .map(context.weekdayName)
        .join(context.tr(' و ', ', '));
    return CampusCard(
      onTap: () =>
          openCampusPage(context, CourseDetailPage(courseId: course.id)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconTile(Icons.menu_book_outlined, color: Color(course.color)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  courseTitle(context, course),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  [
                    teacherName(context, course),
                    if (meeting != null)
                      '$days ${context.minuteLabel(meeting.startMinute)}',
                  ].join(' • '),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 8),
                Text(
                  context.tr(
                    '${context.digits(exercises)} تمرین • ${context.digits(projects)} پروژه',
                    '$exercises assignments • $projects projects',
                  ),
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.primary,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            context.tr(
              '${context.digits(course.credits)} واحد',
              '${course.credits} cr',
            ),
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

class CourseForm extends StatefulWidget {
  const CourseForm({required this.termId, this.existing, super.key});
  final int termId;
  final Course? existing;

  @override
  State<CourseForm> createState() => _CourseFormState();
}

class _CourseFormState extends State<CourseForm> {
  static const colors = [
    0xff2563eb,
    0xff0d9488,
    0xff7c3aed,
    0xffd97706,
    0xffdb2777,
  ];
  late String title = widget.existing?.title ?? '';
  late String code = widget.existing?.code ?? '';
  late String instructor = widget.existing?.instructor ?? '';
  late String room = widget.existing?.room ?? '';
  late int credits = widget.existing?.credits ?? 3;
  late int color = widget.existing?.color ?? colors.first;

  @override
  Widget build(BuildContext context) => CampusForm(
    title: widget.existing == null
        ? context.tr('درس جدید', 'New course')
        : context.tr('ویرایش درس', 'Edit course'),
    fields: [
      campusTextField(
        context,
        label: context.tr('نام درس', 'Course name'),
        value: title,
        required: true,
        onSave: (value) => title = value,
      ),
      campusTextField(
        context,
        label: context.tr('کد درس', 'Course code'),
        value: code,
        required: true,
        onSave: (value) => code = value,
      ),
      campusTextField(
        context,
        label: context.tr('استاد', 'Instructor'),
        value: instructor,
        required: true,
        onSave: (value) => instructor = value,
      ),
      campusTextField(
        context,
        label: context.tr('کلاس پیش‌فرض', 'Default room'),
        value: room,
        onSave: (value) => room = value,
      ),
      DropdownButtonFormField<int>(
        initialValue: credits,
        decoration: InputDecoration(
          labelText: context.tr('تعداد واحد', 'Credits'),
        ),
        items: [
          for (var count = 1; count <= 6; count++)
            DropdownMenuItem(value: count, child: Text(context.digits(count))),
        ],
        onChanged: (value) => credits = value!,
      ),
      Text(context.tr('رنگ درس', 'Course color')),
      Wrap(
        spacing: 6,
        children: [
          for (final (index, swatch) in colors.indexed)
            IconButton(
              tooltip: context.tr(
                'رنگ ${context.digits(index + 1)}',
                'Color ${index + 1}',
              ),
              onPressed: () => setState(() => color = swatch),
              icon: Icon(
                color == swatch ? Icons.check_circle : Icons.circle,
                color: Color(swatch),
              ),
            ),
        ],
      ),
    ],
    save: () {
      final store = context.campus;
      return context.saveCampus(
        () => store.edit((data) {
          if (data.active?.id != widget.termId) {
            throw StateError('Inactive semester.');
          }
          final old = widget.existing;
          final revised = Course(
            old?.id ?? data.allocate(),
            widget.termId,
            title,
            code,
            instructor,
            credits,
            color,
            room: room,
            english: old?.title == title ? old?.english : null,
            instructorEn: old?.instructor == instructor
                ? old?.instructorEn
                : null,
          );
          final index = data.courses.indexWhere(
            (course) => course.id == revised.id,
          );
          if (index < 0) {
            data.courses.add(revised);
          } else {
            data.courses[index] = revised;
          }
        }),
      );
    },
  );
}
