import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_sixvalley_ecommerce/features/product/widgets/latest_product/stacked_swiper/transformer_page_view/index_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/product/widgets/latest_product/stacked_swiper/transformer_page_view/parallax.dart';
import 'package:flutter_sixvalley_ecommerce/features/product/widgets/latest_product/stacked_swiper/transformer_page_view/transformer_page_view.dart';

class _RecordingCanvas implements Canvas {
  final List<Map<String, Object?>> rects = [];

  @override
  void drawRect(Rect rect, Paint paint) {
    rects.add({'rect': rect, 'color': paint.color});
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

Color _expectedOverlay(int rgb, double opacity) {
  var normalized = opacity;
  if (normalized > 1) normalized -= 1.0;
  if (normalized < 0) normalized += 1.0;
  final alpha = (0xff * normalized).toInt();
  return Color((alpha << 24) | (rgb & 0x00ffffff));
}

Widget _view({
  int itemCount = 3,
  int? index,
  bool loop = false,
  double viewportFraction = 1.0,
  bool allowImplicitScrolling = false,
  PageTransformer? transformer,
  TransformerPageController? pageController,
  IndexController? controller,
  ValueChanged<int>? onPageChanged,
  ScrollPhysics? physics,
  Axis scrollDirection = Axis.horizontal,
  Duration duration = const Duration(milliseconds: 100),
  Curve curve = Curves.ease,
  bool pageSnapping = true,
  IndexedWidgetBuilder? itemBuilder,
}) {
  return MaterialApp(
    home: Scaffold(
      body: SizedBox(
        width: 300,
        height: 200,
        child: TransformerPageView(
          itemCount: itemCount,
          index: index,
          loop: loop,
          viewportFraction: viewportFraction,
          allowImplicitScrolling: allowImplicitScrolling,
          transformer: transformer,
          pageController: pageController,
          controller: controller,
          onPageChanged: onPageChanged,
          physics: physics,
          scrollDirection: scrollDirection,
          duration: duration,
          curve: curve,
          pageSnapping: pageSnapping,
          itemBuilder:
              itemBuilder ?? (context, i) => Center(child: Text('Page $i')),
        ),
      ),
    ),
  );
}

void main() {
  group('ColorPainter', () {
    const c0 = Color(0xFF102030);
    const c1 = Color(0xFF445566);
    const c2 = Color(0xFF778899);

    test('paints base color and skips overlay when done or at index bounds', () {
      final canvas = _RecordingCanvas();
      final doneInfo = TransformInfo(
        fromIndex: 1,
        done: true,
        position: 0,
        forward: true,
        viewportFraction: 1,
      );
      final painter = ColorPainter(Paint(), doneInfo, const [c0, c1, c2]);
      painter.paint(canvas, const Size(120, 45));

      expect(canvas.rects, hasLength(1));
      expect(canvas.rects.single['rect'], const Rect.fromLTWH(0, 0, 120, 45));
      expect((canvas.rects.single['color'] as Color).toARGB32(),
          c1.toARGB32());

      final same = ColorPainter(Paint(), doneInfo, const [c0, c1, c2]);
      final other = ColorPainter(
        Paint(),
        TransformInfo(fromIndex: 1, done: true, position: 0),
        const [c0, c1, c2],
      );
      expect(painter.shouldRepaint(same), isFalse);
      expect(painter.shouldRepaint(other), isTrue);

      final lastCanvas = _RecordingCanvas();
      ColorPainter(
        Paint(),
        TransformInfo(
          fromIndex: 2,
          done: false,
          position: -0.4,
          forward: true,
          viewportFraction: 1,
        ),
        const [c0, c1, c2],
      ).paint(lastCanvas, const Size(10, 10));
      expect(lastCanvas.rects, hasLength(1));

      final firstBackwardCanvas = _RecordingCanvas();
      ColorPainter(
        Paint(),
        TransformInfo(
          fromIndex: 0,
          done: false,
          position: 0.4,
          forward: false,
          viewportFraction: 1,
        ),
        const [c0, c1, c2],
      ).paint(firstBackwardCanvas, const Size(10, 10));
      expect(firstBackwardCanvas.rects, hasLength(1));
    });

    test('forward overlay computes normalized opacity across positions', () {
      final cases = <Map<String, Object>>[
        {'position': 0.0, 'viewport': 1.0, 'opacity': 0.0},
        {'position': -0.25, 'viewport': 1.0, 'opacity': 0.25},
        {'position': 0.75, 'viewport': 1.0, 'opacity': 0.25},
        {'position': -1.5, 'viewport': 1.0, 'opacity': 0.5},
        {'position': 1.5, 'viewport': 1.0, 'opacity': 0.5},
        {'position': -1.0, 'viewport': 2.0, 'opacity': 0.5},
      ];
      for (final item in cases) {
        final canvas = _RecordingCanvas();
        ColorPainter(
          Paint(),
          TransformInfo(
            fromIndex: 0,
            done: false,
            position: item['position'] as double,
            forward: true,
            viewportFraction: item['viewport'] as double,
          ),
          const [c0, c1, c2],
        ).paint(canvas, const Size(80, 30));

        expect(canvas.rects, hasLength(2));
        expect((canvas.rects.first['color'] as Color).toARGB32(),
            c0.toARGB32());
        expect((canvas.rects.last['color'] as Color).toARGB32(),
            _expectedOverlay(c1.toARGB32(), item['opacity'] as double)
                .toARGB32(),
            reason: 'position ${item['position']} viewport ${item['viewport']}');
      }
    });

    test('backward overlay computes normalized opacity across positions', () {
      final cases = <Map<String, Object>>[
        {'position': 0.0, 'viewport': 1.0, 'opacity': 1.0},
        {'position': 0.25, 'viewport': 1.0, 'opacity': 0.25},
        {'position': -0.75, 'viewport': 1.0, 'opacity': 0.25},
        {'position': 1.5, 'viewport': 1.0, 'opacity': 0.5},
        {'position': -1.5, 'viewport': 1.0, 'opacity': 0.5},
        {'position': 1.0, 'viewport': 2.0, 'opacity': 0.5},
      ];
      for (final item in cases) {
        final canvas = _RecordingCanvas();
        ColorPainter(
          Paint(),
          TransformInfo(
            fromIndex: 1,
            done: false,
            position: item['position'] as double,
            forward: false,
            viewportFraction: item['viewport'] as double,
          ),
          const [c0, c1, c2],
        ).paint(canvas, const Size(80, 30));

        expect(canvas.rects, hasLength(2));
        expect((canvas.rects.first['color'] as Color).toARGB32(),
            c1.toARGB32());
        expect((canvas.rects.last['color'] as Color).toARGB32(),
            _expectedOverlay(c0.toARGB32(), item['opacity'] as double)
                .toARGB32(),
            reason: 'position ${item['position']} viewport ${item['viewport']}');
      }
    });
  });

  group('Parallax widgets', () {
    testWidgets('ParallaxContainer fades and translates according to position',
        (tester) async {
      await tester.pumpWidget(
        const Directionality(
          textDirection: TextDirection.ltr,
          child: ParallaxContainer(
            position: 0.25,
            child: Text('child'),
          ),
        ),
      );

      expect(tester.widget<Opacity>(find.byType(Opacity)).opacity,
          closeTo(0.75, 1e-9));
      expect(
        tester
            .widget<Transform>(find.byType(Transform))
            .transform
            .getTranslation()
            .x,
        closeTo(25.0, 1e-9),
      );
      expect(find.text('child'), findsOneWidget);

      await tester.pumpWidget(
        const Directionality(
          textDirection: TextDirection.ltr,
          child: ParallaxContainer(
            position: 2,
            translationFactor: 10,
            opacityFactor: 0.5,
            child: Text('child'),
          ),
        ),
      );
      expect(tester.widget<Opacity>(find.byType(Opacity)).opacity, 0.0);
      expect(
        tester
            .widget<Transform>(find.byType(Transform))
            .transform
            .getTranslation()
            .x,
        closeTo(20.0, 1e-9),
      );
    });

    testWidgets('ParallaxColor paints through ColorPainter and keeps child',
        (tester) async {
      final info = TransformInfo(fromIndex: 0, done: true, position: 0);
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: KeyedSubtree(
            key: const Key('parallax'),
            child: ParallaxColor(
              info: info,
              colors: const [Color(0xFF112233)],
              child: const SizedBox(width: 20, height: 10, child: Text('p')),
            ),
          ),
        ),
      );

      final customPaint = tester.widget<CustomPaint>(
        find
            .descendant(
              of: find.byKey(const Key('parallax')),
              matching: find.byType(CustomPaint),
            )
            .first,
      );
      expect(customPaint.painter, isA<ColorPainter>());
      final painter = customPaint.painter as ColorPainter;
      expect(painter.info, same(info));
      expect(painter.colors, const [Color(0xFF112233)]);
      expect(find.text('p'), findsOneWidget);
    });
  });

  group('TransformerPageController', () {
    test('maps real and render indices for plain, reverse, loop and empty states', () {
      final plain = TransformerPageController(itemCount: 3, loop: false);
      addTearDown(plain.dispose);
      expect(plain.getRealItemCount(), 3);
      expect(plain.initialPage, 0);
      expect(plain.getRenderIndexFromRealIndex(0), 0);
      expect(plain.getRenderIndexFromRealIndex(2), 2);
      expect(plain.getRealIndexFromRenderIndex(1), 1);

      final reverse =
          TransformerPageController(itemCount: 3, loop: false, reverse: true, initialPage: 1);
      addTearDown(reverse.dispose);
      expect(reverse.reverse, isTrue);
      expect(reverse.initialPage, 1);
      expect(reverse.getRenderIndexFromRealIndex(0), 2);
      expect(reverse.getRenderIndexFromRealIndex(1), 1);
      expect(reverse.getRenderIndexFromRealIndex(2), 0);
      expect(reverse.getRealIndexFromRenderIndex(0), 2);

      final loop = TransformerPageController(itemCount: 3, loop: true, initialPage: 0);
      addTearDown(loop.dispose);
      expect(loop.loop, isTrue);
      expect(loop.getRealItemCount(), 3 + kMaxValue);
      expect(loop.initialPage, kMiddleValue);
      expect(loop.getRenderIndexFromRealIndex(kMiddleValue), 0);
      expect(loop.getRenderIndexFromRealIndex(kMiddleValue + 1), 1);
      expect(loop.getRenderIndexFromRealIndex(kMiddleValue + 5), 2);
      expect(loop.getRenderIndexFromRealIndex(kMiddleValue - 1), 2);
      expect(loop.getRealIndexFromRenderIndex(0), kMiddleValue);
      expect(loop.getRealIndexFromRenderIndex(2), kMiddleValue + 2);

      final empty = TransformerPageController(itemCount: 0, loop: false);
      addTearDown(empty.dispose);
      expect(empty.getRealItemCount(), 0);
      expect(empty.getRenderIndexFromRealIndex(4), 0);
      expect(empty.getRenderIndexFromRealIndex(kMiddleValue + 2), 0);

      final loopReverse = TransformerPageController(
        itemCount: 4,
        loop: true,
        reverse: true,
        initialPage: 1,
      );
      addTearDown(loopReverse.dispose);
      expect(loopReverse.getRenderIndexFromRealIndex(kMiddleValue + 1), 2);
      expect(loopReverse.getRealIndexFromRenderIndex(2), kMiddleValue + 1);
    });

    test('static index helpers and page controller factory', () {
      expect(
        TransformerPageView.getRealIndexFromRenderIndex(
          reverse: false,
          index: 2,
          itemCount: 4,
          loop: false,
        ),
        2,
      );
      expect(
        TransformerPageView.getRealIndexFromRenderIndex(
          reverse: true,
          index: 1,
          itemCount: 4,
          loop: false,
        ),
        2,
      );
      expect(
        TransformerPageView.getRealIndexFromRenderIndex(
          reverse: false,
          index: 1,
          itemCount: 4,
          loop: true,
        ),
        kMiddleValue + 1,
      );
      expect(
        TransformerPageView.getRealIndexFromRenderIndex(
          reverse: true,
          index: 1,
          itemCount: 4,
          loop: true,
        ),
        kMiddleValue + 2,
      );

      final controller = TransformerPageView.createPageController(
        reverse: false,
        index: 1,
        itemCount: 3,
        loop: false,
        viewportFraction: 0.8,
      );
      addTearDown(controller.dispose);
      expect(controller.initialPage, 1);
      expect(controller.viewportFraction, 0.8);

      final loopController = TransformerPageView.createPageController(
        reverse: true,
        index: 0,
        itemCount: 3,
        loop: true,
        viewportFraction: 1.0,
      );
      addTearDown(loopController.dispose);
      expect(loopController.initialPage, kMiddleValue + 2);
    });

    test('PageTransformerBuilder delegates to its builder', () {
      final info = TransformInfo(fromIndex: 0);
      const child = Text('child');
      final transformer = PageTransformerBuilder(
        reverse: true,
        builder: (widget, transformInfo) =>
            Column(children: [widget, Text('${transformInfo.fromIndex}')]),
      );
      expect(transformer.reverse, isTrue);
      final built = transformer.transform(child, info);
      expect(built, isA<Column>());
      final column = built as Column;
      expect(column.children.first, same(child));
      expect((column.children.last as Text).data, '0');
    });
  });

  group('TransformerPageView', () {
    testWidgets('children factory renders child widgets with defaults',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 300,
              height: 200,
              child: TransformerPageView.children(
                loop: false,
                children: const [Text('C0'), Text('C1'), Text('C2')],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('C0'), findsOneWidget);
      final view =
          tester.widget<TransformerPageView>(find.byType(TransformerPageView));
      expect(view.itemCount, 3);
      expect(view.loop, isFalse);
      expect(view.pageSnapping, isTrue);
      expect(view.allowImplicitScrolling, isFalse);
      expect(view.duration, const Duration(milliseconds: kDefaultTransactionDuration));
    });

    testWidgets('transformer receives size, index and position info',
        (tester) async {
      final infos = <TransformInfo>[];
      final transformer = PageTransformerBuilder(builder: (child, info) {
        infos.add(info);
        return KeyedSubtree(key: ValueKey('t-${info.index}'), child: child);
      });

      await tester.pumpWidget(_view(transformer: transformer));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byKey(const ValueKey('t-0')), findsOneWidget);
      expect(find.text('Page 0'), findsOneWidget);
      expect(infos, isNotEmpty);
      final zero = infos.lastWhere((info) => info.index == 0);
      expect(zero.width, greaterThan(0));
      expect(zero.height, greaterThan(0));
      expect(zero.activeIndex, 0);
      expect(zero.fromIndex, 0);
      expect(zero.viewportFraction, 1.0);
      expect(zero.scrollDirection, Axis.horizontal);
      expect(zero.done, isFalse);
      expect(zero.position, closeTo(0, 1e-9));
    });

    testWidgets('didUpdateWidget animates to new index with same page controller',
        (tester) async {
      final pageController = TransformerPageController(itemCount: 3, loop: false);
      addTearDown(pageController.dispose);
      final changed = <int>[];
      final transformer = PageTransformerBuilder(
        builder: (child, info) =>
            KeyedSubtree(key: ValueKey('t-${info.index}'), child: child),
      );

      await tester.pumpWidget(_view(
        pageController: pageController,
        transformer: transformer,
        index: 0,
        onPageChanged: changed.add,
      ));
      await tester.pumpAndSettle();
      expect(find.text('Page 0'), findsOneWidget);

      await tester.pumpWidget(_view(
        pageController: pageController,
        transformer: transformer,
        index: 1,
        onPageChanged: changed.add,
        duration: const Duration(milliseconds: 50),
      ));
      await tester.pumpAndSettle();

      expect(changed, [1]);
      expect(find.text('Page 1'), findsOneWidget);
      expect(pageController.page, closeTo(1.0, 1e-6));
    });

    testWidgets('didUpdateWidget adopts a new external page controller',
        (tester) async {
      final p0 = TransformerPageController(itemCount: 3, loop: false);
      final p1 = TransformerPageController(itemCount: 3, loop: false);
      addTearDown(p0.dispose);
      addTearDown(p1.dispose);
      final changed = <int>[];

      await tester.pumpWidget(_view(
        pageController: p0,
        index: 0,
        onPageChanged: changed.add,
      ));
      await tester.pumpAndSettle();
      expect(find.text('Page 0'), findsOneWidget);

      await tester.pumpWidget(_view(
        pageController: p1,
        index: 0,
        onPageChanged: changed.add,
      ));
      await tester.pumpAndSettle();
      expect(find.text('Page 0'), findsOneWidget);

      await tester.pumpWidget(_view(
        pageController: p1,
        index: 2,
        onPageChanged: changed.add,
        duration: const Duration(milliseconds: 50),
      ));
      await tester.pumpAndSettle();
      expect(changed, [2]);
      expect(find.text('Page 2'), findsOneWidget);
    });

    testWidgets('didUpdateWidget honors an explicit index with an internal controller',
        (tester) async {
      final changed = <int>[];

      await tester.pumpWidget(_view(onPageChanged: changed.add));
      await tester.pumpAndSettle();
      expect(find.text('Page 0'), findsOneWidget);

      await tester.pumpWidget(_view(index: 1, onPageChanged: changed.add));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(changed, [1]);
      expect(find.text('Page 1'), findsOneWidget);
    });

    testWidgets('didUpdateWidget toggles transformer and swaps index controller listener',
        (tester) async {
      final pageController = TransformerPageController(itemCount: 3, loop: false);
      addTearDown(pageController.dispose);
      final c1 = IndexController();
      final c2 = IndexController();
      addTearDown(c1.dispose);
      addTearDown(c2.dispose);
      final changed = <int>[];
      final seen = <int>[];

      await tester.pumpWidget(_view(
        pageController: pageController,
        controller: c1,
        onPageChanged: changed.add,
      ));
      await tester.pumpAndSettle();
      expect(find.text('Page 0'), findsOneWidget);

      await tester.pumpWidget(_view(
        pageController: pageController,
        controller: c1,
        onPageChanged: changed.add,
        duration: const Duration(milliseconds: 50),
        transformer: PageTransformerBuilder(builder: (child, info) {
          seen.add(info.index ?? -1);
          return child;
        }),
      ));
      await tester.pumpAndSettle();
      expect(seen, isNotEmpty);

      final moveForward = c1.move(1, animation: true);
      await tester.pumpAndSettle();
      await moveForward;
      expect(changed, [1]);
      expect(find.text('Page 1'), findsOneWidget);

      await tester.pumpWidget(_view(
        pageController: pageController,
        controller: c2,
        onPageChanged: changed.add,
        duration: const Duration(milliseconds: 50),
        transformer: PageTransformerBuilder(builder: (child, info) => child),
      ));
      await tester.pumpAndSettle();
      expect(changed, [1]);
      expect(find.text('Page 1'), findsOneWidget);

      unawaited(c1.move(2, animation: true));
      await tester.pumpAndSettle();
      expect(changed, [1]);
      expect(find.text('Page 1'), findsOneWidget);

      final moveToTwo = c2.move(2, animation: true);
      await tester.pumpAndSettle();
      await moveToTwo;
      expect(changed, [1, 2]);
      expect(find.text('Page 2'), findsOneWidget);

      await tester.pumpWidget(_view(
        pageController: pageController,
        controller: c2,
        onPageChanged: changed.add,
      ));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Page 2'), findsOneWidget);
    });

    testWidgets('drag scrolls a page and reports forward scroll info',
        (tester) async {
      final infos = <TransformInfo>[];
      final changed = <int>[];
      final transformer = PageTransformerBuilder(builder: (child, info) {
        infos.add(info);
        return KeyedSubtree(key: ValueKey('scroll-${info.index}'), child: child);
      });

      await tester.pumpWidget(_view(
        transformer: transformer,
        onPageChanged: changed.add,
        duration: const Duration(milliseconds: 100),
      ));
      await tester.pumpAndSettle();
      expect(find.text('Page 0'), findsOneWidget);

      await tester.drag(find.byType(PageView), const Offset(-250, 0));
      await tester.pumpAndSettle();

      expect(changed, [1]);
      expect(find.text('Page 1'), findsOneWidget);
      expect(infos.any((info) => info.fromIndex == 0), isTrue);
      expect(infos.any((info) => info.forward == true), isTrue);
    });

    testWidgets('move event completes immediately without animation when animation is false',
        (tester) async {
      final pageController = TransformerPageController(itemCount: 3, loop: false);
      addTearDown(pageController.dispose);
      final controller = IndexController();
      addTearDown(controller.dispose);
      final changed = <int>[];

      await tester.pumpWidget(_view(
        pageController: pageController,
        controller: controller,
        onPageChanged: changed.add,
      ));
      await tester.pumpAndSettle();

      final future = controller.move(2, animation: false);
      await tester.pumpAndSettle();
      await future;

      expect(changed, isEmpty);
      expect(find.text('Page 0'), findsOneWidget);
    });
  });
}
