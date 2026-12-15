import 'package:integration_test/integration_test.dart';

import '../test/navigation_test.dart' as navigation;

class _Binding extends IntegrationTestWidgetsFlutterBinding {
  @override
  bool get registerTestTextInput => true;
}

void main() {
  _Binding();
  navigation.main();
}
