import 'package:camp_connect_v2/features/campus_links.dart';
import 'package:camp_connect_v2/features/project_presentation.dart';
import 'package:camp_connect_v2/features/academic_document.dart';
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
  });

  test('FR-040 resources accept bounded document names and reject external links', () {
    expect(academicFormat('campus.pdf',10000000),'pdf');
    expect(academicFormat('campus.pdf',10000001),isNull);
    expect(academicFormat('seminar.PPTX',9999999),'pptx');
    expect(academicFormat('https://drive.google.com/open?id=example',1),isNull);
    expect(academicFormat('slides.pptm',40),isNull);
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
