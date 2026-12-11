import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'deadlines.dart';
import 'mock_data.dart';
import 'models.dart';

const campusPlatform = MethodChannel('ir.sharif.mp.s401105797/campuslife');

abstract interface class CampusStorage {
  Future<String?> read();
  Future<void> write(String text);
}

class FileCampusStorage implements CampusStorage {
  FileCampusStorage(this.file);
  final File file;

  static Future<FileCampusStorage> open() async {
    final filename = await campusPlatform.invokeMethod<String>('dataPath');
    if (filename == null) {
      throw StateError('CampusLife storage is unavailable.');
    }
    return FileCampusStorage(File(filename));
  }

  @override
  Future<String?> read() async =>
      await file.exists() ? file.readAsString() : null;

  @override
  Future<void> write(String text) async {
    final pending = File('${file.path}.pending');
    await pending.writeAsString(text, flush: true);
    await pending.rename(file.path);
  }
}

class MemoryCampusStorage implements CampusStorage {
  String? _text;

  @override
  Future<String?> read() async => _text;

  @override
  Future<void> write(String text) async => _text = text;
}

class CampusStore extends ChangeNotifier {
  CampusStore(this.storage, {DateTime Function()? clock})
    : now = clock ?? DateTime.now;

  final CampusStorage storage;
  final DateTime Function() now;
  late CampusData _data;
  DeadlineOverview? _deadlines;
  final deadlineClock = ValueNotifier(0);
  Future<void> _pending = Future.value();

  CampusData get data => _data;

  DeadlineOverview get deadlines {
    final time = now();
    final cached = _deadlines;
    if (cached != null && cached.isCurrent(time)) return cached;
    return _deadlines = DeadlineOverview(_data, time);
  }

  void tickDeadlines() => deadlineClock.value++;

  @override
  void dispose() {
    deadlineClock.dispose();
    super.dispose();
  }

  Future<void> load() async {
    final text = await storage.read();
    _deadlines = null;
    if (text == null) {
      final mock = makeMockData(now());
      await storage.write(jsonEncode(mock.toJson()));
      _data = mock;
      return;
    }
    final saved = decode(text);
    if (saved.settings.migrateProfileDefaults()) {
      await storage.write(jsonEncode(saved.toJson()));
    }
    _data = saved;
  }

  static CampusData decode(String text) =>
      CampusData.fromJson(Map<String, Object?>.from(jsonDecode(text) as Map));

  String export() => const JsonEncoder.withIndent(
    '  ',
  ).convert({...data.toJson(), 'exportedAt': now().toUtc().toIso8601String()});

  Future<void> edit(void Function(CampusData) update) => _write(() {
    final copy = CampusData.fromJson(data.toJson());
    update(copy);
    return copy;
  });

  Future<void> restore(String text) => _write(() {
    final restored = decode(text);
    restored.settings.migrateProfileDefaults();
    return restored;
  });

  Future<void> _write(CampusData Function() prepare) {
    final operation = _pending.then((_) async {
      final next = prepare();
      next.validate();
      await storage.write(jsonEncode(next.toJson()));
      _data = next;
      _deadlines = null;
      notifyListeners();
    });
    _pending = operation.then<void>(
      (_) {},
      onError: (Object _, StackTrace _) {},
    );
    return operation;
  }
}
