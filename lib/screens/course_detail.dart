import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../data/models.dart';
import '../dates.dart';
import '../design.dart';
import '../forms.dart';
import 'courses.dart';
import 'items.dart';
import 'timetable.dart';

class CourseDetailPage extends StatelessWidget {
  const CourseDetailPage({
    required this.courseId,
    this.initialTab = 1,
    super.key,
  });
  final int courseId;
  final int initialTab;

  @override
  Widget build(BuildContext context) {
    final store = context.campus;
    final data = store.data;
    final course = data.course(courseId);
    if (course == null) {
      return Scaffold(
        appBar: AppBar(),
        body: CampusEmpty(
          title: context.tr('درس پیدا نشد.', 'Course not found.'),
        ),
      );
    }
    final archived = data.isArchived(courseId);
    final items = data.itemsFor(courseId);
    final sessions = data.meetings.where(
      (meeting) => meeting.courseId == courseId,
    );
    final tabs = [
      context.tr('نمای کلی', 'Overview'),
      context.tr('تمرین‌ها', 'Assignments'),
      context.tr('پروژه‌ها', 'Projects'),
      context.tr('آزمون‌ها', 'Exams'),
    ];
    return DefaultTabController(
      length: tabs.length,
      initialIndex: initialTab,
      child: Scaffold(
        appBar: AppBar(
          title: CampusTitle(
            courseTitle(context, course),
            subtitle: '${course.code} • ${teacherName(context, course)}',
          ),
          bottom: TabBar(
            isScrollable:
                MediaQuery.sizeOf(context).width < 360 ||
                MediaQuery.textScalerOf(context).scale(14) > 17,
            tabs: tabs
                .map(
                  (label) => Tab(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                )
                .toList(),
          ),
          actions: [
            if (!archived)
              PopupMenuButton<String>(
                onSelected: (value) async {
                  if (value == 'edit') {
                    await openCampusForm(
                      context,
                      CourseForm(termId: course.semesterId, existing: course),
                    );
                    return;
                  }
                  final confirmed = await confirmCampus(
                    context,
                    context.tr('حذف درس؟', 'Delete course?'),
                    context.tr(
                      'جلسه‌ها و فعالیت‌های این درس هم حذف می‌شوند.',
                      'The sessions and activities for this course will also be deleted.',
                    ),
                    context.tr('حذف', 'Delete'),
                  );
                  if (!confirmed || !context.mounted) return;
                  if (await context.saveCampus(
                        () => store.edit((data) => data.removeCourse(courseId)),
                      ) &&
                      context.mounted) {
                    Navigator.pop(context);
                  }
                },
                itemBuilder: (_) => [
                  PopupMenuItem(
                    value: 'edit',
                    child: Text(context.tr('ویرایش درس', 'Edit course')),
                  ),
                  PopupMenuItem(
                    value: 'delete',
                    child: Text(context.tr('حذف درس', 'Delete course')),
                  ),
                ],
              ),
          ],
        ),
        body: TabBarView(
          children: [
            CampusList(
              children: [
                CampusCard(
                  child: Row(
                    children: [
                      IconTile(
                        Icons.school_outlined,
                        color: Color(course.color),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              teacherName(context, course),
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              context.tr(
                                '${context.digits(course.credits)} واحد',
                                '${course.credits} credits',
                              ),
                            ),
                            if (course.room.isNotEmpty)
                              Text(
                                context.tr(
                                  'کلاس پیش‌فرض ${context.digits(course.room)}',
                                  'Default room ${course.room}',
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                SectionTitle(
                  context.tr('جلسه‌های درس', 'Class sessions'),
                  action: archived
                      ? null
                      : IconButton(
                          tooltip: context.tr('افزودن جلسه', 'Add session'),
                          icon: const Icon(Icons.add),
                          onPressed: () => openCampusForm(
                            context,
                            SessionForm(
                              initialDate: store.now(),
                              initialCourse: courseId,
                            ),
                          ),
                        ),
                ),
                for (final meeting in sessions)
                  CampusCard(
                    onTap: archived
                        ? null
                        : () => openCampusForm(
                            context,
                            SessionForm(
                              initialDate: store.now(),
                              existing: meeting,
                            ),
                          ),
                    child: Text(
                      '${context.weekdayName(meeting.anchor.weekday)} • ${context.minuteLabel(meeting.startMinute)} – ${context.minuteLabel(meeting.endMinute)} • ${context.digits(meeting.room)}',
                    ),
                  ),
                if (sessions.isEmpty)
                  CampusEmpty(
                    title: context.tr('جلسه‌ای ثبت نشده است.', 'No sessions.'),
                  ),
              ],
            ),
            for (final kind in [
              ItemKind.assignment,
              ItemKind.project,
              ItemKind.exam,
            ])
              _CourseActivities(
                kind: kind,
                courseId: courseId,
                archived: archived,
                items: items
                    .where(
                      (item) =>
                          item.kind == kind ||
                          (kind == ItemKind.exam && item.kind == ItemKind.quiz),
                    )
                    .toList(),
              ),
          ],
        ),
      ),
    );
  }
}

class _CourseActivities extends StatelessWidget {
  const _CourseActivities({
    required this.kind,
    required this.courseId,
    required this.archived,
    required this.items,
  });
  final ItemKind kind;
  final int courseId;
  final bool archived;
  final List<AcademicItem> items;

  @override
  Widget build(BuildContext context) => CampusList(
    children: [
      if (!archived)
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: OutlinedButton.icon(
            icon: const Icon(Icons.add),
            label: Text(
              context.tr(
                'افزودن ${context.kindLabel(kind)}',
                'Add ${context.kindLabel(kind).toLowerCase()}',
              ),
            ),
            onPressed: () => openCampusForm(
              context,
              AcademicForm(kind: kind, courseId: courseId),
            ),
          ),
        ),
      if (items.isEmpty)
        CampusEmpty(
          title: context.tr('فعالیتی ثبت نشده است.', 'No activities.'),
          icon: itemIcon(kind),
        ),
      for (final item in items)
        if (kind == ItemKind.assignment)
          AssignmentPanel(item, readOnly: archived)
        else
          ActivityTile(item),
    ],
  );
}
