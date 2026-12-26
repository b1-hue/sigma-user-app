import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_sixvalley_ecommerce/features/more/widgets/custom_expansion_tile.dart';

void main() {
  testWidgets('tile renders title, subtitle, trailing arrow and toggles children',
      (tester) async {
    final changes = <bool>[];
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: CustomExpansionTile(
            title: const Text('Tile title'),
            subtitle: const Text('Tile subtitle'),
            onExpansionChanged: changes.add,
            children: const [Text('Hidden child')],
          ),
        ),
      ),
    ));
    await tester.pump();

    expect(find.text('Tile title'), findsOneWidget);
    expect(find.text('Tile subtitle'), findsOneWidget);
    expect(find.byIcon(Icons.keyboard_arrow_down), findsOneWidget);
    // Collapsed and maintainState false: children are removed from the tree.
    expect(find.text('Hidden child'), findsNothing);

    await tester.tap(find.text('Tile title'));
    await tester.pumpAndSettle();
    expect(changes, [true]);
    expect(find.text('Hidden child'), findsOneWidget);
    expect(find.byIcon(Icons.keyboard_arrow_up), findsOneWidget);

    await tester.tap(find.text('Tile title'));
    await tester.pumpAndSettle();
    expect(changes, [true, false]);
    expect(find.text('Hidden child'), findsNothing);
  });

  testWidgets('initiallyExpanded, maintainState and custom trailing icon behave as configured',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Column(children: const [
          CustomExpansionTile(
            title: Text('Open tile'),
            initiallyExpanded: true,
            maintainState: true,
            trailing: Icon(Icons.star),
            children: [Text('Visible child')],
          ),
        ]),
      ),
    ));
    await tester.pump();

    expect(find.text('Visible child'), findsOneWidget);
    expect(find.byIcon(Icons.star), findsOneWidget);
    expect(find.byIcon(Icons.keyboard_arrow_up), findsNothing);
  });

  testWidgets('controller expands and collapses programmatically', (tester) async {
    final controller = CustomExpansionTileController();
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: CustomExpansionTile(
          title: const Text('Controlled'),
          controller: controller,
          children: const [Text('Controlled child')],
        ),
      ),
    ));
    await tester.pump();
    expect(controller.isExpanded, isFalse);

    controller.expand();
    await tester.pumpAndSettle();
    expect(controller.isExpanded, isTrue);
    expect(find.text('Controlled child'), findsOneWidget);

    controller.collapse();
    await tester.pumpAndSettle();
    expect(controller.isExpanded, isFalse);
    expect(find.text('Controlled child'), findsNothing);
  });
}
