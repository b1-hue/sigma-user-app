import 'package:flutter/material.dart';
import 'package:flutter_sixvalley_ecommerce/features/clearance_sale/widgets/clearance_custom_textfield_widget.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('required validator handles a null FormField value safely',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: ClearanceCustomTextFieldWidget(
          hintText: 'Name',
          isValidator: true,
          validatorMessage: 'Required',
        ),
      ),
    ));
    await tester.pump();
    final field = tester.widget<TextFormField>(find.byType(TextFormField));
    expect(field.validator!(null), 'Required');
    expect(field.validator!(''), 'Required');
    expect(field.validator!('x'), isNull);
  });
}
