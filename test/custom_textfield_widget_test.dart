import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:flutter_sixvalley_ecommerce/common/basewidget/custom_asset_image_widget.dart';
import 'package:flutter_sixvalley_ecommerce/common/basewidget/custom_textfield_widget.dart';
import 'package:flutter_sixvalley_ecommerce/features/auth/widgets/code_picker_widget.dart';
import 'package:flutter_sixvalley_ecommerce/theme/controllers/theme_controller.dart';
import 'package:flutter_sixvalley_ecommerce/utill/images.dart';

class _FakeTheme extends Fake with ChangeNotifier implements ThemeController {
  @override
  bool get darkTheme => false;
}

Widget _host(
  Widget child, {
  bool withTheme = false,
}) {
  final app = MaterialApp(home: Scaffold(body: SingleChildScrollView(child: child)));
  if (!withTheme) return app;
  return MultiProvider(
    providers: [ChangeNotifierProvider<ThemeController>.value(value: _FakeTheme())],
    child: app,
  );
}

String _richText(WidgetTester tester, Finder finder) {
  final rich = tester.widgetList<RichText>(finder).map((w) => w.text.toPlainText()).join('|');
  return rich;
}

void main() {
  testWidgets('renders title, label, required markers, hint and field options',
      (tester) async {
    await tester.pumpWidget(_host(const CustomTextFieldWidget(
      titleText: 'Full name',
      labelText: 'Name',
      hintText: 'Enter name',
      isRequiredFill: true,
      required: true,
      maxLines: 2,
      textAlign: TextAlign.center,
      isEnabled: false,
      filled: false,
      showBorder: false,
      isDense: true,
      padding: EdgeInsets.all(5),
    )));

    expect(_richText(tester, find.byType(RichText)), contains('Full name *'));
    expect(_richText(tester, find.byType(RichText)), contains('Name *'));
    expect(find.text('Enter name'), findsOneWidget);
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.enabled, isFalse);
    expect(field.maxLines, 2);
    expect(field.textAlign, TextAlign.center);
    expect(field.obscureText, isFalse);
    expect(field.autofocus, isFalse);
    expect(field.decoration!.isDense, isTrue);
    expect(field.decoration!.filled, isFalse);
    expect(field.decoration!.contentPadding, const EdgeInsets.all(5));
    expect(field.decoration!.hintText, 'Enter name');
    final label = field.decoration!.label! as Text;
    expect(label.textSpan!.toPlainText(), 'Name *');
  });

  testWidgets('toggles password visibility through the eye suffix button',
      (tester) async {
    await tester.pumpWidget(_host(const CustomTextFieldWidget(
      isPassword: true,
      labelText: 'Password',
    )));

    expect(tester.widget<TextField>(find.byType(TextField)).obscureText, isTrue);
    expect(find.byIcon(Icons.visibility_off), findsOneWidget);
    expect(find.byIcon(Icons.visibility), findsNothing);

    await tester.tap(find.byType(IconButton));
    await tester.pump();

    expect(tester.widget<TextField>(find.byType(TextField)).obscureText, isFalse);
    expect(find.byIcon(Icons.visibility), findsOneWidget);
    expect(find.byIcon(Icons.visibility_off), findsNothing);
  });

  testWidgets('forwards edits, validates, invokes taps and focuses next field on submit',
      (tester) async {
    final formKey = GlobalKey<FormState>();
    final controller = TextEditingController();
    final focusNode = FocusNode();
    final nextFocus = FocusNode();
    final changed = <String>[];
    var taps = 0;
    addTearDown(controller.dispose);
    addTearDown(focusNode.dispose);
    addTearDown(nextFocus.dispose);

    await tester.pumpWidget(_host(Form(
      key: formKey,
      child: CustomTextFieldWidget(
        controller: controller,
        focusNode: focusNode,
        nextFocus: nextFocus,
        labelText: 'City',
        onChanged: changed.add,
        onTap: () => taps++,
        validator: (value) => (value ?? '').length < 3 ? 'too short' : null,
      ),
    )));

    await tester.tap(find.byType(TextField));
    await tester.pump();
    expect(taps, 1);

    await tester.enterText(find.byType(TextField), 'ab');
    await tester.pump();
    expect(changed, ['ab']);
    expect(formKey.currentState!.validate(), isFalse);
    await tester.pump();
    expect(find.text('too short'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'abc');
    await tester.pump();
    expect(changed, ['ab', 'abc']);
    expect(formKey.currentState!.validate(), isTrue);
    await tester.pump();
    expect(find.text('too short'), findsNothing);

    tester.widget<TextField>(find.byType(TextField)).onSubmitted!('abc');
    await tester.pump();
    expect(nextFocus.hasFocus, isTrue);
  });

  testWidgets('uses Egypt phone and amount formatters unless formatters are supplied',
      (tester) async {
    final phoneController = TextEditingController();
    final amountController = TextEditingController();
    final explicitController = TextEditingController();
    addTearDown(phoneController.dispose);
    addTearDown(amountController.dispose);
    addTearDown(explicitController.dispose);

    await tester.pumpWidget(_host(Column(children: [
      CustomTextFieldWidget(
        key: const ValueKey('phone'),
        controller: phoneController,
        inputType: TextInputType.phone,
        labelText: 'Phone',
      ),
      CustomTextFieldWidget(
        key: const ValueKey('amount'),
        controller: amountController,
        isAmount: true,
        labelText: 'Amount',
      ),
      CustomTextFieldWidget(
        key: const ValueKey('explicit'),
        controller: explicitController,
        inputType: TextInputType.phone,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        labelText: 'Explicit',
      ),
    ])));

    await tester.enterText(
        find.descendant(
            of: find.byKey(const ValueKey('phone')),
            matching: find.byType(TextField)),
        '+201012345678');
    expect(phoneController.text, '01012345678');

    await tester.enterText(
        find.descendant(
            of: find.byKey(const ValueKey('amount')),
            matching: find.byType(TextField)),
        '12a.3b4');
    expect(amountController.text, '12.34');

    await tester.enterText(
        find.descendant(
            of: find.byKey(const ValueKey('explicit')),
            matching: find.byType(TextField)),
        'a1b2c3');
    expect(explicitController.text, '123');
  });

  testWidgets('maps keyboard types to matching autofill hints', (tester) async {
    final cases = <TextInputType, List<String>?>{
      TextInputType.name: [AutofillHints.name],
      TextInputType.emailAddress: [AutofillHints.email],
      TextInputType.phone: [AutofillHints.telephoneNumber],
      TextInputType.streetAddress: [AutofillHints.fullStreetAddress],
      TextInputType.url: [AutofillHints.url],
      TextInputType.visiblePassword: [AutofillHints.password],
      TextInputType.text: null,
    };
    for (final entry in cases.entries) {
      await tester.pumpWidget(_host(CustomTextFieldWidget(inputType: entry.key)));
      expect(
        tester.widget<TextField>(find.byType(TextField)).autofillHints,
        entry.value,
        reason: '${entry.key}',
      );
    }
  });

  testWidgets('renders prefix action, suffix actions, tooltip and code picker',
      (tester) async {
    var prefixTaps = 0;
    var suffixTaps = 0;
    var suffix2Taps = 0;
    final iconsField = find.byKey(const ValueKey('icons'));
    final tooltipField = find.byKey(const ValueKey('tooltip'));
    await tester.pumpWidget(_host(
        Column(children: [
          CustomTextFieldWidget(
            key: const ValueKey('icons'),
            labelText: 'Icons',
            prefixIcon: Images.placeholder,
            prefixOnTap: () => prefixTaps++,
            suffixIcon2: Images.placeholder_3x1,
            suffix2OnTap: () => suffix2Taps++,
          ),
          CustomTextFieldWidget(
            key: const ValueKey('tooltip'),
            labelText: 'Tip',
            suffixIcon: Images.placeholder,
            suffixOnTap: () => suffixTaps++,
            toolTipMessage: 'Helpful tip',
            isToolTipSuffix: true,
          ),
          const CustomTextFieldWidget(
            key: ValueKey('picker'),
            showCodePicker: true,
            countryDialCode: '+20',
            labelText: 'Phone',
          ),
        ]),
        withTheme: true));

    final prefixImage = find.descendant(
        of: iconsField, matching: find.byType(CustomAssetImageWidget));
    expect(prefixImage, findsOneWidget);
    await tester.tap(prefixImage);
    await tester.pump();
    expect(prefixTaps, 1);

    final suffix2Image = find.descendant(
      of: iconsField,
      matching: find.byWidgetPredicate((widget) =>
          widget is Image &&
          widget.image is AssetImage &&
          (widget.image as AssetImage).assetName == Images.placeholder_3x1),
    );
    expect(suffix2Image, findsOneWidget);
    await tester.tap(suffix2Image);
    await tester.pump();
    expect(suffix2Taps, 1);

    final tooltip = find.descendant(of: tooltipField, matching: find.byType(Tooltip));
    expect(tooltip, findsOneWidget);
    expect(tester.widget<Tooltip>(tooltip).message, 'Helpful tip');
    await tester.tap(find.descendant(of: tooltipField, matching: find.byType(IconButton)));
    await tester.pump();
    expect(suffixTaps, 1);

    expect(find.byType(CodePickerWidget), findsOneWidget);
  });

  testWidgets('shows plain non-required labels without the asterisk',
      (tester) async {
    await tester.pumpWidget(_host(const CustomTextFieldWidget(
      labelText: 'Optional',
      titleText: 'Title',
    )));

    final field = tester.widget<TextField>(find.byType(TextField));
    final label = field.decoration!.label! as Text;
    expect(label.textSpan!.toPlainText(), 'Optional');
    expect(find.text('Title', findRichText: true), findsOneWidget);
  });
}
