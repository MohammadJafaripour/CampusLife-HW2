import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../design.dart';
import '../forms.dart';
import 'courses.dart';

class CourseDetailPage extends StatelessWidget {
  const CourseDetailPage({required this.courseId, super.key});
  final int courseId;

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
    return Scaffold(
      appBar: AppBar(
        title: CampusTitle(
          courseTitle(context, course),
          subtitle: '${course.code} • ${teacherName(context, course)}',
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
                  child: Text(context.tr('ویرایش', 'Edit')),
                ),
                PopupMenuItem(
                  value: 'delete',
                  child: Text(context.tr('حذف', 'Delete')),
                ),
              ],
            ),
        ],
      ),
      body: CampusList(
        children: [
          CampusCard(
            child: ListTile(
              leading: IconTile(
                Icons.school_outlined,
                color: Color(course.color),
              ),
              title: Text(teacherName(context, course)),
              subtitle: Text(
                context.tr(
                  '${context.digits(course.credits)} واحد • کلاس ${context.digits(course.room)}',
                  '${course.credits} credits • Room ${course.room}',
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
