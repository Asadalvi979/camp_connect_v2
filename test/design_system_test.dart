import 'package:camp_connect_v2/design/campus_shell.dart';

import 'dart:async';

import 'package:camp_connect_v2/features/identity_gate.dart';
import 'package:camp_connect_v2/features/ui_components.dart';
import 'package:camp_connect_v2/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Home text and status labels meet normal-text contrast', () {
    for (final pair in [
      (Colors.white, CampusColors.primary),
      (CampusColors.ink, CampusColors.background),
      (CampusColors.muted, Colors.white),
      (CampusColors.primary, CampusColors.tint),
      (CampusColors.onApricot, CampusColors.apricot),
      (CampusColors.positive, CampusColors.positiveBackground),
      (CampusColors.warning, CampusColors.warningBackground),
      (CampusColors.danger, CampusColors.dangerBackground),
    ]) {
      final values = [pair.$1.computeLuminance(), pair.$2.computeLuminance()]
        ..sort();
      final contrast = (values.last + 0.05) / (values.first + 0.05);
      expect(
        contrast,
        greaterThanOrEqualTo(4.5),
        reason: '${pair.$1} on ${pair.$2}',
      );
    }
  });
  testWidgets(
    'Native routing follows live identity and removes pushed private pages on suspension',
    (tester) async {
      final accounts = StreamController<Map<String, dynamic>?>();
      addTearDown(accounts.close);
      await tester.pumpWidget(
        MaterialApp(
          home: IdentityGate(
            accounts: accounts.stream,
            onLogout: () {},
            workspace: (admin, account) => Builder(
              builder: (context) => TextButton(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => const Text('Private page'),
                  ),
                ),
                child: Text(admin ? 'Admin workspace' : account['status']),
              ),
            ),
          ),
        ),
      );
      for (final role in ['Student', 'Alumni', 'Unrecognized', 'Admin']) {
        accounts.add({'category': role, 'status': 'Active'});
        await tester.pumpAndSettle();
        expect(
          find.text('Admin workspace'),
          role == 'Admin' ? findsOneWidget : findsNothing,
        );
      }
      await tester.tap(find.text('Admin workspace'));
      await tester.pumpAndSettle();
      expect(find.text('Private page'), findsOneWidget);
      accounts.add({
        'category': 'Admin',
        'status': 'Suspended',
        'identityEpoch': 1,
      });
      await tester.pumpAndSettle();
      expect(find.text('Suspended'), findsOneWidget);
      expect(find.text('Private page'), findsNothing);
      accounts.add(null);
      await tester.pumpAndSettle();
      expect(find.text('Account access unavailable.'), findsOneWidget);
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
        if (width < 360) {
          expect(find.text('Groups'), findsOneWidget);
          expect(find.byTooltip('Communities'), findsOneWidget);
        }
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
