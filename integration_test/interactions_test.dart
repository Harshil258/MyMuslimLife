import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import '../test/circle_account_test.dart' as circles;
import '../test/space_test.dart' as space;
import '../test/tasbih_test.dart' as counter;
import '../test/ui_test.dart' as ui;
import 'controls_test.dart' as controls;

// Keep the platform keyboard from covering controls while the test driver
// enters text. Native keyboard behavior needs a separate manual check.
class _InteractionBinding extends IntegrationTestWidgetsFlutterBinding {
  @override
  bool get registerTestTextInput => true;
}

void main() {
  _InteractionBinding();
  group('Circle and account', circles.main);
  group('Private space', space.main);
  group('Counter', counter.main);
  group('Extra controls', controls.main);
  group('Planner and settings', ui.main);
}
