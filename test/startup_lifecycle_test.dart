import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_sixvalley_ecommerce/features/splash/screens/splash_screen.dart';

class _Startup extends SplashScreen {
  const _Startup();

  @override
  SplashScreenState createState() => _StartupState();
}

class _StartupState extends SplashScreenState {
  @override
  Widget build(BuildContext context) => const SizedBox();
}

void main() {
  testWidgets('disposing during the entrance delay cancels routing', (tester) async {
    await tester.pumpWidget(const _Startup());
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
    expect(tester.takeException(), isNull);
  });

  test('version gate compares components in numeric order', () {
    final state = SplashScreenState();
    expect(state.compareVersions('3.10', '3.9.9'), 1);
    expect(state.compareVersions('3.10', '3.10.0'), 0);
    expect(state.compareVersions('3.10', '3.10.1'), -1);
  });
}
