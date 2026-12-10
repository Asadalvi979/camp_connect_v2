import 'package:camp_connect_v2/features/campus_links.dart';
import 'package:camp_connect_v2/features/project_presentation.dart';
import 'package:camp_connect_v2/features/resource_presentation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('External destinations need a complete HTTPS address', () {
    for (final value in [
      null,
      17,
      '',
      '/project',
      'https:meeting',
      'http://example.org',
      'https://name@example.org',
      'https://two hosts.org',
    ]) {
      expect(campusHttpsLink(value), isNull, reason: '$value');
    }
    expect(
      campusHttpsLink(' https://campus.example/notes?q=joins#page '),
      Uri.parse('https://campus.example/notes?q=joins#page'),
    );
    expect(
      validDriveResource('https://drive.google.com/open?id=abcdef123456'),
      isTrue,
    );
    expect(
      validDriveResource(
        'https://drive.google.com/file/d/abcdef123456/view?usp=sharing',
      ),
      isTrue,
    );
    expect(
      validDriveResource('https://example.org/file/d/abcdef123456/view'),
      isFalse,
    );
  });

  testWidgets('Project details only offer buttons with usable destinations', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: ProjectOverview(
              data: {
                'title': 'Study Planner',
                'status': 'Open',
                'description': 'Campus scheduling',
                'roles': 'Design',
                'githubUrl': 'https://github.com/example/planner',
                'demoUrl': 'https:incomplete',
                'figmaUrl': '',
              },
            ),
          ),
        ),
      ),
    );
    expect(find.widgetWithText(OutlinedButton, 'GitHub'), findsOneWidget);
    expect(find.widgetWithText(OutlinedButton, 'Live demo'), findsNothing);
    expect(find.widgetWithText(OutlinedButton, 'Figma'), findsNothing);
  });
}
