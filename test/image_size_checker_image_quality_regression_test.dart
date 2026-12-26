import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_sixvalley_ecommerce/helper/image_size_checker.dart';
import 'package:flutter_sixvalley_ecommerce/localization/app_localization.dart';
import 'package:flutter_sixvalley_ecommerce/main.dart' show navigatorKey;
import 'package:flutter_sixvalley_ecommerce/utill/app_constants.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';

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

void main() {
  testWidgets('multiple image picker forwards the requested imageQuality',
      (tester) async {
    final calls = <MethodCall>[];
    const channel = MethodChannel('plugins.flutter.io/image_picker');
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel,
        (call) async {
      calls.add(call);
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null));
    await tester.pumpWidget(MaterialApp(
      navigatorKey: navigatorKey,
      supportedLocales: const [Locale('en')],
      localizationsDelegates: const [
        _LabelsDelegate(),
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      home: const Scaffold(body: SizedBox()),
    ));
    await tester.pumpAndSettle();
    final context = navigatorKey.currentContext!;

    final result = await ImageValidationHelper.validateAndPickMultipleImages(
        context: context, imageQuality: 42);
    expect(result, isEmpty);
    expect(calls.single.method, 'pickMultiImage');
    expect((calls.single.arguments as Map)['imageQuality'], 42);

    calls.clear();
    await ImageValidationHelper.validateAndPickMultipleImages(context: context);
    expect((calls.single.arguments as Map)['imageQuality'],
        AppConstants.imageQuality);

    calls.clear();
    await ImageValidationHelper.validateAndPickImage(
        context: context,
        source: ImageSource.gallery,
        imageQuality: 33);
    expect(calls.single.method, 'pickImage');
    expect((calls.single.arguments as Map)['imageQuality'], 33);

    calls.clear();
    await ImageValidationHelper.validateAndPickImage(
        context: context, source: ImageSource.gallery);
    expect((calls.single.arguments as Map)['imageQuality'],
        AppConstants.imageQuality);
  });
}
