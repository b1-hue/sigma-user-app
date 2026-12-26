import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_sixvalley_ecommerce/features/product/widgets/latest_product/stacked_swiper/card_swiper.dart';
import 'package:flutter_sixvalley_ecommerce/features/product/widgets/latest_product/stacked_swiper/transformer_page_view/transformer_page_view.dart';

class _RecordingSwiperController extends SwiperController {
  int previousCalls = 0;
  int nextCalls = 0;

  @override
  Future<void> previous({bool animation = true}) async {
    previousCalls++;
  }

  @override
  Future<void> next({bool animation = true}) async {
    nextCalls++;
  }
}

class _RecordingPlugin extends SwiperPlugin {
  const _RecordingPlugin(this.label);

  final String label;

  @override
  Widget build(BuildContext context, SwiperPluginConfig config) {
    return Text(
      '$label-${config.activeIndex}-${config.outer}-${config.layout}-'
      '${config.loop}-${config.scrollDirection}',
    );
  }
}

ThemeData _testTheme() => ThemeData(
      primaryColor: const Color(0xFFAA0000),
      disabledColor: const Color(0xFF888888),
      scaffoldBackgroundColor: const Color(0xFFEEEEEE),
    );

SwiperPluginConfig _pluginConfig({
  int itemCount = 3,
  int activeIndex = 1,
  Axis scrollDirection = Axis.horizontal,
  bool loop = false,
  bool? outer,
  SwiperLayout? layout,
  PageIndicatorLayout? indicatorLayout,
  PageController? pageController,
  SwiperController? controller,
}) =>
    SwiperPluginConfig(
      controller: controller ?? SwiperController(),
      scrollDirection: scrollDirection,
      activeIndex: activeIndex,
      itemCount: itemCount,
      loop: loop,
      outer: outer,
      layout: layout,
      indicatorLayout: indicatorLayout,
      pageController: pageController,
    );

Future<void> _pumpPlugin(
  WidgetTester tester,
  Widget Function(BuildContext context) build, {
  ThemeData? theme,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: theme ?? _testTheme(),
      home: Scaffold(
        body: Builder(
          builder: (context) => KeyedSubtree(
            key: const Key('plugin'),
            child: build(context),
          ),
        ),
      ),
    ),
  );
}

void main() {
  group('Swiper widget layouts', () {
    testWidgets('default layout renders items, pagination dots, control and taps',
        (tester) async {
      final changed = <int>[];
      final taps = <int>[];
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 300,
              height: 200,
              child: Swiper(
                itemCount: 3,
                loop: false,
                itemBuilder: (context, index) =>
                    Center(child: Text('Item $index')),
                pagination: SwiperPagination.dots,
                control: const SwiperControl(),
                onIndexChanged: changed.add,
                onTap: taps.add,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Item 0'), findsOneWidget);
      expect(find.byIcon(Icons.arrow_back_ios), findsOneWidget);
      expect(find.byIcon(Icons.arrow_forward_ios), findsOneWidget);
      expect(find.byKey(const Key('pagination_0')), findsOneWidget);
      expect(find.byKey(const Key('pagination_1')), findsOneWidget);
      expect(find.byKey(const Key('pagination_2')), findsOneWidget);

      await tester.tap(find.text('Item 0'));
      await tester.pump();
      expect(taps, [0]);

      await tester.tap(find.byIcon(Icons.arrow_forward_ios));
      await tester.pumpAndSettle();
      expect(changed, [1]);
      expect(find.text('Item 1'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.arrow_back_ios));
      await tester.pumpAndSettle();
      expect(changed, [1, 0]);
    });

    testWidgets('loop mode starts on first item and advances with control',
        (tester) async {
      final changed = <int>[];
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 300,
              height: 200,
              child: Swiper(
                itemCount: 3,
                loop: true,
                itemBuilder: (context, index) =>
                    Center(child: Text('Loop $index')),
                pagination: SwiperPagination.dots,
                control: const SwiperControl(),
                onIndexChanged: changed.add,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Loop 0'), findsOneWidget);
      expect(find.byKey(const Key('pagination_0')), findsOneWidget);
      expect(find.byKey(const Key('pagination_2')), findsOneWidget);

      await tester.tap(find.byIcon(Icons.arrow_forward_ios));
      await tester.pumpAndSettle();
      expect(changed, [1]);
    });

    testWidgets('autoplay advances a page and dispose cancels the periodic timer',
        (tester) async {
      final changed = <int>[];
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 300,
              height: 200,
              child: Swiper(
                itemCount: 2,
                loop: false,
                autoplay: true,
                autoplayDelay: 400,
                duration: 100,
                itemBuilder: (context, index) => Text('Auto $index'),
                onIndexChanged: changed.add,
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.text('Auto 0'), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 450));
      await tester.pumpAndSettle();
      expect(changed, [1]);

      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(milliseconds: 500));
    });

    testWidgets('stack layout renders item cards with transforms', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 400,
              height: 300,
              child: Swiper(
                layout: SwiperLayout.STACK,
                itemWidth: 300,
                itemHeight: 200,
                itemCount: 3,
                loop: false,
                itemBuilder: (context, index) =>
                    Container(key: Key('stack-$index'), child: Text('Stack $index')),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byKey(const Key('stack-0')), findsOneWidget);
      expect(find.byKey(const Key('stack-1')), findsOneWidget);
      final within = find.byType(Swiper);
      expect(find.descendant(of: within, matching: find.byType(Opacity)),
          findsNWidgets(2));
      expect(find.descendant(of: within, matching: find.byType(Transform)),
          findsWidgets);
    });

    testWidgets('tinder layout renders stacked cards', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 400,
              height: 300,
              child: Swiper(
                layout: SwiperLayout.TINDER,
                itemWidth: 300,
                itemHeight: 200,
                itemCount: 3,
                loop: false,
                itemBuilder: (context, index) =>
                    Container(key: Key('tinder-$index'), child: Text('Tinder $index')),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byKey(const Key('tinder-0')), findsOneWidget);
      expect(find.byKey(const Key('tinder-1')), findsOneWidget);
      expect(find.byKey(const Key('tinder-2')), findsOneWidget);
      final within = find.byType(Swiper);
      expect(find.descendant(of: within, matching: find.byType(Opacity)),
          findsNWidgets(3));
    });

    testWidgets('custom layout applies configured transform builders',
        (tester) async {
      final option = CustomLayoutOption(startIndex: 0, stateCount: 1)
        ..addOpacity([1.0])
        ..addScale([1.0], Alignment.center)
        ..addRotate([0.0])
        ..addTranslate([Offset.zero]);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 400,
              height: 300,
              child: Swiper(
                layout: SwiperLayout.CUSTOM,
                customLayoutOption: option,
                itemWidth: 300,
                itemHeight: 200,
                itemCount: 3,
                loop: false,
                itemBuilder: (context, index) =>
                    Container(key: Key('custom-$index'), child: Text('Custom $index')),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byKey(const Key('custom-0')), findsOneWidget);
      final within = find.byType(Swiper);
      expect(find.descendant(of: within, matching: find.byType(Opacity)),
          findsOneWidget);
      expect(find.descendant(of: within, matching: find.byType(Transform)),
          findsWidgets);
    });

    testWidgets('scale and fade options render through the scale/fade transformer',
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
                scale: 0.8,
                fade: 0.5,
                itemBuilder: (context, index) => Text('Scaled $index'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Scaled 0'), findsOneWidget);
      final within = find.byType(Swiper);
      expect(find.descendant(of: within, matching: find.byType(Opacity)),
          findsWidgets);
      expect(find.descendant(of: within, matching: find.byType(Transform)),
          findsWidgets);
    });

    testWidgets('Swiper.list maps data to items and copies options', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 300,
              height: 200,
              child: Swiper.list<String>(
                list: const ['A', 'B', 'C'],
                loop: false,
                pagination: SwiperPagination.rect,
                builder: (context, data, index) => Text('$data-$index'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final swiper = tester.widget<Swiper>(find.byType(Swiper));
      expect(swiper.itemCount, 3);
      expect(swiper.loop, isFalse);
      expect(swiper.onTap, isNull);
      expect(swiper.itemBuilder, isNotNull);
      expect(find.text('A-0'), findsOneWidget);
      expect(find.byKey(const Key('pagination_0')), findsOneWidget);
      expect(find.byKey(const Key('pagination_2')), findsOneWidget);
    });

    testWidgets('plugins receive the shared config derived from widget options',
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
                plugins: const [_RecordingPlugin('P')],
                itemBuilder: (context, index) => Text('Item $index'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('P-0-false-SwiperLayout.DEFAULT-false-Axis.horizontal'),
        findsOneWidget,
      );
    });

    testWidgets('outer pagination lays out column with expanded swiper',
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
                pagination: SwiperPagination(),
                itemBuilder: (context, index) => Text('Outer $index'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Outer 0'), findsOneWidget);
      expect(find.byKey(const Key('pagination_0')), findsOneWidget);
      expect(
        find.descendant(
            of: find.byType(Swiper), matching: find.byType(Expanded)),
        findsOneWidget,
      );
    });
  });

  group('SwiperControl', () {
    testWidgets('renders loop controls with theme colors, labels and tap callbacks',
        (tester) async {
      final controller = _RecordingSwiperController();
      final config = _pluginConfig(loop: true, controller: controller);

      await _pumpPlugin(
        tester,
        (context) => const SwiperControl().build(context, config),
      );

      final prev = tester.widget<Icon>(find.byIcon(Icons.arrow_back_ios));
      final next = tester.widget<Icon>(find.byIcon(Icons.arrow_forward_ios));
      expect(prev.semanticLabel, 'Previous');
      expect(next.semanticLabel, 'Next');
      expect(prev.size, 30);
      expect(next.size, 30);
      expect(prev.color, const Color(0xFFAA0000));
      expect(next.color, const Color(0xFFAA0000));
      expect(
        find.descendant(
            of: find.byKey(const Key('plugin')), matching: find.byType(Row)),
        findsOneWidget,
      );
      expect(
        tester
            .widgetList<RotatedBox>(find.byType(RotatedBox))
            .map((box) => box.quarterTurns),
        [0, 0],
      );

      await tester.tap(find.byIcon(Icons.arrow_back_ios));
      await tester.pump();
      await tester.tap(find.byIcon(Icons.arrow_forward_ios));
      await tester.pump();
      expect(controller.previousCalls, 1);
      expect(controller.nextCalls, 1);
    });

    testWidgets('non-loop controls disable unavailable directions', (tester) async {
      final controller = _RecordingSwiperController();
      final first = _pluginConfig(activeIndex: 0, itemCount: 3, controller: controller);
      await _pumpPlugin(
        tester,
        (context) => const SwiperControl().build(context, first),
      );
      expect(
        tester.widget<Icon>(find.byIcon(Icons.arrow_back_ios)).color,
        const Color(0xFF888888),
      );
      expect(
        tester.widget<Icon>(find.byIcon(Icons.arrow_forward_ios)).color,
        const Color(0xFFAA0000),
      );

      final middle = _pluginConfig(activeIndex: 1, itemCount: 3, controller: controller);
      await _pumpPlugin(
        tester,
        (context) => const SwiperControl().build(context, middle),
      );
      expect(
        tester.widget<Icon>(find.byIcon(Icons.arrow_back_ios)).color,
        const Color(0xFFAA0000),
      );
      expect(
        tester.widget<Icon>(find.byIcon(Icons.arrow_forward_ios)).color,
        const Color(0xFFAA0000),
      );

      final last = _pluginConfig(activeIndex: 2, itemCount: 3, controller: controller);
      await _pumpPlugin(
        tester,
        (context) => const SwiperControl().build(context, last),
      );
      expect(
        tester.widget<Icon>(find.byIcon(Icons.arrow_back_ios)).color,
        const Color(0xFFAA0000),
      );
      expect(
        tester.widget<Icon>(find.byIcon(Icons.arrow_forward_ios)).color,
        const Color(0xFF888888),
      );
    });

    testWidgets('custom icons, colors, size, padding, key and vertical layout',
        (tester) async {
      final controller = _RecordingSwiperController();
      final config = _pluginConfig(
        scrollDirection: Axis.vertical,
        loop: false,
        activeIndex: 0,
        controller: controller,
      );
      const controlKey = Key('control-key');
      await _pumpPlugin(
        tester,
        (context) => const SwiperControl(
          iconPrevious: Icons.chevron_left,
          iconNext: Icons.chevron_right,
          color: Color(0xFF00AA00),
          disableColor: Color(0xFF555555),
          size: 20,
          padding: EdgeInsets.all(2),
          key: controlKey,
        ).build(context, config),
      );

      final prev = tester.widget<Icon>(find.byIcon(Icons.chevron_left));
      final next = tester.widget<Icon>(find.byIcon(Icons.chevron_right));
      expect(prev.color, const Color(0xFF555555));
      expect(next.color, const Color(0xFF00AA00));
      expect(prev.size, 20);
      expect(next.size, 20);
      final column = tester.widget<Column>(
        find.descendant(
            of: find.byKey(const Key('plugin')), matching: find.byType(Column)),
      );
      expect(column.key, controlKey);
      expect(column.mainAxisAlignment, MainAxisAlignment.spaceBetween);
      expect(
        tester
            .widgetList<RotatedBox>(find.byType(RotatedBox))
            .map((box) => box.quarterTurns),
        [-3, -3],
      );
      expect(find.byIcon(Icons.arrow_back_ios), findsNothing);

      await tester.tap(find.byIcon(Icons.chevron_left));
      await tester.pump();
      expect(controller.previousCalls, 1);
    });

    testWidgets('horizontal Row keeps provided key and loop ignores disabled color',
        (tester) async {
      final config = _pluginConfig(loop: true);
      const controlKey = Key('row-key');
      await _pumpPlugin(
        tester,
        (context) => const SwiperControl(
          color: Color(0xFF112233),
          disableColor: Color(0xFF445566),
          key: controlKey,
        ).build(context, config),
      );

      final row = tester.widget<Row>(
        find.descendant(
            of: find.byKey(const Key('plugin')), matching: find.byType(Row)),
      );
      expect(row.key, controlKey);
      expect(row.mainAxisAlignment, MainAxisAlignment.spaceBetween);
      expect(
        tester.widget<Icon>(find.byIcon(Icons.arrow_back_ios)).color,
        const Color(0xFF112233),
      );
    });
  });

  group('pagination builders', () {
    testWidgets('dot pagination renders active and inactive dots with custom sizes',
        (tester) async {
      const builder = DotSwiperPaginationBuilder(
        color: Color(0xFF00AA00),
        activeColor: Color(0xFF0000FF),
        size: 8,
        activeSize: 12,
        space: 2,
      );
      await _pumpPlugin(
        tester,
        (context) => builder.build(context, _pluginConfig(activeIndex: 1)),
      );

      expect(
        find.descendant(
            of: find.byKey(const Key('plugin')), matching: find.byType(Row)),
        findsOneWidget,
      );
      expect(find.byKey(const Key('pagination_0')), findsOneWidget);
      expect(find.byKey(const Key('pagination_1')), findsOneWidget);
      expect(find.byKey(const Key('pagination_2')), findsOneWidget);

      final activeOuter =
          tester.widget<Container>(find.byKey(const Key('pagination_1')));
      expect(activeOuter.margin, const EdgeInsets.all(2));
      final activeInner = tester.widget<Container>(
        find.descendant(
          of: find.byKey(const Key('pagination_1')),
          matching: find.byType(Container),
        ),
      );
      expect(activeInner.color, const Color(0xFF0000FF));
      expect(activeInner.constraints,
          BoxConstraints.tightFor(width: 12, height: 12));

      final inactiveInner = tester.widget<Container>(
        find.descendant(
          of: find.byKey(const Key('pagination_0')),
          matching: find.byType(Container),
        ),
      );
      expect(inactiveInner.color, const Color(0xFF00AA00));
      expect(inactiveInner.constraints,
          BoxConstraints.tightFor(width: 8, height: 8));
    });

    testWidgets('dot pagination falls back to theme colors and supports vertical layout',
        (tester) async {
      const builder = DotSwiperPaginationBuilder(size: 10, activeSize: 14, space: 4);
      await _pumpPlugin(
        tester,
        (context) => builder.build(context, _pluginConfig(activeIndex: 0)),
      );

      final activeInner = tester.widget<Container>(
        find.descendant(
          of: find.byKey(const Key('pagination_0')),
          matching: find.byType(Container),
        ),
      );
      final inactiveInner = tester.widget<Container>(
        find.descendant(
          of: find.byKey(const Key('pagination_1')),
          matching: find.byType(Container),
        ),
      );
      expect(activeInner.color, const Color(0xFFAA0000));
      expect(inactiveInner.color, const Color(0xFFEEEEEE));

      await _pumpPlugin(
        tester,
        (context) => builder.build(
          context,
          _pluginConfig(activeIndex: 0, scrollDirection: Axis.vertical),
        ),
      );
      expect(
        find.descendant(
            of: find.byKey(const Key('plugin')), matching: find.byType(Column)),
        findsOneWidget,
      );
      expect(
        find.descendant(
            of: find.byKey(const Key('plugin')), matching: find.byType(Row)),
        findsNothing,
      );
    });

    testWidgets('dot pagination only applies theme to missing colors', (tester) async {
      const builder = DotSwiperPaginationBuilder(activeColor: Color(0xFF0000FF));
      await _pumpPlugin(
        tester,
        (context) => builder.build(context, _pluginConfig(activeIndex: 1)),
      );
      final activeInner = tester.widget<Container>(
        find.descendant(
          of: find.byKey(const Key('pagination_1')),
          matching: find.byType(Container),
        ),
      );
      final inactiveInner = tester.widget<Container>(
        find.descendant(
          of: find.byKey(const Key('pagination_0')),
          matching: find.byType(Container),
        ),
      );
      expect(activeInner.color, const Color(0xFF0000FF));
      expect(inactiveInner.color, const Color(0xFFEEEEEE));
    });

    testWidgets('dot pagination uses PageIndicator for animated indicator layouts',
        (tester) async {
      final pageController = PageController();
      addTearDown(pageController.dispose);
      const builder = DotSwiperPaginationBuilder(
        color: Color(0xFF00AA00),
        activeColor: Color(0xFF0000FF),
        size: 9,
        space: 5,
      );

      await _pumpPlugin(
        tester,
        (context) => builder.build(
          context,
          _pluginConfig(
            indicatorLayout: PageIndicatorLayout.COLOR,
            layout: SwiperLayout.DEFAULT,
            pageController: pageController,
            activeIndex: 0,
          ),
        ),
      );

      final indicator = tester.widget<PageIndicator>(find.byType(PageIndicator));
      expect(indicator.count, 3);
      expect(indicator.controller, same(pageController));
      expect(indicator.layout, PageIndicatorLayout.COLOR);
      expect(indicator.size, 9);
      expect(indicator.space, 5);
      expect(indicator.activeColor, const Color(0xFF0000FF));
      expect(indicator.color, const Color(0xFF00AA00));

      await _pumpPlugin(
        tester,
        (context) => builder.build(
          context,
          _pluginConfig(
            indicatorLayout: PageIndicatorLayout.COLOR,
            layout: SwiperLayout.STACK,
            activeIndex: 0,
          ),
        ),
      );
      expect(find.byType(PageIndicator), findsNothing);
      expect(find.byKey(const Key('pagination_0')), findsOneWidget);
    });

    testWidgets('rect pagination renders sized rects with keys, colors and orientation',
        (tester) async {
      const builder = RectSwiperPaginationBuilder(
        color: Color(0xFF00AA00),
        activeColor: Color(0xFF0000FF),
        size: Size(8, 2),
        activeSize: Size(20, 5),
        space: 3,
      );
      await _pumpPlugin(
        tester,
        (context) => builder.build(context, _pluginConfig(activeIndex: 1)),
      );

      final activeRect = tester.widget<Container>(find.byKey(const Key('pagination_1')));
      expect(activeRect.color, const Color(0xFF0000FF));
      expect(activeRect.margin, const EdgeInsets.all(3));
      final activeBox = tester.widget<SizedBox>(
        find.ancestor(
          of: find.byKey(const Key('pagination_1')),
          matching: find.byType(SizedBox),
        ).first,
      );
      expect(activeBox.width, 20);
      expect(activeBox.height, 5);

      final inactiveRect = tester.widget<Container>(find.byKey(const Key('pagination_0')));
      expect(inactiveRect.color, const Color(0xFF00AA00));
      final inactiveBox = tester.widget<SizedBox>(
        find.ancestor(
          of: find.byKey(const Key('pagination_0')),
          matching: find.byType(SizedBox),
        ).first,
      );
      expect(inactiveBox.width, 8);
      expect(inactiveBox.height, 2);

      await _pumpPlugin(
        tester,
        (context) => builder.build(
          context,
          _pluginConfig(activeIndex: 0, scrollDirection: Axis.vertical),
        ),
      );
      expect(
        find.descendant(
            of: find.byKey(const Key('plugin')), matching: find.byType(Column)),
        findsOneWidget,
      );
    });

    testWidgets('rect pagination uses theme defaults and supports big counts',
        (tester) async {
      const builder = RectSwiperPaginationBuilder();
      await _pumpPlugin(
        tester,
        (context) => builder.build(
          context,
          _pluginConfig(itemCount: 21, activeIndex: 4, scrollDirection: Axis.horizontal),
        ),
      );

      expect(find.byKey(const Key('pagination_20')), findsOneWidget);
      expect(
        tester.widget<Container>(find.byKey(const Key('pagination_4'))).color,
        const Color(0xFFAA0000),
      );
      expect(
        tester.widget<Container>(find.byKey(const Key('pagination_0'))).color,
        const Color(0xFFEEEEEE),
      );
    });

    testWidgets('dot pagination supports big counts', (tester) async {
      const builder = DotSwiperPaginationBuilder();
      await _pumpPlugin(
        tester,
        (context) => builder.build(
          context,
          _pluginConfig(itemCount: 21, activeIndex: 4, scrollDirection: Axis.horizontal),
        ),
      );
      expect(find.byKey(const Key('pagination_20')), findsOneWidget);
    });

    testWidgets('fraction pagination renders horizontal and vertical text layouts',
        (tester) async {
      const builder = FractionPaginationBuilder(
        key: Key('fraction-key'),
        color: Color(0xFF00AA00),
        activeColor: Color(0xFF0000FF),
        fontSize: 12,
        activeFontSize: 30,
      );
      await _pumpPlugin(
        tester,
        (context) => builder.build(
          context,
          _pluginConfig(itemCount: 3, activeIndex: 1),
        ),
      );

      expect(find.byKey(const Key('fraction-key')), findsOneWidget);
      final indexText = tester.widget<Text>(find.text('2'));
      expect(indexText.style?.color, const Color(0xFF0000FF));
      expect(indexText.style?.fontSize, 30);
      final countText = tester.widget<Text>(find.text(' / 3'));
      expect(countText.style?.color, const Color(0xFF00AA00));
      expect(countText.style?.fontSize, 12);

      await _pumpPlugin(
        tester,
        (context) => builder.build(
          context,
          _pluginConfig(
            itemCount: 4,
            activeIndex: 2,
            scrollDirection: Axis.vertical,
          ),
        ),
      );
      expect(find.text('3'), findsOneWidget);
      expect(find.text('/'), findsOneWidget);
      expect(find.text('4'), findsOneWidget);
      expect(
        find.descendant(
            of: find.byKey(const Key('plugin')), matching: find.byType(Column)),
        findsOneWidget,
      );
    });

    testWidgets('fraction pagination uses theme colors by default', (tester) async {
      const builder = FractionPaginationBuilder();
      await _pumpPlugin(
        tester,
        (context) => builder.build(
          context,
          _pluginConfig(itemCount: 4, activeIndex: 0),
        ),
      );
      expect(tester.widget<Text>(find.text('1')).style?.color,
          const Color(0xFFAA0000));
      expect(tester.widget<Text>(find.text(' / 4')).style?.color,
          const Color(0xFFEEEEEE));
    });

    testWidgets('SwiperPagination alignment, margin, outer flag and custom builder',
        (tester) async {
      const pagination = SwiperPagination(key: Key('pagination-key'));

      await _pumpPlugin(
        tester,
        (context) => pagination.build(
          context,
          _pluginConfig(activeIndex: 0, outer: false),
        ),
      );
      expect(
        tester.widget<Align>(find.byKey(const Key('pagination-key'))).alignment,
        Alignment.bottomCenter,
      );
      expect(find.byKey(const Key('pagination_0')), findsOneWidget);
      expect(
        tester
            .widgetList<Container>(find.byType(Container))
            .where((c) => c.margin == const EdgeInsets.all(10)),
        hasLength(1),
      );

      await _pumpPlugin(
        tester,
        (context) => pagination.build(
          context,
          _pluginConfig(
            activeIndex: 0,
            outer: false,
            scrollDirection: Axis.vertical,
          ),
        ),
      );
      expect(
        tester.widget<Align>(find.byKey(const Key('pagination-key'))).alignment,
        Alignment.centerRight,
      );

      final aligned = SwiperPagination(
        key: const Key('aligned-key'),
        alignment: Alignment.topLeft,
        margin: const EdgeInsets.all(4),
        builder: SwiperCustomPagination(
          builder: _customPaginationBuilder,
        ),
      );
      await _pumpPlugin(
        tester,
        (context) => aligned.build(context, _pluginConfig(activeIndex: 2, outer: false)),
      );
      expect(
        tester.widget<Align>(find.byKey(const Key('aligned-key'))).alignment,
        Alignment.topLeft,
      );
      expect(find.text('custom-2-3'), findsOneWidget);

      await _pumpPlugin(
        tester,
        (context) => aligned.build(
          context,
          _pluginConfig(activeIndex: 1, outer: true),
        ),
      );
      expect(find.byKey(const Key('aligned-key')), findsNothing);
      expect(find.text('custom-1-3'), findsOneWidget);
    });
  });

  group('transformers and controllers', () {
    test('ScaleAndFadeTransformer applies scale, fade or both', () {
      const child = SizedBox();
      final info = TransformInfo(fromIndex: 0, position: 0.25);

      final scaled = ScaleAndFadeTransformer(scale: 0.8, fade: null)
          .transform(child, info);
      expect(scaled, isA<Transform>());
      expect((scaled as Transform).transform.entry(0, 0), closeTo(0.95, 1e-9));

      final faded = ScaleAndFadeTransformer(scale: null, fade: 0.4)
          .transform(child, info);
      expect(faded, isA<Opacity>());
      expect((faded as Opacity).opacity, closeTo(0.4 + 0.75 * 0.6, 1e-9));

      final both = ScaleAndFadeTransformer(scale: 0.8, fade: 0.4)
          .transform(child, info);
      expect(both, isA<Opacity>());
      expect((both as Opacity).child, isA<Transform>());

      final none = ScaleAndFadeTransformer(scale: null, fade: null)
          .transform(child, info);
      expect(none, same(child));

      final atCenter = ScaleAndFadeTransformer()
          .transform(child, TransformInfo(fromIndex: 0, position: 0));
      expect((atCenter as Opacity).opacity, closeTo(1.0, 1e-9));
      expect((atCenter.child as Transform).transform.entry(0, 0),
          closeTo(1.0, 1e-9));
    });

    test('index controller events expose targets, steps and futures', () async {
      final controller = IndexController();
      addTearDown(controller.dispose);
      final events = <IndexControllerEventBase>[];
      controller.addListener(() => events.add(controller.event!));

      final moveFuture = controller.move(2, animation: false);
      final moveEvent = controller.event as MoveIndexControllerEvent;
      expect(moveEvent.newIndex, 2);
      expect(moveEvent.oldIndex, 0);
      expect(moveEvent.targetPosition, 1);
      expect(moveEvent.animation, isFalse);
      expect(events, [moveEvent]);
      moveEvent.complete();
      await moveFuture;
      moveEvent.complete();

      controller.index = 5;
      final backFuture = controller.move(1);
      final backEvent = controller.event as MoveIndexControllerEvent;
      expect(backEvent.newIndex, 1);
      expect(backEvent.oldIndex, 5);
      expect(backEvent.targetPosition, 0);
      expect(backEvent.animation, isTrue);
      backEvent.complete();
      await backFuture;

      final nextFuture = controller.next();
      final nextEvent = controller.event as NextIndexControllerEvent;
      expect(nextEvent.step, 1);
      expect(nextEvent.targetPosition, 0);
      expect(nextEvent.animation, isTrue);
      expect(
        nextEvent.calcNextIndex(
            currentIndex: 1, itemCount: 3, loop: false, reverse: false),
        2,
      );
      expect(
        nextEvent.calcNextIndex(
            currentIndex: 2, itemCount: 3, loop: false, reverse: false),
        2,
      );
      expect(
        nextEvent.calcNextIndex(
            currentIndex: 2, itemCount: 3, loop: true, reverse: false),
        3,
      );
      expect(
        nextEvent.calcNextIndex(
            currentIndex: 1, itemCount: 3, loop: true, reverse: true),
        0,
      );
      nextEvent.complete();
      await nextFuture;

      final prevFuture = controller.previous(animation: false);
      final prevEvent = controller.event as PrevIndexControllerEvent;
      expect(prevEvent.step, -1);
      expect(prevEvent.targetPosition, 1);
      expect(prevEvent.animation, isFalse);
      expect(
        prevEvent.calcNextIndex(
            currentIndex: 0, itemCount: 3, loop: false, reverse: false),
        0,
      );
      expect(
        prevEvent.calcNextIndex(
            currentIndex: 0, itemCount: 3, loop: true, reverse: false),
        -1,
      );
      expect(
        prevEvent.calcNextIndex(
            currentIndex: 1, itemCount: 3, loop: false, reverse: true),
        2,
      );
      prevEvent.complete();
      await prevFuture;
    });

    test('SwiperController emits autoplay events and notifies listeners', () {
      final controller = SwiperController();
      addTearDown(controller.dispose);
      int notifications = 0;
      controller.addListener(() => notifications++);

      controller.startAutoplay(animation: false);
      final start = controller.event as AutoPlaySwiperControllerEvent;
      expect(start.autoplay, isTrue);
      expect(start.animation, isFalse);

      controller.stopAutoplay();
      final stop = controller.event as AutoPlaySwiperControllerEvent;
      expect(stop.autoplay, isFalse);
      expect(stop.animation, isTrue);
      expect(notifications, 2);

      final explicitStart =
          AutoPlaySwiperControllerEvent.start(animation: true);
      final explicitStop = AutoPlaySwiperControllerEvent.stop(animation: false);
      expect(explicitStart.autoplay, isTrue);
      expect(explicitStart.animation, isTrue);
      expect(explicitStop.autoplay, isFalse);
      expect(explicitStop.animation, isFalse);
    });

    test('CustomLayoutOption and TransformBuilder implementations compose values', () {
      final option = CustomLayoutOption(startIndex: -1, stateCount: 3)
        ..addOpacity([0.5, 1.0])
        ..addTranslate([const Offset(0, 0), const Offset(10, 0)])
        ..addScale([0.5, 1.0], Alignment.center)
        ..addRotate([0.0, 1.0]);
      expect(option.startIndex, -1);
      expect(option.stateCount, 3);
      expect(option.builders, hasLength(4));

      final child = const Text('child');
      for (final builder in option.builders) {
        final built = builder.build(0, 0.5, child);
        expect(built, isNotNull);
      }
    });
  });
}

Widget _customPaginationBuilder(BuildContext context, SwiperPluginConfig config) {
  return Text('custom-${config.activeIndex}-${config.itemCount}');
}
