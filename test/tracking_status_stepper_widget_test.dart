import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:flutter_sixvalley_ecommerce/common/basewidget/custom_asset_image_widget.dart';
import 'package:flutter_sixvalley_ecommerce/features/order/domain/models/order_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/order_details/controllers/order_details_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/tracking/widgets/line_dashed_widget.dart';
import 'package:flutter_sixvalley_ecommerce/features/tracking/widgets/status_stepper_widget.dart';
import 'package:flutter_sixvalley_ecommerce/helper/date_converter.dart';
import 'package:flutter_sixvalley_ecommerce/theme/controllers/theme_controller.dart';
import 'package:flutter_sixvalley_ecommerce/utill/dimensions.dart';
import 'package:flutter_sixvalley_ecommerce/utill/images.dart';

class _FakeTheme extends Fake with ChangeNotifier implements ThemeController {
  _FakeTheme({this.darkTheme = false});
  @override
  bool darkTheme;
}

class _FakeOrderDetails extends Fake
    with ChangeNotifier
    implements OrderDetailsController {
  @override
  Orders? orders;
}

Future<_FakeOrderDetails> _pump(
  WidgetTester tester,
  StatusStepperWidget widget, {
  bool darkTheme = false,
  Orders? orders,
}) async {
  final orderDetails = _FakeOrderDetails()..orders = orders;
  await tester.pumpWidget(MultiProvider(
    providers: [
      ChangeNotifierProvider<ThemeController>.value(
          value: _FakeTheme(darkTheme: darkTheme)),
      ChangeNotifierProvider<OrderDetailsController>.value(value: orderDetails),
    ],
    child: MaterialApp(
      theme: ThemeData(
        primaryColor: const Color(0xFF0B5FFF),
        hintColor: const Color(0xFF777777),
        colorScheme: const ColorScheme.light(
          primary: Color(0xFF0B5FFF),
          error: Color(0xFFD32F2F),
          onTertiaryContainer: Color(0xFF00695C),
        ),
      ),
      home: Scaffold(
        body: SizedBox(width: 400, child: widget),
      ),
    ),
  ));
  return orderDetails;
}

List<CustomPainter> _paintersOf<T>(WidgetTester tester) => tester
    .widgetList<CustomPaint>(find.byType(CustomPaint))
    .map((w) => w.painter)
    .whereType<T>()
    .cast<CustomPainter>()
    .toList();

void main() {
  testWidgets('checked upcoming step renders bold title, solid line and check',
      (tester) async {
    await _pump(
      tester,
      const StatusStepperWidget(
        title: 'Order placed',
        icon: Images.homeImage,
        checked: true,
        isNextTrue: true,
        dateTime: '2026-01-02T15:04:05',
      ),
    );

    final context = tester.element(find.byType(StatusStepperWidget));
    final theme = Theme.of(context);
    final title = tester.widget<Text>(find.text('Order placed'));
    expect(title.style?.fontWeight, FontWeight.w600);
    expect(title.style?.fontSize, Dimensions.fontSizeDefault);
    expect(title.style?.color, theme.textTheme.bodyLarge?.color);
    expect(
        find.text(DateConverter.dateTimeStringToDateAndTime(
            '2026-01-02T15:04:05')),
        findsOneWidget);
    expect(find.byIcon(CupertinoIcons.checkmark_alt_circle_fill), findsOneWidget);

    final solid = _paintersOf<LineSolidWidget>(tester);
    expect(solid, hasLength(1));
    expect((solid.single as LineSolidWidget).color, theme.primaryColor);
    expect(_paintersOf<LineDashedWidget>(tester), isEmpty);

    final icon = tester.widget<CustomAssetImageWidget>(find.byWidgetPredicate(
        (w) => w is CustomAssetImageWidget && w.image == Images.homeImage));
    expect(icon.color, theme.primaryColor);
  });

  testWidgets('unchecked step renders regular hint title and dashed line',
      (tester) async {
    await _pump(
      tester,
      const StatusStepperWidget(
        title: 'Pending',
        icon: Images.homeImage,
      ),
    );

    final context = tester.element(find.byType(StatusStepperWidget));
    final theme = Theme.of(context);
    final title = tester.widget<Text>(find.text('Pending'));
    expect(title.style?.fontWeight, FontWeight.w400);
    expect(title.style?.color, theme.hintColor);
    expect(find.byType(Text), findsOneWidget);
    expect(find.byIcon(CupertinoIcons.checkmark_alt_circle_fill), findsNothing);
    expect(find.byIcon(Icons.cancel), findsNothing);
    expect(_paintersOf<LineSolidWidget>(tester), isEmpty);

    final dashed = _paintersOf<LineDashedWidget>(tester);
    expect(dashed, hasLength(1));
    expect((dashed.single as LineDashedWidget).color, theme.hintColor);

    final icon = tester.widget<CustomAssetImageWidget>(find.byWidgetPredicate(
        (w) => w is CustomAssetImageWidget && w.image == Images.homeImage));
    expect(icon.color, theme.hintColor);
  });

  testWidgets('canceled by customer draws solid line and check icon',
      (tester) async {
    await _pump(
      tester,
      const StatusStepperWidget(
        title: 'Canceled',
        icon: Images.homeImage,
        checked: true,
        isCanceled: true,
      ),
    );

    final context = tester.element(find.byType(StatusStepperWidget));
    final theme = Theme.of(context);
    expect(_paintersOf<LineSolidWidget>(tester), hasLength(1));
    expect(_paintersOf<LineDashedWidget>(tester), isEmpty);
    expect(find.byIcon(CupertinoIcons.checkmark_alt_circle_fill), findsOneWidget);
    expect(find.byIcon(Icons.cancel), findsNothing);
    final check = tester.widget<Icon>(
        find.byIcon(CupertinoIcons.checkmark_alt_circle_fill));
    expect(check.color, theme.colorScheme.onTertiaryContainer);
  });

  testWidgets('canceled status draws cancel icon and dashed line',
      (tester) async {
    await _pump(
      tester,
      const StatusStepperWidget(
        title: 'Canceled status',
        icon: Images.homeImage,
        isStatusCanceled: true,
        isCanceled: true,
      ),
    );

    final context = tester.element(find.byType(StatusStepperWidget));
    final theme = Theme.of(context);
    expect(find.byIcon(Icons.cancel), findsOneWidget);
    final cancel = tester.widget<Icon>(find.byIcon(Icons.cancel));
    expect(cancel.color, theme.colorScheme.error);
    expect(_paintersOf<LineDashedWidget>(tester), hasLength(1));
    expect(_paintersOf<LineSolidWidget>(tester), isEmpty);
    final title = tester.widget<Text>(find.text('Canceled status'));
    expect(title.style?.color, theme.hintColor);
    final icon = tester.widget<CustomAssetImageWidget>(find.byWidgetPredicate(
        (w) => w is CustomAssetImageWidget && w.image == Images.homeImage));
    expect(icon.color, theme.primaryColor);
  });

  testWidgets('last item hides the connector line', (tester) async {
    await _pump(
      tester,
      const StatusStepperWidget(
        title: 'Delivered',
        icon: Images.homeImage,
        checked: true,
        isLastItem: true,
      ),
    );

    expect(_paintersOf<LineSolidWidget>(tester), isEmpty);
    expect(_paintersOf<LineDashedWidget>(tester), isEmpty);
    expect(find.byIcon(CupertinoIcons.checkmark_alt_circle_fill), findsOneWidget);
  });

  testWidgets('order on the way shows check placeholder without delivery man',
      (tester) async {
    await _pump(
      tester,
      const StatusStepperWidget(
        title: 'On the way',
        icon: Images.homeImage,
        checked: true,
        statusKey: 'order_is_on_the_way',
      ),
    );

    expect(find.byIcon(CupertinoIcons.checkmark_alt_circle_fill), findsOneWidget);
    expect(
        find.byWidgetPredicate((w) =>
            w is CustomAssetImageWidget &&
            w.image == Images.storeChatIcon),
        findsNothing);
  });

  testWidgets('order on the way shows store chat icon when delivery man exists',
      (tester) async {
    await _pump(
      tester,
      const StatusStepperWidget(
        title: 'On the way',
        icon: Images.homeImage,
        checked: true,
        statusKey: 'order_is_on_the_way',
      ),
      orders: Orders(deliveryMan: DeliveryMan(id: 5, fName: 'Ali')),
    );

    expect(
        find.byWidgetPredicate((w) =>
            w is CustomAssetImageWidget &&
            w.image == Images.storeChatIcon),
        findsOneWidget);
    expect(find.byIcon(CupertinoIcons.checkmark_alt_circle_fill), findsNothing);
    expect(find.byType(InkWell), findsOneWidget);
  });

  testWidgets('dark theme uses white line for checked active step',
      (tester) async {
    await _pump(
      tester,
      const StatusStepperWidget(
        title: 'Active',
        icon: Images.homeImage,
        checked: true,
      ),
      darkTheme: true,
    );

    final context = tester.element(find.byType(StatusStepperWidget));
    final theme = Theme.of(context);
    final dashed = _paintersOf<LineDashedWidget>(tester);
    expect(dashed, hasLength(1));
    expect((dashed.single as LineDashedWidget).color, Colors.white);
    expect(theme.primaryColor, isNot(Colors.white));
  });

  testWidgets('dark theme softens unchecked dashed line color',
      (tester) async {
    await _pump(
      tester,
      const StatusStepperWidget(
        title: 'Waiting',
        icon: Images.homeImage,
      ),
      darkTheme: true,
    );

    final context = tester.element(find.byType(StatusStepperWidget));
    final theme = Theme.of(context);
    final dashed = _paintersOf<LineDashedWidget>(tester);
    expect(dashed, hasLength(1));
    expect((dashed.single as LineDashedWidget).color,
        theme.hintColor.withValues(alpha: .75));
  });
}
