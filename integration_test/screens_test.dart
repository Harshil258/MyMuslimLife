import 'package:flutter_test/flutter_test.dart';

import '../test/screens_test.dart' as screens;
import 'interactions_test.dart' as interactions;

void main() {
  interactions.main();
  group('Locale layouts', screens.main);
}
