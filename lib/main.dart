import 'package:flutter/material.dart';

void main() => runApp(const CampusLife());

class CampusLife extends StatelessWidget {
  const CampusLife({super.key});

  @override
  Widget build(BuildContext context) => const MaterialApp(
    title: 'CampusLife',
    home: Scaffold(body: Center(child: Text('CampusLife'))),
  );
}
