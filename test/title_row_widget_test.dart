import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_sixvalley_ecommerce/common/basewidget/title_row_widget.dart';
import 'package:flutter_sixvalley_ecommerce/localization/app_localization.dart';
import 'package:flutter_sixvalley_ecommerce/theme/controllers/theme_controller.dart';
import 'package:flutter_sixvalley_ecommerce/utill/images.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

class _TestLabels extends AppLocalization {
  _TestLabels(super.locale)
      : _values = jsonDecode(
            File('assets/language/${locale.languageCode}.json').readAsStringSync())
            as Map<String, dynamic>;
  final Map<String, dynamic> _values;
  @override
  String? translate(String? key) => _values[key]?.toString() ?? key;
}

class _TestLabelsDelegate extends LocalizationsDelegate<AppLocalization> {
  const _TestLabelsDelegate();
  @override
  bool isSupported(Locale locale) => true;
  @override
  Future<AppLocalization> load(Locale locale) =>
      SynchronousFuture(_TestLabels(locale));
  @override
  bool shouldReload(covariant LocalizationsDelegate<AppLocalization> old) => false;
}

class _FakeTheme extends Fake with ChangeNotifier implements ThemeController {
  _FakeTheme({this.darkTheme = false});
  @override
  bool darkTheme;
}

Widget _wrap(Widget child, {bool darkTheme = false}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<ThemeController>.value(
          value: _FakeTheme(darkTheme: darkTheme)),
    ],
    child: MaterialApp(
      locale: const Locale('en'),
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: const [
        _TestLabelsDelegate(),
        ...GlobalMaterialLocalizations.delegates,
      ],
      home: Scaffold(body: child),
    ),
  );
}

Finder _assetImage(String asset) => find.byWidgetPredicate((widget) {
      if (widget is! Image) return false;
      final image = widget.image;
      if (image is AssetImage) return image.assetName == asset;
      if (image is ExactAssetImage) return image.assetName == asset;
      return false;
    });

void main() {
  testWidgets('non-flash title row shows title, view all and fires callbacks',
      (tester) async {
    var taps = 0;
    await tester.pumpWidget(_wrap(TitleRowWidget(
      title: 'Top rated',
      onTap: () => taps++,
    )));

    expect(find.text('Top rated'), findsOneWidget);
    expect(find.text('View All'), findsOneWidget);
    await tester.tap(find.text('View All'));
    await tester.pump();
    expect(taps, 1);
    expect(_assetImage(Images.flashDeal), findsNothing);
    expect(find.byType(TimerBox), findsNothing);
  });

  testWidgets('details page hides view all and filter icon fires its callback',
      (tester) async {
    var iconTaps = 0;
    await tester.pumpWidget(_wrap(TitleRowWidget(
      title: 'Details',
      isDetailsPage: true,
      onTap: () {},
      icon: () => iconTaps++,
    )));

    expect(find.text('View All'), findsNothing);
    expect(find.byType(SvgPicture), findsOneWidget);
    await tester.tap(find.ancestor(
        of: find.byType(SvgPicture), matching: find.byType(InkWell)));
    await tester.pump();
    expect(iconTaps, 1);
  });

  testWidgets('back button pops the title row route', (tester) async {
    await tester.pumpWidget(_wrap(Builder(
      builder: (context) => ElevatedButton(
        onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
          builder: (_) => const TitleRowWidget(
            title: 'Back row',
            isBackExist: true,
          ),
        )),
        child: const Text('OPEN'),
      ),
    )));

    await tester.tap(find.text('OPEN'));
    await tester.pumpAndSettle();
    expect(find.text('Back row'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Back row'), findsNothing);
  });

  testWidgets('non-flash countdown shows subtraction parts and decorative shapes',
      (tester) async {
    await tester.pumpWidget(_wrap(TitleRowWidget(
      title: 'Deal ends',
      eventDuration: const Duration(days: 1, hours: 2, minutes: 3, seconds: 4),
      onTap: () {},
    )));

    final boxes = tester.widgetList<TimerBox>(find.byType(TimerBox)).toList();
    expect(boxes.map((box) => box.time).toList(), [1, 2, 3, 4]);
    expect(boxes.map((box) => box.day).toList(), ['Days', 'Hours', 'Mins', 'Sec']);
    expect(find.text('01'), findsOneWidget);
    expect(find.text('02'), findsOneWidget);
    expect(find.text('03'), findsOneWidget);
    expect(find.text('04'), findsOneWidget);
    expect(find.text(':'), findsNWidgets(3));
    expect(_assetImage(Images.currentShape), findsNWidgets(3));
    expect(_assetImage(Images.flashDeal), findsNothing);
  });

  testWidgets('flash title row uses gradient, arrow, white title and hides colons',
      (tester) async {
    var taps = 0;
    await tester.pumpWidget(_wrap(TitleRowWidget(
      title: 'Flash sale',
      isFlash: true,
      eventDuration: const Duration(days: 1, hours: 2, minutes: 3, seconds: 4),
      onTap: () => taps++,
    )));

    expect(find.text('Flash sale'), findsOneWidget);
    expect(find.text('View All'), findsNothing);
    expect(find.text(':'), findsNothing);
    expect(_assetImage(Images.flashDeal), findsOneWidget);
    expect(_assetImage(Images.currentShape), findsNWidgets(3));
    final gradientContainers = tester
        .widgetList<Container>(find.byType(Container))
        .where((container) =>
            container.decoration is BoxDecoration &&
            (container.decoration! as BoxDecoration).gradient != null)
        .toList();
    expect(gradientContainers, hasLength(1));
    expect((gradientContainers.single.decoration! as BoxDecoration).gradient!.colors,
        hasLength(3));

    await tester.tap(find.byIcon(Icons.arrow_forward_ios_rounded));
    await tester.pump();
    expect(taps, 1);
  });

  testWidgets('dark theme hides decorative shapes in title row and flash bar',
      (tester) async {
    await tester.pumpWidget(_wrap(TitleRowWidget(
      title: 'Dark deal',
      isFlash: true,
      eventDuration: const Duration(hours: 2),
      onTap: () {},
    ), darkTheme: true));
    expect(_assetImage(Images.currentShape), findsNothing);
    expect(find.byType(TimerBox), findsNWidgets(4));

    await tester.pumpWidget(_wrap(FlashDealBar(
      title: 'Dark flash',
      eventDuration: const Duration(hours: 2),
      onTap: () {},
    ), darkTheme: true));
    expect(_assetImage(Images.currentShape), findsNothing);
    expect(find.byType(TimerBox), findsNWidgets(4));
  });

  testWidgets('FlashDealBar shows title, timer boxes, shapes, gradient and arrow',
      (tester) async {
    var taps = 0;
    await tester.pumpWidget(_wrap(FlashDealBar(
      title: 'Flash deal',
      eventDuration: const Duration(days: 2, hours: 5, minutes: 6, seconds: 7),
      onTap: () => taps++,
    )));

    expect(find.text('Flash deal'), findsOneWidget);
    final boxes = tester.widgetList<TimerBox>(find.byType(TimerBox)).toList();
    expect(boxes.map((box) => box.time).toList(), [2, 5, 6, 7]);
    expect(boxes.map((box) => box.day).toList(), ['Days', 'Hours', 'Mins', 'Sec']);
    expect(_assetImage(Images.currentShape), findsNWidgets(3));
    expect(_assetImage(Images.flashDeal), findsOneWidget);
    expect(find.text(':'), findsNothing);
    final gradientContainers = tester
        .widgetList<Container>(find.byType(Container))
        .where((container) =>
            container.decoration is BoxDecoration &&
            (container.decoration! as BoxDecoration).gradient != null)
        .toList();
    expect(gradientContainers, hasLength(1));

    await tester.tap(find.byIcon(Icons.arrow_forward_ios_rounded));
    await tester.pump();
    expect(taps, 1);
  });

  testWidgets('FlashDealBar without duration lays out without timers or shapes',
      (tester) async {
    await tester.pumpWidget(_wrap(const FlashDealBar(title: 'Always on')));

    expect(find.text('Always on'), findsOneWidget);
    expect(find.byType(TimerBox), findsNothing);
    expect(_assetImage(Images.currentShape), findsNothing);
    expect(_assetImage(Images.flashDeal), findsOneWidget);
    expect(find.byIcon(Icons.arrow_forward_ios_rounded), findsNothing);
  });

  testWidgets('FlashDealBar back button pops its route', (tester) async {
    await tester.pumpWidget(_wrap(Builder(
      builder: (context) => ElevatedButton(
        onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
          builder: (_) => const FlashDealBar(
            title: 'Flash page',
            isBackExist: true,
          ),
        )),
        child: const Text('OPEN'),
      ),
    )));

    await tester.tap(find.text('OPEN'));
    await tester.pumpAndSettle();
    expect(find.text('Flash page'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Flash page'), findsNothing);
  });
}
