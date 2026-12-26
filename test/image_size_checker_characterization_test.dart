import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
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

base class _PlatformFile extends PlatformFile {
  @override
  final String name;
  final int? bytes;
  _PlatformFile(this.name, this.bytes);

  @override
  Uri get uri => Uri.file('/tmp/$name');
  @override
  XFile get xFile => XFile.fromData(Uint8List(bytes ?? 0), name: name);
  @override
  int? lengthSync() => bytes;
  @override
  Future<int> length() async => bytes ?? 0;
  @override
  Future<Uint8List> readAsBytes() async => Uint8List(bytes ?? 0);
  @override
  Stream<Uint8List> readAsByteStream() =>
      Stream.value(Uint8List(bytes ?? 0));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Widget app;

  setUp(() {
    app = MaterialApp(
      navigatorKey: navigatorKey,
      locale: const Locale('en'),
      supportedLocales: const [Locale('en')],
      localizationsDelegates: const [
        _LabelsDelegate(),
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      home: const Scaffold(body: Text('body')),
    );
  });

  Future<BuildContext> mountContext(WidgetTester tester) async {
    await tester.pumpWidget(app);
    await tester.pumpAndSettle();
    return navigatorKey.currentContext!;
  }

  testWidgets('validateFileExtension accepts allowed MIME types and extensions and rejects others',
      (tester) async {
    final context = await mountContext(tester);
    expect(
        ImageValidationHelper.validateFileExtension(
            file: XFile('photo.png'), context: context),
        isNull);
    expect(
        ImageValidationHelper.validateFileExtension(
            file: XFile('photo', mimeType: 'image/jpeg'), context: context),
        isNull);
    expect(
        ImageValidationHelper.validateFileExtension(
            file: XFile('photo.WEBP'), context: context),
        isNull);
    final invalid = ImageValidationHelper.validateFileExtension(
        file: XFile('doc.pdf'), context: context);
    expect(invalid, isNotNull);
    expect(invalid, startsWith('Invalid file type. Allowed formats: '));
    expect(invalid, contains(AppConstants.imageExtensions.join(', ')));
    final invalidMime = ImageValidationHelper.validateFileExtension(
        file: XFile('file.bin', mimeType: 'application/pdf'),
        context: context);
    expect(invalidMime, startsWith('Invalid file type.'));
    final noExtension = ImageValidationHelper.validateFileExtension(
        file: XFile('noext'), context: context);
    expect(noExtension, startsWith('Invalid file type.'));
  });

  testWidgets('validateMultipleFileExtensions reports the first invalid position',
      (tester) async {
    final context = await mountContext(tester);
    expect(
        ImageValidationHelper.validateMultipleFileExtensions(
            files: [XFile('a.png'), XFile('b.jpg')], context: context),
        isNull);
    final error = ImageValidationHelper.validateMultipleFileExtensions(
        files: [XFile('a.png'), XFile('b.pdf')], context: context);
    expect(error, startsWith('File 2: Invalid file type.'));
  });

  testWidgets('file size validation enforces the max size in MB with exact formatting',
      (tester) async {
    final context = await mountContext(tester);
    final small = XFile.fromData(Uint8List(1024 * 1024), name: 'a.png');
    final large = XFile.fromData(Uint8List(3 * 1024 * 1024), name: 'a.png');
    expect(
        await ImageValidationHelper.validateFileSizeAsync(
            file: small, maxSizeInBytes: 2, context: context),
        isNull);
    final error = await ImageValidationHelper.validateFileSizeAsync(
        file: large, maxSizeInBytes: 2, context: context);
    expect(error,
        'File size (3.00 MB) exceeds maximum allowed size (2.00 MB)');

    final multi = await ImageValidationHelper.validateMultipleFilesSize(
        files: [small, large], maxSizeInBytes: 2, context: context);
    expect(multi,
        'File 2: File size (3.00 MB) exceeds maximum allowed size (2.00 MB)');
    expect(
        await ImageValidationHelper.validateMultipleFilesSize(
            files: [small, small], maxSizeInBytes: 2, context: context),
        isNull);
  });

  test('XFile and PlatformFile size helpers stay in MB / KB', () async {
    final oneMb = XFile.fromData(Uint8List(1024 * 1024), name: 'a.png');
    final halfMb = XFile.fromData(Uint8List(512 * 1024), name: 'b.png');
    expect(await ImageValidationHelper.getImageSizeFromXFile(oneMb), 1.0);
    expect(await ImageValidationHelper.getMultipleImageSizeFromXFile([oneMb, halfMb]),
        1.5);

    final pf2mb = _PlatformFile('a', 2 * 1024 * 1024);
    expect(ImageValidationHelper.getFileSizeFromPlatformFileToString(pf2mb),
        '2.0 MB');
    expect(
        ImageValidationHelper.getFileSizeFromPlatformFileToString(
            _PlatformFile('b', 1536)),
        '1.5 KB');
    expect(ImageValidationHelper.getFileSizeFromPlatformFileToDouble(pf2mb), 2.0);
    expect(
        ImageValidationHelper.getMultipleFileSizeFromPlatformFiles(
            [pf2mb, _PlatformFile('c', 1024 * 1024)]),
        3.0);
  });
}
