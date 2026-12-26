import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_sixvalley_ecommerce/features/clearance_sale/widgets/clearance_custom_textfield_widget.dart';
import 'package:flutter_sixvalley_ecommerce/localization/app_localization.dart';
import 'package:flutter_sixvalley_ecommerce/localization/controllers/localization_controller.dart';
import 'package:flutter_sixvalley_ecommerce/utill/images.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

class _Labels extends AppLocalization {
  _Labels(super.locale)
      : values = jsonDecode(
            File('assets/language/${locale.languageCode}.json')
                .readAsStringSync()) as Map<String, dynamic>;
  final Map<String, dynamic> values;
  @override
  String? translate(String? key) => values[key]?.toString() ?? key;
}

class _LabelsDelegate extends LocalizationsDelegate<AppLocalization> {
  const _LabelsDelegate();
  @override
  bool isSupported(Locale locale) => true;
  @override
  Future<AppLocalization> load(Locale locale) =>
      SynchronousFuture(_Labels(locale));
  @override
  bool shouldReload(covariant LocalizationsDelegate<AppLocalization> old) =>
      false;
}

class _FakeLocalization extends Fake
    with ChangeNotifier
    implements LocalizationController {
  _FakeLocalization({this.isLtr = false});
  @override
  final bool isLtr;
}

Widget _app(Widget child, {bool isLtr = false}) {
  return ChangeNotifierProvider<LocalizationController>.value(
    value: _FakeLocalization(isLtr: isLtr),
    child: MaterialApp(
      locale: const Locale('en'),
      supportedLocales: const [Locale('en')],
      localizationsDelegates: const [
        _LabelsDelegate(),
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      home: Scaffold(body: child),
    ),
  );
}

TextField _inner(WidgetTester tester, [int index = 0]) => tester.widget<TextField>(
    find.descendant(
        of: find.byType(TextFormField).at(index),
        matching: find.byType(TextField)));

void main() {
  test('EmailValidator validates standard addresses only', () {
    expect('user@example.com'.isValidEmail(), isTrue);
    expect('a.b+c@sub.domain.co'.isValidEmail(), isTrue);
    expect('user@'.isValidEmail(), isFalse);
    expect('@example.com'.isValidEmail(), isFalse);
    expect('plain'.isValidEmail(), isFalse);
    expect('user@example'.isValidEmail(), isFalse);
  });

  testWidgets('default build exposes the expected text field configuration',
      (tester) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    String? changed;
    await tester.pumpWidget(_app(ClearanceCustomTextFieldWidget(
      controller: controller,
      hintText: 'Search products',
      onChanged: (v) => changed = v,
    )));
    await tester.pump();

    final formField = tester.widget<TextFormField>(find.byType(TextFormField));
    final field = _inner(tester);
    expect(field.controller, controller);
    expect(field.maxLines, 1);
    expect(field.obscureText, isFalse);
    expect(field.enabled, isTrue);
    expect(field.keyboardType, TextInputType.text);
    expect(field.textInputAction, TextInputAction.next);
    expect(field.inputFormatters, isNull);
    expect(formField.validator!(''), isNull);
    expect(formField.validator!('abc'), isNull);

    final decoration = field.decoration!;
    expect(decoration.hintText, 'Search products');
    expect(decoration.filled, isFalse);
    expect(decoration.fillColor, isNull);
    expect(decoration.isDense, isTrue);
    expect(decoration.alignLabelWithHint, isTrue);
    expect(decoration.counterText, '');
    expect(decoration.errorStyle?.height, 1.5);
    expect(decoration.border, InputBorder.none);
    expect(decoration.enabledBorder, isNull);
    expect(decoration.label, isNull);
    expect(decoration.prefixIcon, isA<SizedBox>());
    expect(decoration.suffixIcon, isA<SizedBox>());
    expect(decoration.focusedBorder, isA<OutlineInputBorder>());
    expect((decoration.focusedBorder as OutlineInputBorder).borderSide.color,
        const Color(0x261455AC));
    expect(decoration.contentPadding,
        const EdgeInsets.symmetric(vertical: 10.0, horizontal: 10));
    expect(decoration.prefixIconConstraints,
        const BoxConstraints(minWidth: 20, minHeight: 20));
    expect(decoration.suffixIconConstraints,
        const BoxConstraints(minWidth: 40, minHeight: 20));

    await tester.enterText(find.byType(TextFormField), 'hello');
    expect(changed, 'hello');
  });

  testWidgets('validators, formProduct label, default submit focus and phone formatters work',
      (tester) async {
    final controller = TextEditingController();
    final focusNode = FocusNode();
    final nextNode = FocusNode();
    addTearDown(controller.dispose);
    addTearDown(focusNode.dispose);
    addTearDown(nextNode.dispose);

    await tester.pumpWidget(_app(Column(children: [
      ClearanceCustomTextFieldWidget(
        controller: controller,
        focusNode: focusNode,
        nextNode: nextNode,
        hintText: 'Phone',
        isPhoneNumber: true,
        isValidator: true,
        validatorMessage: 'Phone is required',
        required: true,
        formProduct: true,
        textInputType: TextInputType.phone,
        variant: true,
      ),
      TextField(focusNode: nextNode),
    ])));
    await tester.pump();

    final formField = tester.widget<TextFormField>(find.byType(TextFormField));
    final field = _inner(tester);
    expect(formField.validator!(''), 'Phone is required');
    expect(formField.validator!('010'), isNull);
    expect(field.keyboardType, TextInputType.phone);
    expect(field.maxLength, 15);
    expect(field.inputFormatters, hasLength(1));
    final decoration = field.decoration!;
    expect(decoration.label, isA<Text>());
    expect((decoration.label as Text).textSpan!.toPlainText(), 'Phone *');
    expect(decoration.prefixIconConstraints,
        const BoxConstraints(minWidth: 5, minHeight: 5));
    expect(decoration.suffixIconConstraints,
        const BoxConstraints(minWidth: 5, minHeight: 5));

    field.onSubmitted!('x');
    await tester.pump();
    expect(nextNode.hasFocus, isTrue);

    await tester.enterText(find.byType(TextFormField), '01a2+3');
    expect(controller.text, '012+3');
  });

  testWidgets('amount and full number formatters plus custom submit callback',
      (tester) async {
    final amountController = TextEditingController();
    final numberController = TextEditingController();
    addTearDown(amountController.dispose);
    addTearDown(numberController.dispose);
    String? submitted;
    await tester.pumpWidget(_app(Column(children: [
      ClearanceCustomTextFieldWidget(
          controller: amountController, isAmount: true, maxSize: 6),
      ClearanceCustomTextFieldWidget(
        controller: numberController,
        isFullNumber: true,
        onFieldSubmit: (v) => submitted = v,
        textInputAction: TextInputAction.done,
      ),
    ])));
    await tester.pump();

    final first = _inner(tester, 0);
    final second = _inner(tester, 1);
    expect(first.keyboardType, TextInputType.number);
    expect(first.maxLength, 6);
    expect(second.keyboardType, TextInputType.text);
    expect(second.textInputAction, TextInputAction.done);

    await tester.enterText(find.byType(TextFormField).at(0), '12.5a');
    await tester.enterText(find.byType(TextFormField).at(1), '1a2b3');
    expect(amountController.text, '12.5');
    expect(numberController.text, '123');
    second.onSubmitted!('123');
    expect(submitted, '123');
  });

  testWidgets('password visibility toggles and disabled/prefix/border options apply',
      (tester) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(_app(ClearanceCustomTextFieldWidget(
      controller: controller,
      hintText: 'Password',
      isPassword: true,
      prefixIconImage: Images.placeholder,
      border: true,
      showBorder: true,
      fillColor: const Color(0xFFEEEEEE),
      focusBorder: true,
      borderColor: const Color(0xFF112233),
    )));
    await tester.pump();

    var field = _inner(tester);
    expect(field.obscureText, isTrue);
    expect(field.enabled, isTrue);
    expect(find.byIcon(Icons.visibility_off), findsOneWidget);
    expect(find.byIcon(Icons.visibility), findsNothing);
    expect(find.byType(Image), findsOneWidget);

    final decoration = field.decoration!;
    expect(decoration.filled, isTrue);
    expect(decoration.fillColor, const Color(0xFFEEEEEE));
    final border = decoration.border as OutlineInputBorder;
    expect(border.borderSide.color, const Color(0xFF112233));
    expect(border.borderSide.width, 0);
    expect((decoration.enabledBorder as OutlineInputBorder).borderSide.width, 0);
    expect((decoration.focusedBorder as OutlineInputBorder).borderSide.color,
        const Color(0xFF112233));

    await tester.tap(find.byIcon(Icons.visibility_off));
    await tester.pump();
    field = _inner(tester);
    expect(field.obscureText, isFalse);
    expect(find.byIcon(Icons.visibility), findsOneWidget);

    // idDate disables editing.
    await tester.pumpWidget(_app(ClearanceCustomTextFieldWidget(
      controller: controller,
      isPassword: true,
      idDate: true,
    )));
    await tester.pump();
    expect(_inner(tester).enabled, isFalse);

    // Prefix icon padding switches with LTR direction.
    await tester.pumpWidget(_app(
      ClearanceCustomTextFieldWidget(
        controller: controller,
        prefixIconImage: Images.placeholder,
        variant: false,
        isPos: true,
      ),
      isLtr: true,
    ));
    await tester.pump();
    final prefixPadding = find.descendant(
        of: find.byType(TextFormField),
        matching: find.byWidgetPredicate((w) =>
            w is Padding &&
            w.padding is EdgeInsets &&
            (w.padding as EdgeInsets).left == 0 &&
            (w.padding as EdgeInsets).right == 10));
    expect(prefixPadding, findsOneWidget);
  });
}
