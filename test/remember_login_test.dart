import 'dart:convert';
import 'dart:io';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_sixvalley_ecommerce/features/auth/domain/repositories/auth_repository.dart';
import 'package:flutter_sixvalley_ecommerce/utill/app_constants.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late SharedPreferences preferences;
  late AuthRepository repository;
  const secure = FlutterSecureStorage();
  final record = jsonEncode({'email': 'qa@example.test', 'password': 'test-only'});

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    preferences = await SharedPreferences.getInstance();
    repository = AuthRepository(dioClient: null, sharedPreferences: preferences);
  });

  test('remembered login uses secure storage and can be forgotten', () async {
    await repository.saveUserEmailAndPassword(record);
    expect(preferences.containsKey(AppConstants.userLogData), isFalse);
    expect(await secure.read(key: AppConstants.userLogData), record);
    expect(repository.getUserEmail(), record);
    await repository.clearUserEmailAndPassword();
    expect(await secure.read(key: AppConstants.userLogData), isNull);
    expect(repository.getUserEmail(), isEmpty);
  });

  test('forget also removes the actual legacy JSON key', () async {
    await preferences.setString(AppConstants.userLogData, record);
    await repository.clearUserEmailAndPassword();
    expect(preferences.containsKey(AppConstants.userLogData), isFalse);
  });

  test('legacy login migrates once and survives repository recreation', () async {
    await preferences.setString(AppConstants.userLogData, record);
    await preferences.setString(AppConstants.userPassword, 'legacy-test-only');
    await repository.restoreRememberedLogin();
    expect(preferences.containsKey(AppConstants.userLogData), isFalse);
    expect(preferences.containsKey(AppConstants.userPassword), isFalse);
    final next = AuthRepository(dioClient: null, sharedPreferences: preferences);
    await next.restoreRememberedLogin();
    expect(next.getUserEmail(), record);
    await next.clearUserEmailAndPassword();
    await next.restoreRememberedLogin();
    expect(next.getUserEmail(), isEmpty);
  });

  test('forget wins over an unfinished credential write', () async {
    final writing = repository.saveUserEmailAndPassword(record);
    final forgetting = repository.clearUserEmailAndPassword();
    await Future.wait([writing, forgetting]);
    expect(repository.getUserEmail().isEmpty, isTrue);
    expect(await secure.containsKey(key: AppConstants.userLogData), isFalse);
    final next = AuthRepository(dioClient: null, sharedPreferences: preferences);
    await next.restoreRememberedLogin();
    expect(next.getUserEmail().isEmpty, isTrue);
  });

  test('invalid legacy field types cannot reach the login form', () async {
    await preferences.setString(AppConstants.userLogData, jsonEncode({'email': []}));
    await repository.restoreRememberedLogin();
    expect(repository.getUserEmail().isEmpty, isTrue);
    expect(preferences.containsKey(AppConstants.userLogData), isFalse);
    expect(await secure.containsKey(key: AppConstants.userLogData), isFalse);
  });

  test('malformed secure JSON is discarded on restore', () async {
    await repository.saveUserEmailAndPassword(record);
    await secure.write(key: AppConstants.userLogData, value: '{');
    final next = AuthRepository(dioClient: null, sharedPreferences: preferences);
    await next.restoreRememberedLogin();
    expect(next.getUserEmail().isEmpty, isTrue);
    expect(await secure.containsKey(key: AppConstants.userLogData), isFalse);
  });

  test('device notification identifiers are not logged', () {
    final source = File('lib/features/auth/domain/repositories/auth_repository.dart')
        .readAsStringSync();
    expect(source, isNot(contains('log(')));
  });
}
