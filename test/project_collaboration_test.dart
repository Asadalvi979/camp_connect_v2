import 'package:camp_connect_v2/design/campus_theme.dart';
import 'package:camp_connect_v2/features/project_presentation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'Project capacity uses the authorized count without a public roster',
    (tester) async {
      final project = {
        'title': 'Accessible campus walk',
        'status': 'Open',
        'capacity': 35,
        'memberCount': 10,
        'category': 'Research',
        'difficulty': 'Intermediate',
        'description': 'Study campus routes',
        'roles': 'Researcher',
        'skills': 'Mapping, Flutter',
        'outcome': 'An accessible route map',
        'duration': 'Six weeks',
        'admissions': true,
      };
      Future<void> show(Map<String, dynamic> d) => tester.pumpWidget(
        MaterialApp(
          theme: campusTheme(),
          home: Scaffold(
            body: SingleChildScrollView(child: ProjectOverview(data: d)),
          ),
        ),
      );
      await show(project);
      expect(find.text('10/35 members'), findsOneWidget);
      expect(find.text('25 open slots'), findsOneWidget);
      expect(find.text('An accessible route map'), findsOneWidget);
      expect(find.text('Expected duration · Six weeks'), findsOneWidget);
      await show({...project, 'admissions': false});
      expect(find.text('Applications closed'), findsOneWidget);
      expect(find.text('25 open slots'), findsNothing);
      await show({
        ...project,
        'capacity': 1,
        'memberCount': 1,
        'status': 'Team Full',
        'admissions': false,
      });
      expect(find.text('1/1 members'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
