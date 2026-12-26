import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_sixvalley_ecommerce/features/product/widgets/latest_product/stacked_swiper/card_swiper.dart';

void main() {
  testWidgets('outer pagination accepts any SwiperPlugin pagination builder',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 300,
            height: 200,
            child: Swiper(
              itemCount: 3,
              loop: false,
              outer: true,
              pagination: SwiperPagination.dots,
              itemBuilder: (context, index) => Text('Outer $index'),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Outer 0'), findsOneWidget);
    expect(find.byKey(const Key('pagination_0')), findsOneWidget);
    expect(find.byKey(const Key('pagination_2')), findsOneWidget);
  });

  testWidgets('outer pagination renders rect plugin without casting errors',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 300,
            height: 200,
            child: Swiper(
              itemCount: 2,
              loop: false,
              outer: true,
              pagination: SwiperPagination.rect,
              itemBuilder: (context, index) => Text('Rect $index'),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Rect 0'), findsOneWidget);
    expect(find.byKey(const Key('pagination_0')), findsOneWidget);
    expect(find.byKey(const Key('pagination_1')), findsOneWidget);
  });
}
