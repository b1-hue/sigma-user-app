import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_sixvalley_ecommerce/data/model/response_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/auth/controllers/auth_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/auth/domain/models/user_log_data.dart';
import 'package:flutter_sixvalley_ecommerce/features/auth/widgets/existing_account_bottom_sheet.dart';
import 'package:flutter_sixvalley_ecommerce/features/profile/domain/models/profile_model.dart';
import 'package:provider/provider.dart';

class _FakeAuthController extends Fake
    with ChangeNotifier
    implements AuthController {
  bool loading = false;
  int existingAccountCalls = 0;
  String? lastEmail;
  int? lastUserResponse;
  String? lastMedium;
  (ResponseModel?, String?)? result;
  UserLogData? saved;

  @override
  bool get isPhoneNumberVerificationButtonLoading => loading;

  @override
  Future<(ResponseModel?, String?)> existingAccountCheck({
    required String email,
    required int userResponse,
    required String medium,
  }) async {
    existingAccountCalls++;
    lastEmail = email;
    lastUserResponse = userResponse;
    lastMedium = medium;
    return result ?? (ResponseModel('', true), null);
  }

  @override
  void saveUserEmailAndPassword(UserLogData userLogData) {
    saved = userLogData;
  }
}

ProfileModel _profile() => ProfileModel(
      fName: 'أحمد',
      lName: 'علي',
      email: 'ahmed@example.com',
      phone: '01000000000',
    );

Future<void> _openSheet(WidgetTester tester, _FakeAuthController auth,
    {ProfileModel? profile, String medium = 'google'}) async {
  await tester.pumpWidget(
    ChangeNotifierProvider<AuthController>.value(
      value: auth,
      child: MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () {
                  showModalBottomSheet<void>(
                    context: context,
                    isScrollControlled: true,
                    backgroundColor: Colors.transparent,
                    builder: (con) => ExistingAccountBottomSheet(
                      profileModel: profile ?? _profile(),
                      socialLoginMedium: medium,
                      con: con,
                    ),
                  );
                },
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

void main() {
  testWidgets('renders identity prompt and "no" checks existing account with 0',
      (tester) async {
    final auth = _FakeAuthController()
      ..result = (ResponseModel('token', true), null);
    addTearDown(auth.dispose);

    await _openSheet(tester, auth);
    expect(find.byType(ExistingAccountBottomSheet), findsOneWidget);
    expect(find.text('أحمد علي'), findsOneWidget);
    expect(find.textContaining('ahmed@example.com', findRichText: true),
        findsOneWidget);
    expect(find.text('is_it_you'), findsOneWidget);
    expect(find.text('no'), findsOneWidget);
    expect(find.text('yes_its_me'), findsOneWidget);

    await tester.tap(find.text('no'));
    await tester.pumpAndSettle();

    expect(auth.existingAccountCalls, 1);
    expect(auth.lastEmail, 'ahmed@example.com');
    expect(auth.lastUserResponse, 0);
    expect(auth.lastMedium, 'google');
    expect(auth.saved, isNotNull);
    expect(auth.saved!.phoneNumber, '01000000000');
    expect(auth.saved!.email, 'ahmed@example.com');
    expect(auth.saved!.password, isNull);
    expect(find.byType(ExistingAccountBottomSheet), findsNothing);
  });

  testWidgets('"yes" checks with 1 and temp token skips saving credentials',
      (tester) async {
    final auth = _FakeAuthController()
      ..result = (ResponseModel('tempToken', true), 'temp-123');
    addTearDown(auth.dispose);

    await _openSheet(tester, auth, medium: 'facebook');
    await tester.tap(find.text('yes_its_me'));
    await tester.pumpAndSettle();

    expect(auth.existingAccountCalls, 1);
    expect(auth.lastUserResponse, 1);
    expect(auth.lastMedium, 'facebook');
    expect(auth.saved, isNull);
    expect(find.byType(ExistingAccountBottomSheet), findsNothing);
  });

  testWidgets('loading disables both answer buttons and unsupported result is inert',
      (tester) async {
    final auth = _FakeAuthController()..loading = true;
    addTearDown(auth.dispose);

    await _openSheet(tester, auth);
    expect(find.text('loading'), findsNWidgets(2));
    expect(find.text('no'), findsNothing);
    expect(find.text('yes_its_me'), findsNothing);
    await tester.tap(find.text('loading').first);
    await tester.tap(find.text('loading').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(auth.existingAccountCalls, 0);
    expect(find.byType(ExistingAccountBottomSheet), findsOneWidget);

    auth.loading = false;
    auth.result = (ResponseModel('other', true), null);
    auth.notifyListeners();
    await tester.pump();
    expect(find.text('no'), findsOneWidget);
    await tester.tap(find.text('no'));
    await tester.pumpAndSettle();
    expect(auth.existingAccountCalls, 1);
    expect(auth.saved, isNull);
    expect(find.byType(ExistingAccountBottomSheet), findsNothing);
  });
}
