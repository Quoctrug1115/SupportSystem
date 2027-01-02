import 'package:integration_test/integration_test_driver.dart';

/// Waits for the result of integration_test/app_test.dart. Started by e2e.sh.
Future<void> main() => integrationDriver();
