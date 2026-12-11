typedef Json = Map<String, Object?>;

List<T> readList<T>(Object? raw, T Function(Json) decode) => (raw as List)
    .map((entry) => decode(Map<String, Object?>.from(entry as Map)))
    .toList();

DateTime decodeDate(Object? raw) => DateTime.parse(raw as String).toLocal();

DateTime dateOnly(DateTime date) => DateTime(date.year, date.month, date.day);

DateTime relativeDay(DateTime date, int delta) =>
    DateTime(date.year, date.month, date.day + delta);

bool sameDay(DateTime left, DateTime right) =>
    dateOnly(left) == dateOnly(right);

class Semester {
  Semester(
    this.id,
    this.title,
    this.starts,
    this.ends, {
    this.english,
    this.archived = false,
    this.gpa,
  });
  final int id;
  String title;
  String? english;
  DateTime starts;
  DateTime ends;
  bool archived;
  double? gpa;

  factory Semester.fromJson(Json j) => Semester(
    j['id'] as int,
    j['title'] as String,
    decodeDate(j['starts']),
    decodeDate(j['ends']),
    english: j['english'] as String?,
    archived: j['archived'] as bool,
    gpa: (j['gpa'] as num?)?.toDouble(),
  );

  Json toJson() => {
    'id': id,
    'title': title,
    'english': english,
    'starts': starts.toIso8601String(),
    'ends': ends.toIso8601String(),
    'archived': archived,
    'gpa': gpa,
  };
}

class Course {
  Course(
    this.id,
    this.semesterId,
    this.title,
    this.code,
    this.instructor,
    this.credits,
    this.color, {
    this.english,
    this.instructorEn,
    this.room = '',
  });
  final int id;
  final int semesterId;
  final String title;
  final String? english;
  final String code;
  final String instructor;
  final String? instructorEn;
  final int credits;
  final int color;
  final String room;

  factory Course.fromJson(Json j) => Course(
    j['id'] as int,
    j['semesterId'] as int,
    j['title'] as String,
    j['code'] as String,
    j['instructor'] as String,
    j['credits'] as int,
    j['color'] as int,
    english: j['english'] as String?,
    instructorEn: j['instructorEn'] as String?,
    room: j['room'] as String,
  );

  Json toJson() => {
    'id': id,
    'semesterId': semesterId,
    'title': title,
    'english': english,
    'code': code,
    'instructor': instructor,
    'instructorEn': instructorEn,
    'credits': credits,
    'color': color,
    'room': room,
  };
}

class Meeting {
  Meeting(
    this.id,
    this.courseId,
    this.anchor,
    this.startMinute,
    this.endMinute,
    this.room, {
    this.weekly = true,
    this.topic = '',
    this.topicEn,
  });
  final int id;
  final int courseId;
  final DateTime anchor;
  final int startMinute;
  final int endMinute;
  final String room;
  final bool weekly;
  final String topic;
  final String? topicEn;

  bool occursOn(DateTime day) =>
      weekly ? day.weekday == anchor.weekday : sameDay(anchor, day);

  bool overlaps(Meeting other) {
    if (startMinute >= other.endMinute || other.startMinute >= endMinute) {
      return false;
    }
    if (!weekly && !other.weekly) return sameDay(anchor, other.anchor);
    return anchor.weekday == other.anchor.weekday;
  }

  factory Meeting.fromJson(Json j) => Meeting(
    j['id'] as int,
    j['courseId'] as int,
    decodeDate(j['anchor']),
    j['startMinute'] as int,
    j['endMinute'] as int,
    j['room'] as String,
    weekly: j['weekly'] as bool,
    topic: j['topic'] as String,
    topicEn: j['topicEn'] as String?,
  );

  Json toJson() => {
    'id': id,
    'courseId': courseId,
    'anchor': anchor.toIso8601String(),
    'startMinute': startMinute,
    'endMinute': endMinute,
    'room': room,
    'weekly': weekly,
    'topic': topic,
    'topicEn': topicEn,
  };
}

class CheckItem {
  CheckItem(this.title, {this.english, this.done = false});
  final String title;
  final String? english;
  bool done;

  factory CheckItem.fromJson(Json j) => CheckItem(
    j['title'] as String,
    english: j['english'] as String?,
    done: j['done'] as bool,
  );

  Json toJson() => {'title': title, 'english': english, 'done': done};
}

class DeadlineExtension {
  DeadlineExtension(this.deadline, this.recordedAt, this.reason);
  final DateTime deadline;
  final DateTime recordedAt;
  final String reason;

  factory DeadlineExtension.fromJson(Json j) => DeadlineExtension(
    decodeDate(j['deadline']),
    decodeDate(j['recordedAt']),
    j['reason'] as String,
  );

  Json toJson() => {
    'deadline': deadline.toIso8601String(),
    'recordedAt': recordedAt.toIso8601String(),
    'reason': reason,
  };
}

enum ItemKind { assignment, project, phase, exam, quiz, event }

enum ItemStatus { notStarted, inProgress, completed, overdue, extended }

enum EventCategory {
  academic,
  workshop,
  seminar,
  cultural,
  sports,
  personal,
  other,
}

enum ExamType { midterm, finalExam, quiz }

class AcademicItem {
  AcademicItem(
    this.id,
    this.kind,
    this.title, {
    this.english,
    this.courseId,
    this.parentId,
    this.date,
    this.description = '',
    this.place = '',
    this.organizer = '',
    this.seat = '',
    this.category = EventCategory.other,
    this.examType = ExamType.midterm,
    this.complete = false,
    this.prep = 0,
    this.remindMinutes,
    this.poster,
    List<CheckItem>? checklist,
    List<DeadlineExtension>? extensions,
  }) : checklist = checklist ?? [],
       extensions = extensions ?? [];

  final int id;
  final ItemKind kind;
  String title;
  String? english;
  final int? courseId;
  final int? parentId;
  DateTime? date;
  String description;
  String place;
  String organizer;
  String seat;
  EventCategory category;
  ExamType examType;
  bool complete;
  int prep;
  int? remindMinutes;
  String? poster;
  List<CheckItem> checklist;
  final List<DeadlineExtension> extensions;

  DateTime? get due => extensions.isEmpty ? date : extensions.last.deadline;
  int get checked => checklist.where((item) => item.done).length;
  double get progress =>
      checklist.isEmpty ? (complete ? 1 : 0) : checked / checklist.length;

  ItemStatus statusAt(DateTime now) {
    if (complete) return ItemStatus.completed;
    if (due != null && now.isAfter(due!)) return ItemStatus.overdue;
    if (extensions.isNotEmpty) return ItemStatus.extended;
    return checked > 0 ? ItemStatus.inProgress : ItemStatus.notStarted;
  }

  factory AcademicItem.fromJson(Json j) => AcademicItem(
    j['id'] as int,
    ItemKind.values.byName(j['kind'] as String),
    j['title'] as String,
    english: j['english'] as String?,
    courseId: j['courseId'] as int?,
    parentId: j['parentId'] as int?,
    date: j['date'] == null ? null : decodeDate(j['date']),
    description: j['description'] as String,
    place: j['place'] as String,
    organizer: j['organizer'] as String,
    seat: j['seat'] as String,
    category: EventCategory.values.byName(j['category'] as String),
    examType: ExamType.values.byName(j['examType'] as String),
    complete: j['complete'] as bool,
    prep: j['prep'] as int,
    remindMinutes: j['remindMinutes'] as int?,
    poster: j['poster'] as String?,
    checklist: readList(j['checklist'], CheckItem.fromJson),
    extensions: readList(j['extensions'], DeadlineExtension.fromJson),
  );

  Json toJson() => {
    'id': id,
    'kind': kind.name,
    'title': title,
    'english': english,
    'courseId': courseId,
    'parentId': parentId,
    'date': date?.toIso8601String(),
    'description': description,
    'place': place,
    'organizer': organizer,
    'seat': seat,
    'category': category.name,
    'examType': examType.name,
    'complete': complete,
    'prep': prep,
    'remindMinutes': remindMinutes,
    'poster': poster,
    'checklist': checklist.map((entry) => entry.toJson()).toList(),
    'extensions': extensions.map((entry) => entry.toJson()).toList(),
  };
}

class StudentSettings {
  static const defaultName = 'محمد جعفری پور';
  static const defaultEnglishName = 'Mohammad Jafaripour';
  static const defaultGpa = 16.74;
  static const currentProfileDefaultsVersion = 1;

  StudentSettings({
    this.name = defaultName,
    this.english = defaultEnglishName,
    this.major = 'مهندسی کامپیوتر',
    this.faculty = 'دانشکده مهندسی کامپیوتر',
    this.number = '401105797',
    this.gpa = defaultGpa,
    this.avatar,
    this.locale = 'fa',
    this.theme = 'light',
    this.onboarded = false,
    this.weekStart = DateTime.saturday,
    this.alerts = false,
    this.reminderMinutes = 60,
    this.profileDefaultsVersion = currentProfileDefaultsVersion,
  });
  String name;
  String? english;
  String major;
  String faculty;
  String number;
  double? gpa;
  String? avatar;
  String locale;
  String theme;
  bool onboarded;
  int weekStart;
  bool alerts;
  int reminderMinutes;
  int profileDefaultsVersion;

  bool migrateProfileDefaults() {
    if (profileDefaultsVersion >= currentProfileDefaultsVersion) return false;
    if (name == 'حسین احمدی' && english == 'Hossein Ahmadi') {
      name = defaultName;
      english = defaultEnglishName;
      if (gpa == 18.45) gpa = defaultGpa;
    }
    profileDefaultsVersion = currentProfileDefaultsVersion;
    return true;
  }

  factory StudentSettings.fromJson(Json j) => StudentSettings(
    name: j['name'] as String,
    english: j['english'] as String?,
    major: j['major'] as String,
    faculty: j['faculty'] as String,
    number: j['number'] as String,
    gpa: (j['gpa'] as num?)?.toDouble(),
    avatar: j['avatar'] as String?,
    locale: j['locale'] as String,
    theme: j['theme'] as String,
    onboarded: j['onboarded'] as bool,
    weekStart: j['weekStart'] as int,
    alerts: j['alerts'] as bool,
    reminderMinutes: j['reminderMinutes'] as int,
    profileDefaultsVersion: j['profileDefaultsVersion'] as int? ?? 0,
  );

  Json toJson() => {
    'name': name,
    'english': english,
    'major': major,
    'faculty': faculty,
    'number': number,
    'gpa': gpa,
    'avatar': avatar,
    'locale': locale,
    'theme': theme,
    'onboarded': onboarded,
    'weekStart': weekStart,
    'alerts': alerts,
    'reminderMinutes': reminderMinutes,
    'profileDefaultsVersion': profileDefaultsVersion,
  };
}

class CampusData {
  CampusData({
    required this.settings,
    required this.semesters,
    required this.courses,
    required this.meetings,
    required this.items,
    required this.nextId,
  });
  static const version = 1;
  final StudentSettings settings;
  final List<Semester> semesters;
  final List<Course> courses;
  final List<Meeting> meetings;
  final List<AcademicItem> items;
  int nextId;

  int allocate() => nextId++;
  Semester? get active => semesters.where((term) => !term.archived).firstOrNull;
  Iterable<Course> coursesIn(int? term) =>
      courses.where((course) => course.semesterId == term);
  Course? course(int? id) =>
      courses.where((course) => course.id == id).firstOrNull;
  AcademicItem? item(int? id) =>
      items.where((item) => item.id == id).firstOrNull;
  Iterable<AcademicItem> itemsFor(int id) =>
      items.where((item) => item.courseId == id);
  Iterable<AcademicItem> phasesFor(int id) =>
      items.where((item) => item.parentId == id);
  Iterable<AcademicItem> get activeItems => items.where(
    (item) =>
        item.kind == ItemKind.event ||
        course(item.courseId)?.semesterId == active?.id,
  );

  Iterable<Meeting> meetingsOn(DateTime day) {
    final term = active;
    if (term == null ||
        dateOnly(day).isBefore(term.starts) ||
        dateOnly(day).isAfter(term.ends)) {
      return [];
    }
    return meetings.where(
      (meeting) =>
          course(meeting.courseId)?.semesterId == term.id &&
          meeting.occursOn(day),
    );
  }

  bool isArchived(int? courseId) =>
      courseId != null && course(courseId)?.semesterId != active?.id;

  void removeCourse(int id) {
    courses.removeWhere((course) => course.id == id);
    meetings.removeWhere((meeting) => meeting.courseId == id);
    items.removeWhere((item) => item.courseId == id);
  }

  void removeItem(int id) =>
      items.removeWhere((item) => item.id == id || item.parentId == id);

  factory CampusData.fromJson(Json j) {
    if (j['app'] != 'CampusLife' || j['version'] != version) {
      throw const FormatException('Unsupported CampusLife file version.');
    }
    final data = CampusData(
      settings: StudentSettings.fromJson(
        Map<String, Object?>.from(j['settings'] as Map),
      ),
      semesters: readList(j['semesters'], Semester.fromJson),
      courses: readList(j['courses'], Course.fromJson),
      meetings: readList(j['meetings'], Meeting.fromJson),
      items: readList(j['items'], AcademicItem.fromJson),
      nextId: j['nextId'] as int,
    );
    data.validate();
    return data;
  }

  Json toJson() => {
    'app': 'CampusLife',
    'version': version,
    'settings': settings.toJson(),
    'semesters': semesters.map((entry) => entry.toJson()).toList(),
    'courses': courses.map((entry) => entry.toJson()).toList(),
    'meetings': meetings.map((entry) => entry.toJson()).toList(),
    'items': items.map((entry) => entry.toJson()).toList(),
    'nextId': nextId,
  };

  void validate() {
    final known = <int>{};
    void register(int id) {
      if (id < 1 || id >= nextId || !known.add(id)) {
        throw const FormatException('Invalid record ID.');
      }
    }

    if (nextId < 1 ||
        nextId > 2147483647 ||
        !['fa', 'en'].contains(settings.locale) ||
        !['light', 'dark', 'system'].contains(settings.theme) ||
        settings.weekStart < 1 ||
        settings.weekStart > 7 ||
        settings.reminderMinutes < 0 ||
        (settings.gpa != null && (settings.gpa! < 0 || settings.gpa! > 20)) ||
        semesters.where((term) => !term.archived).length > 1) {
      throw const FormatException('Invalid CampusLife settings.');
    }
    final terms = <int>{};
    for (final term in semesters) {
      register(term.id);
      terms.add(term.id);
      if (term.ends.isBefore(term.starts) || term.title.trim().isEmpty) {
        throw const FormatException('Invalid semester.');
      }
    }
    final classes = <int>{};
    for (final course in courses) {
      register(course.id);
      classes.add(course.id);
      if (!terms.contains(course.semesterId) ||
          course.credits < 1 ||
          course.credits > 6 ||
          course.title.trim().isEmpty) {
        throw const FormatException('Invalid course.');
      }
    }
    for (final meeting in meetings) {
      register(meeting.id);
      if (!classes.contains(meeting.courseId) ||
          meeting.startMinute < 0 ||
          meeting.endMinute > 1439 ||
          meeting.startMinute >= meeting.endMinute) {
        throw const FormatException('Invalid class session.');
      }
    }
    final projects = {
      for (final item in items.where((item) => item.kind == ItemKind.project))
        item.id: item.courseId,
    };
    for (final item in items) {
      register(item.id);
      final isEvent = item.kind == ItemKind.event;
      if ((isEvent
              ? item.courseId != null
              : !classes.contains(item.courseId)) ||
          (item.kind == ItemKind.phase
              ? projects[item.parentId] != item.courseId
              : item.parentId != null) ||
          (item.kind != ItemKind.project && item.date == null) ||
          item.title.trim().isEmpty ||
          item.prep < 0 ||
          item.prep > 100 ||
          (item.remindMinutes != null && item.remindMinutes! < -1)) {
        throw const FormatException('Invalid activity.');
      }
      var deadline = item.date;
      for (final extension in item.extensions) {
        if (item.kind != ItemKind.assignment ||
            deadline == null ||
            !extension.deadline.isAfter(deadline)) {
          throw const FormatException('Invalid deadline history.');
        }
        deadline = extension.deadline;
      }
    }
  }
}
