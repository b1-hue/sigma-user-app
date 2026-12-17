import 'package:flutter/material.dart';
import 'package:flutter_sixvalley_ecommerce/common/basewidget/custom_textfield_widget.dart';
import 'package:flutter_test/flutter_test.dart';

class _TrackingFocusNode extends FocusNode {
  int added = 0;
  int removed = 0;

  @override
  void addListener(VoidCallback listener) {
    added++;
    super.addListener(listener);
  }

  @override
  void removeListener(VoidCallback listener) {
    removed++;
    super.removeListener(listener);
  }
}

void main() {
  testWidgets('disposing the field removes its listener from an external focus node',
      (tester) async {
    final focusNode = _TrackingFocusNode();
    addTearDown(focusNode.dispose);

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: CustomTextFieldWidget(focusNode: focusNode)),
    ));
    expect(focusNode.added, greaterThan(focusNode.removed));

    await tester.pumpWidget(const SizedBox());

    expect(focusNode.added, focusNode.removed);
  });

  testWidgets('replacing the focus node moves the listener to the new node',
      (tester) async {
    final first = _TrackingFocusNode();
    final second = _TrackingFocusNode();
    addTearDown(first.dispose);
    addTearDown(second.dispose);

    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: CustomTextFieldWidget(focusNode: null)),
    ));
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: CustomTextFieldWidget(key: const ValueKey('a'), focusNode: first)),
    ));
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: CustomTextFieldWidget(key: const ValueKey('a'), focusNode: second)),
    ));

    expect(first.added, first.removed);
    expect(second.added, greaterThan(second.removed));
  });
}
