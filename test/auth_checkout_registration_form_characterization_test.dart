import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_sixvalley_ecommerce/features/auth/screens/registration_policy_screen.dart';
import 'package:flutter_sixvalley_ecommerce/features/auth/widgets/checkout_registration_form.dart';
import 'package:flutter_sixvalley_ecommerce/utill/images.dart';

Widget _host(Widget child, {bool rtl = false}) {
  return MaterialApp(
    home: Directionality(
      textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(body: SingleChildScrollView(child: child)),
    ),
  );
}

void main() {
  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
  });

  testWidgets('shows error, gates submit on consent, toggles password visibility',
      (tester) async {
    List<String>? submitted;
    await tester.pumpWidget(_host(CheckoutRegistrationForm(
      error: 'حدث خطأ في التسجيل',
      onSubmit: (name, phone, password) async =>
          submitted = [name, phone, password],
      onLogin: () {},
    )));

    expect(find.text('حدث خطأ في التسجيل'), findsOneWidget);
    expect(tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNull);
    expect(find.text('Create account and continue'), findsOneWidget);

    await tester.tap(find.byType(Checkbox));
    await tester.pump();
    expect(tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNotNull);
    expect(tester.widget<Checkbox>(find.byType(Checkbox)).value, isTrue);

    final fields = find.byType(TextFormField);
    expect(fields, findsNWidgets(3));
    final passwordField = fields.at(2);
    EditableText editable() => tester.widget<EditableText>(
        find.descendant(of: passwordField, matching: find.byType(EditableText)));
    expect(editable().obscureText, isTrue);
    expect(find.byTooltip('Show password'), findsOneWidget);

    await tester.tap(find.byTooltip('Show password'));
    await tester.pump();
    expect(editable().obscureText, isFalse);
    expect(find.byTooltip('Hide password'), findsOneWidget);

    await tester.tap(find.byTooltip('Hide password'));
    await tester.pump();
    expect(editable().obscureText, isTrue);
    expect(submitted, isNull);
  });

  testWidgets('validates name, phone and password before submitting',
      (tester) async {
    List<String>? submitted;
    await tester.pumpWidget(_host(CheckoutRegistrationForm(
      onSubmit: (name, phone, password) async =>
          submitted = [name, phone, password],
      onLogin: () {},
    )));

    await tester.tap(find.byType(Checkbox));
    await tester.pump();
    await tester.ensureVisible(find.byType(FilledButton));
    await tester.tap(find.byType(FilledButton));
    await tester.pump();

    expect(submitted, isNull);
    expect(find.text('Enter your name (100 characters at most)'), findsOneWidget);
    expect(find.text('Enter a valid 11-digit Egyptian mobile number'),
        findsOneWidget);
    expect(find.text('Use at least 6 characters'), findsOneWidget);

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'a' * 101);
    await tester.enterText(fields.at(1), '01012345678');
    await tester.enterText(fields.at(2), '12345');
    await tester.ensureVisible(find.byType(FilledButton));
    await tester.tap(find.byType(FilledButton));
    await tester.pump();

    expect(submitted, isNull);
    expect(find.text('Enter your name (100 characters at most)'), findsOneWidget);
    expect(find.text('Use at least 6 characters'), findsOneWidget);
    expect(find.text('Enter a valid 11-digit Egyptian mobile number'),
        findsNothing);
  });

  testWidgets('submits trimmed name, canonical local phone and password',
      (tester) async {
    List<String>? submitted;
    await tester.pumpWidget(_host(CheckoutRegistrationForm(
      policies: const [
        {'id': 1, 'title': 'Terms', 'content': 'Terms body', 'version': '2'}
      ],
      onSubmit: (name, phone, password) async =>
          submitted = [name, phone, password],
      onLogin: () {},
    )));

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), '  عميل جديد  ');
    await tester.enterText(fields.at(1), '+20 101 234 5678');
    await tester.enterText(fields.at(2), 'Test-pass-123');
    await tester.tap(find.byType(Checkbox));
    await tester.pump();
    await tester.ensureVisible(find.byType(FilledButton));
    await tester.tap(find.byType(FilledButton));
    await tester.pump();

    expect(submitted, ['عميل جديد', '01012345678', 'Test-pass-123']);
  });

  testWidgets('terms link opens the single policy directly and closes bottom sheet',
      (tester) async {
    await tester.pumpWidget(_host(CheckoutRegistrationForm(
      policies: const [
        {'id': 1, 'title': 'Terms', 'content': 'Terms body', 'version': '2'},
        {'id': 2, 'title': 'Privacy', 'content': '<p>Privacy body</p>', 'version': ''},
      ],
      onSubmit: (_, __, ___) async {},
      onLogin: () {},
    )));

    await tester.tapOnText(find.textRange.ofSubstring('Terms, Conditions and Privacy Policy'));
    await tester.pumpAndSettle();
    expect(find.byType(RegistrationPolicyScreen), findsNothing);
    expect(find.text('Terms'), findsOneWidget);
    expect(find.text('Privacy'), findsOneWidget);

    await tester.tap(find.text('Privacy'));
    await tester.pumpAndSettle();
    expect(find.byType(RegistrationPolicyScreen), findsOneWidget);
    expect(find.textContaining('Privacy body', findRichText: true),
        findsOneWidget);
  });

  testWidgets('single policy skips chooser and empty policy list stays inert',
      (tester) async {
    await tester.pumpWidget(_host(CheckoutRegistrationForm(
      policies: const [
        {'id': 1, 'title': 'Terms', 'content': 'Single body', 'version': '3'}
      ],
      onSubmit: (_, __, ___) async {},
      onLogin: () {},
    )));
    await tester.tapOnText(find.textRange.ofSubstring('Terms, Conditions and Privacy Policy'));
    await tester.pumpAndSettle();
    expect(find.byType(RegistrationPolicyScreen), findsOneWidget);
    expect(find.textContaining('Single body', findRichText: true),
        findsOneWidget);

    Navigator.of(tester.element(find.byType(RegistrationPolicyScreen))).pop();
    await tester.pumpAndSettle();

    await tester.pumpWidget(_host(CheckoutRegistrationForm(
      onSubmit: (_, __, ___) async {},
      onLogin: () {},
    )));
    await tester.tapOnText(find.textRange.ofSubstring('Terms, Conditions and Privacy Policy'));
    await tester.pumpAndSettle();
    expect(find.byType(RegistrationPolicyScreen), findsNothing);
  });

  testWidgets('sign-in link calls onLogin only when not busy', (tester) async {
    int loginCalls = 0;
    await tester.pumpWidget(_host(CheckoutRegistrationForm(
      onSubmit: (_, __, ___) async {},
      onLogin: () => loginCalls++,
    )));
    await tester.tapOnText(find.textRange.ofSubstring('Sign in'));
    await tester.pump();
    expect(loginCalls, 1);

    await tester.pumpWidget(_host(CheckoutRegistrationForm(
      busy: true,
      onSubmit: (_, __, ___) async {},
      onLogin: () => loginCalls++,
    )));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNull);
    expect(tester.widget<Checkbox>(find.byType(Checkbox)).onChanged, isNull);
    await tester.ensureVisible(find.textContaining('Already have an account?', findRichText: true));
    await tester.tapOnText(find.textRange.ofSubstring('Sign in'));
    await tester.pump();
    expect(loginCalls, 1);
  });

  testWidgets('renders Arabic copy under RTL directionality', (tester) async {
    await tester.pumpWidget(_host(
      CheckoutRegistrationForm(
        error: 'خطأ',
        policies: const [
          {'id': 1, 'title': 'الشروط', 'content': 'نص', 'version': '1'}
        ],
        onSubmit: (_, __, ___) async {},
        onLogin: () {},
      ),
      rtl: true,
    ));

    expect(find.text('سلتك جاهزة، سجّل وأكمل طلبك'), findsOneWidget);
    expect(find.text('أنشئ حسابك في ثوانٍ وسنحفظ منتجاتك.'), findsOneWidget);
    expect(find.text('إنشاء حساب وإكمال الطلب'), findsOneWidget);
    expect(find.image(const AssetImage(Images.sigmaPrimaryLogo)), findsOneWidget);
    expect(find.textContaining('أوافق على', findRichText: true), findsOneWidget);
  });
}
