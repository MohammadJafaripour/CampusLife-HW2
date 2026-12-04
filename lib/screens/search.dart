import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../data/models.dart';
import '../dates.dart';
import '../design.dart';
import '../forms.dart';
import 'agenda_views.dart';
import 'courses.dart';
import 'items.dart';

enum _SearchScope { all, coursework, courses, projects, assessments, events }

class GlobalSearchPage extends StatefulWidget {
  const GlobalSearchPage({super.key});

  @override
  State<GlobalSearchPage> createState() => _GlobalSearchPageState();
}

class _GlobalSearchPageState extends State<GlobalSearchPage> {
  String query = '';
  _SearchScope filter = _SearchScope.all;

  String normalized(String text) =>
      asciiDigits(text.toLowerCase().trim())
          .replaceAll('ي', 'ی')
          .replaceAll('ك', 'ک')
          .replaceAll('‌', ' ');
  bool matches(Iterable<Object?> fields) =>
      normalized(fields.whereType<String>().join(' '))
          .contains(normalized(query));

  @override
  Widget build(BuildContext context) {
    final store = context.campus;
    final data = store.data;
    final courses = data.coursesIn(data.active?.id);
    final results = <Widget>[];
    if (query.trim().isNotEmpty) {
      if (filter == _SearchScope.all || filter == _SearchScope.courses) {
        for (final course in courses.where(
          (course) => matches([
            course.title,
            course.english,
            course.code,
            course.instructor,
            course.instructorEn,
          ]),
        )) {
          results.add(CourseCard(course));
        }
      }
      for (final item in data.activeItems) {
        final accepted = switch (filter) {
          _SearchScope.all => true,
          _SearchScope.coursework => item.kind == ItemKind.assignment,
          _SearchScope.courses => false,
          _SearchScope.projects => [
            ItemKind.project,
            ItemKind.phase,
          ].contains(item.kind),
          _SearchScope.assessments => [
            ItemKind.exam,
            ItemKind.quiz,
          ].contains(item.kind),
          _SearchScope.events => item.kind == ItemKind.event,
        };
        if (accepted &&
            matches([item.title, item.english, item.description, item.place])) {
          results.add(ActivityTile(item));
        }
      }
      if (filter == _SearchScope.all) {
        for (final meeting in data.meetings) {
          final course = data.course(meeting.courseId);
          if (course == null ||
              course.semesterId != data.active?.id ||
              !matches([
                course.title,
                course.english,
                meeting.room,
                meeting.topic,
                meeting.topicEn,
              ])) {
            continue;
          }
          results.add(
            CampusCard(
              onTap: () => openCampusPage(
                context,
                MeetingPage(meeting.id, meeting.anchor),
              ),
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const IconTile(Icons.class_outlined),
                title: Text(
                  meeting.topic.isEmpty
                      ? courseTitle(context, course)
                      : context.persian
                      ? meeting.topic
                      : meeting.topicEn ?? meeting.topic,
                ),
                subtitle: Text(
                  '${context.weekdayName(meeting.anchor.weekday)} • ${context.minuteLabel(meeting.startMinute)}',
                ),
              ),
            ),
          );
        }
      }
    }
    return Scaffold(
      appBar: AppBar(
        title: CampusTitle(
          context.tr('جستجوی سراسری', 'Global search'),
          subtitle: context.tr(
            'دروس، تمرین‌ها و آزمون‌ها',
            'Courses, assignments and assessments',
          ),
        ),
      ),
      body: CampusList(
        children: [
          TextField(
            autofocus: true,
            onChanged: (value) => setState(() => query = value),
            decoration: InputDecoration(
              hintText: context.tr('جستجو…', 'Search…'),
              prefixIcon: const Icon(Icons.search),
            ),
          ),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final (option, label) in [
                (_SearchScope.all, context.tr('همه', 'All')),
                (
                  _SearchScope.coursework,
                  context.tr('تمرین‌ها', 'Assignments'),
                ),
                (_SearchScope.courses, context.tr('دروس', 'Courses')),
                (_SearchScope.projects, context.tr('پروژه‌ها', 'Projects')),
                (
                  _SearchScope.assessments,
                  context.tr('آزمون‌ها', 'Assessments'),
                ),
                (_SearchScope.events, context.tr('رویدادها', 'Events')),
              ])
                FilterChip(
                  label: Text(label),
                  selected: filter == option,
                  onSelected: (_) => setState(() => filter = option),
                ),
            ],
          ),
          ...results,
          if (results.isEmpty)
            CampusEmpty(
              icon: Icons.search_off_outlined,
              title: query.trim().isEmpty
                  ? context.tr(
                      'عنوان درس یا فعالیت را وارد کنید.',
                      'Enter a course or activity title.',
                    )
                  : context.tr('نتیجه‌ای پیدا نشد.', 'No results found.'),
            ),
        ],
      ),
    );
  }
}
