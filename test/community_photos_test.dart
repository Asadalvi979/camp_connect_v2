import 'dart:convert';
import 'dart:typed_data';

import 'package:camp_connect_v2/backend/campus_backend.dart';
import 'package:camp_connect_v2/features/community_composer.dart';
import 'package:camp_connect_v2/features/community_photos.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// Six 1x1 PNGs with different pixel values keep this test offline.
final pictures = <String>[
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAIAAACQd1PeAAAADElEQVR4nGNgYGYBAAAOAAgq0OO4AAAAAElFTkSuQmCC',
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAIAAACQd1PeAAAADElEQVR4nGPQZWYBAACVADWDejZBAAAAAElFTkSuQmCC',
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAIAAACQd1PeAAAADElEQVR4nGOIYmYBAAEcAGLjYl8LAAAAAElFTkSuQmCC',
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAIAAACQd1PeAAAADElEQVR4nGNoZ2YBAAGjAI+BDfdsAAAAAElFTkSuQmCC',
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAIAAACQd1PeAAAADElEQVR4nGPYwswCAAIqALwNCs5gAAAAAElFTkSuQmCC',
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAIAAACQd1PeAAAADElEQVR4nGN4yMwCAAKxAOmSKaIuAAAAAElFTkSuQmCC',
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('rejects oversized and unsupported files before upload', () async {
    for (final bytes in [
      Uint8List(5 * 1024 * 1024 + 1),
      Uint8List.fromList([71, 73, 70]),
    ]) {
      await expectLater(
        PostPhoto.read(XFile.fromData(bytes)),
        throwsA(isA<CampusException>()),
      );
    }
    expect(postPhotoPaths(null), isEmpty);
    expect(postPhotoPaths(['a', 'b']), ['a', 'b']);
  });

  testWidgets(
    'photo-only draft caps a six-file selection, reorders, removes and survives a retry',
    (tester) async {
      final files = pictures
          .map((p) => XFile.fromData(base64Decode(p), name: 'pixel.png'))
          .toList();
      List<PostPhoto> submitted = [];
      int tries = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                child: const Text('Compose'),
                onPressed: () => showDialog<bool>(
                  context: context,
                  builder: (_) => CommunityComposer(
                    heading: 'New post',
                    title: '',
                    submitLabel: 'Publish',
                    allowPhotos: true,
                    pickPhotos: () async => files,
                    onSubmit: (_, body, photos, progress) async {
                      expect(body, isEmpty);
                      tries++;
                      if (tries == 1) {
                        throw const CampusException(
                          'test',
                          'Upload interrupted.',
                        );
                      }
                      submitted = photos;
                    },
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Compose'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Publish'));
      await tester.pumpAndSettle();
      expect(
        find.text('Add a photo or write something first.'),
        findsOneWidget,
      );
      await tester.ensureVisible(find.text('Add photos (0/5)'));
      await tester.runAsync(() async {
        await tester.tap(find.text('Add photos (0/5)'));
        for (int i = 0; i < 100; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 15));
          await tester.pump();
          if (find.text('Add photos (5/5)').evaluate().isNotEmpty) break;
        }
      });
      await tester.pumpAndSettle();
      expect(find.text('Add photos (5/5)'), findsOneWidget);
      expect(
        find.textContaining('A post can have five photos'),
        findsOneWidget,
      );
      await tester.ensureVisible(find.byTooltip('Next photo'));
      await tester.tap(find.byTooltip('Next photo'));
      await tester.pumpAndSettle();
      expect(find.text('2 / 5'), findsOneWidget);
      await tester.tap(find.byTooltip('Move photo earlier'));
      await tester.pumpAndSettle();
      expect(find.text('1 / 5'), findsOneWidget);
      await tester.tap(find.byTooltip('Next photo'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Remove photo'));
      await tester.pumpAndSettle();
      expect(find.text('Add photos (4/5)'), findsOneWidget);
      await tester.tap(find.text('Publish'));
      await tester.pumpAndSettle();
      expect(find.text('Upload interrupted.'), findsOneWidget);
      await tester.tap(find.text('Publish'));
      await tester.pumpAndSettle();
      expect(
        submitted.map((p) => base64Encode(p.bytes)),
        pictures.sublist(1, 5),
      );
    },
  );

  testWidgets(
    'readers can swipe between photos and the controls stop at each end',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 320,
              child: PostPhotoCarousel(
                count: 3,
                itemBuilder: (_, i) => Center(child: Text('Image $i')),
              ),
            ),
          ),
        ),
      );
      expect(find.text('1 / 3'), findsOneWidget);
      expect(
        tester
            .widget<IconButton>(
              find.byWidgetPredicate(
                (w) => w is IconButton && w.tooltip == 'Previous photo',
              ),
            )
            .onPressed,
        isNull,
      );
      await tester.drag(find.byType(PageView), const Offset(-280, 0));
      await tester.pumpAndSettle();
      expect(find.text('2 / 3'), findsOneWidget);
      await tester.tap(find.byTooltip('Next photo'));
      await tester.pumpAndSettle();
      expect(find.text('3 / 3'), findsOneWidget);
      expect(
        tester
            .widget<IconButton>(
              find.byWidgetPredicate(
                (w) => w is IconButton && w.tooltip == 'Next photo',
              ),
            )
            .onPressed,
        isNull,
      );
      expect(find.byTooltip('Remove photo'), findsNothing);
    },
  );
}
