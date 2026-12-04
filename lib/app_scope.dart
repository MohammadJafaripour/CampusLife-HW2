import 'package:flutter/material.dart';

import 'data/store.dart';
import 'design.dart';

class CampusScope extends InheritedNotifier<CampusStore> {
  const CampusScope({
    required CampusStore store,
    required super.child,
    super.key,
  }) : super(notifier: store);

  static CampusStore of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<CampusScope>()!.notifier!;
}

extension CampusContext on BuildContext {
  CampusStore get campus => CampusScope.of(this);

  Future<bool> saveCampus(Future<void> Function() operation) async {
    try {
      await operation();
      return true;
    } catch (_) {
      if (mounted) {
        showCampusMessage(
          tr(
            'ذخیره انجام نشد. دوباره تلاش کنید.',
            'Could not save. Please try again.',
          ),
        );
      }
      return false;
    }
  }

  void showCampusMessage(String message) =>
      ScaffoldMessenger.of(this).showSnackBar(SnackBar(content: Text(message)));
}
