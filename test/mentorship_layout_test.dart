import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:camp_connect_v2/features/mentorship.dart';

void main() {
  testWidgets('Mentor actions follow the current viewer relationship', (
    tester,
  ) async {
    for (final entry in {
      'Pending': 'View my request',
      'Accepted': 'View mentorship',
    }.entries) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MentorCard(
              mentor: {
                'name': 'Graduate reviewer',
                'available': false,
                'canRequest': false,
                'relationshipId': 'existing',
                'relationshipState': entry.key,
              },
            ),
          ),
        ),
      );
      expect(find.text(entry.value), findsOneWidget);
      expect(find.text('Request mentorship'), findsNothing);
    }
  });
  for (final width in [320.0, 360.0, 390.0, 768.0, 1440.0]) {
    testWidgets('Mentor card supports large text and long names at $width', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: TextScaler.linear(2),
                disableAnimations: true,
              ),
              child: Scaffold(
                body: ListView(
                  children: [
                    MentorCard(
                      mentor: {
                        'name': 'Samina Abdur Rehman Siddiqui',
                        'department': 'Department of Computing',
                        'degree': 'Software Engineering',
                        'jobTitle': 'Senior software engineer',
                        'available': false,
                        'canRequest': false,
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      expect(find.text('Unavailable for new requests'), findsOneWidget);
      expect(find.text('Request mentorship'), findsNothing);
      expect(find.text('View profile'), findsOneWidget);
    });
  }
}
