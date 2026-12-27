import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life/design/components.dart';
import 'package:life/design/gallery.dart';

void main() {
  for (final size in [const Size(320, 568), const Size(375, 812)]) {
    testWidgets(
      'Gallery renders without Material at ${size.width.toInt()}x${size.height.toInt()}',
      (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(const LifeGalleryApp());
        await tester.pumpAndSettle();

        // Confirm no MaterialApp or Scaffold exists in the tree.
        expect(find.byType(WidgetsApp), findsOneWidget);
        expect(find.byType(DayCover), findsOneWidget);
        expect(find.byType(PrayerChecks), findsOneWidget);
        expect(find.byType(AlmanacDock), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
