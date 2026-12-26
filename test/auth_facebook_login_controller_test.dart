import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_sixvalley_ecommerce/features/auth/controllers/facebook_login_controller.dart';
import 'package:flutter_test/flutter_test.dart';

const MethodChannel _facebookChannel = MethodChannel('app.meedu/flutter_facebook_auth');
const MethodChannel _attChannel = MethodChannel('app_tracking_transparency');

Map<String, dynamic> _classicToken() => {
      'type': 'classic',
      'userId': '123',
      'token': 'fb-token',
      'expires': 1700000000000,
      'applicationId': 'app-id',
      'grantedPermissions': ['email'],
      'declinedPermissions': [],
      'authenticationToken': null,
    };

Map<String, dynamic> _limitedToken() => {
      'type': 'limited',
      'userId': '123',
      'userName': 'Limited User',
      'userEmail': null,
      'nonce': 'nonce',
      'token': 'limited-token',
    };

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final binding = TestDefaultBinaryMessengerBinding.instance;

  setUp(() {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
  });

  tearDown(() {
    binding.defaultBinaryMessenger.setMockMethodCallHandler(_facebookChannel, null);
    binding.defaultBinaryMessenger.setMockMethodCallHandler(_attChannel, null);
    debugDefaultTargetPlatformOverride = null;
  });

  test('classic token fetches user data and reports success', () async {
    final calls = <String>[];
    binding.defaultBinaryMessenger.setMockMethodCallHandler(_facebookChannel, (call) async {
      calls.add('${call.method}:${call.arguments}');
      if (call.method == 'login') return _classicToken();
      if (call.method == 'getUserData') {
        return jsonEncode({'name': 'FB User', 'email': 'fb@example.com'});
      }
      return null;
    });
    final controller = FacebookLoginController();
    addTearDown(controller.dispose);
    var notifications = 0;
    controller.addListener(() => notifications++);

    await controller.login();

    expect(calls.first, contains('login:'));
    expect(calls.first, contains('public_profile'));
    expect(calls.last, contains('getUserData:{fields: name, email}'));
    expect(controller.userData, {'name': 'FB User', 'email': 'fb@example.com'});
    expect(controller.loginStatusMessage,
        'Login Success (Classic Token). User Data fetched.');
    expect(notifications, 1);
  });

  test('limited token does not call the graph API', () async {
    final methods = <String>[];
    binding.defaultBinaryMessenger.setMockMethodCallHandler(_facebookChannel, (call) async {
      methods.add(call.method);
      if (call.method == 'login') return _limitedToken();
      return null;
    });
    final controller = FacebookLoginController();
    addTearDown(controller.dispose);

    await controller.login();

    expect(methods, ['login']);
    expect(controller.userData, isNull);
    expect(controller.loginStatusMessage,
        'Login Success (Limited Token). Cannot use for Graph API requests.');
  });

  test('cancelled and failed login results map to status messages', () async {
    String code = 'CANCELLED';
    String? message = 'cancelled';
    binding.defaultBinaryMessenger.setMockMethodCallHandler(_facebookChannel, (call) async {
      throw PlatformException(code: code, message: message);
    });

    final controller = FacebookLoginController();
    addTearDown(controller.dispose);

    await controller.login();
    expect(controller.userData, isNull);
    expect(controller.loginStatusMessage, 'Login Cancelled.');

    code = 'FAILED';
    message = 'boom';
    await controller.login();
    expect(controller.userData, isNull);
    expect(controller.loginStatusMessage, 'Login Failed: boom');
  });

  test('unexpected login exception is surfaced and does not notify twice', () async {
    binding.defaultBinaryMessenger.setMockMethodCallHandler(_facebookChannel, (call) async {
      return 42;
    });
    final controller = FacebookLoginController();
    addTearDown(controller.dispose);
    var notifications = 0;
    controller.addListener(() => notifications++);

    await controller.login();

    expect(controller.userData, isNull);
    expect(controller.loginStatusMessage, contains('Login Exception:'));
    expect(controller.loginStatusMessage, contains('type'));
    expect(notifications, 1);
  });

  test('iOS requests tracking authorization before logging in', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    var attRequests = 0;
    binding.defaultBinaryMessenger.setMockMethodCallHandler(_attChannel, (call) async {
      if (call.method == 'requestTrackingAuthorization') {
        attRequests++;
        return 3;
      }
      return null;
    });
    binding.defaultBinaryMessenger.setMockMethodCallHandler(_facebookChannel, (call) async {
      if (call.method == 'login') return _classicToken();
      if (call.method == 'getUserData') {
        return {'name': 'iOS User', 'email': 'ios@example.com'};
      }
      return null;
    });
    final controller = FacebookLoginController();
    addTearDown(controller.dispose);

    await controller.login();

    expect(attRequests, 1);
    expect(controller.userData, {'name': 'iOS User', 'email': 'ios@example.com'});
    expect(controller.loginStatusMessage,
        'Login Success (Classic Token). User Data fetched.');
  });

  test('iOS tracking authorization failure stops before Facebook login', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    var facebookCalls = 0;
    binding.defaultBinaryMessenger.setMockMethodCallHandler(_attChannel, (call) async {
      throw PlatformException(code: 'ATT_DENIED', message: 'denied');
    });
    binding.defaultBinaryMessenger.setMockMethodCallHandler(_facebookChannel, (call) async {
      facebookCalls++;
      return _classicToken();
    });
    final controller = FacebookLoginController();
    addTearDown(controller.dispose);

    await controller.login();

    expect(facebookCalls, 0);
    expect(controller.userData, isNull);
    expect(controller.loginStatusMessage, contains('iOS ATT failed:'));
  });

  test('a new login resets previous user data before running', () async {
    binding.defaultBinaryMessenger.setMockMethodCallHandler(_facebookChannel, (call) async {
      if (call.method == 'login') return _classicToken();
      if (call.method == 'getUserData') return jsonEncode({'name': 'FB User'});
      return null;
    });
    final controller = FacebookLoginController();
    addTearDown(controller.dispose);
    await controller.login();
    expect(controller.userData, {'name': 'FB User'});

    binding.defaultBinaryMessenger.setMockMethodCallHandler(_facebookChannel, (call) async {
      if (call.method == 'login') {
        throw PlatformException(code: 'CANCELLED', message: 'cancelled');
      }
      return null;
    });
    await controller.login();
    expect(controller.userData, isNull);
    expect(controller.loginStatusMessage, 'Login Cancelled.');
  });
}
