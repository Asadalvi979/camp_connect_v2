import 'package:camp_connect_v2/design/campus_shell.dart';
import 'package:camp_connect_v2/features/campus_workspace.dart';
import 'package:camp_connect_v2/features/ui_components.dart';
import 'package:camp_connect_v2/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'Native administrator is stopped before any Firebase data access',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: campusTheme(),
          home: CampusWorkspace(admin: true, onLogout: () async {}),
        ),
      );
      expect(find.text('Use the web administration area'), findsOneWidget);
      expect(find.text('Campus administration'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'Shell changes navigation and retains long content at large text scale',
    (tester) async {
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      for (final width in [320.0, 390.0, 768.0, 1440.0]) {
        tester.view.physicalSize = Size(width, 900);
        tester.view.devicePixelRatio = 1;
        await tester.pumpWidget(
          MaterialApp(
            theme: campusTheme(),
            home: MediaQuery(
              data: MediaQueryData(
                size: Size(width, 900),
                textScaler: TextScaler.linear(1.5),
              ),
              child: CampusShell(
                title: 'Communities',
                onLogout: () {},
                name: 'A campus member with a long name',
                role: 'Senior Student',
                destinations: [
                  for (final label in [
                    'Home',
                    'Communities',
                    'Explore',
                    'Messages',
                    'Profile',
                  ])
                    CampusDestination(
                      label,
                      Icons.home_outlined,
                      () {},
                      selected: label == 'Communities',
                    ),
                ],
                child: CampusGrid(
                  children: List.generate(
                    4,
                    (_) => const Card(
                      child: Padding(
                        padding: EdgeInsets.all(20),
                        child: Text(
                          'A longer project description wraps naturally without clipping or a fixed card height.',
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'width $width');
        expect(
          find.byType(NavigationBar),
          width < 700 ? findsOneWidget : findsNothing,
        );
        expect(
          find.byType(NavigationRail),
          width >= 700 && width < 1100 ? findsOneWidget : findsNothing,
        );
      }
    },
  );
  testWidgets(
    'Authentication is scrollable in short desktop and password visibility works',
    (tester) async {
      tester.view.physicalSize = const Size(1000, 420);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(const MyApp());
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.byTooltip('Show password'));
      await tester.tap(find.byTooltip('Show password'));
      await tester.pump();
      expect(find.byTooltip('Hide password'), findsOneWidget);
    },
  );
}
