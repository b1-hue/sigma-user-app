import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_sixvalley_ecommerce/features/profile/domain/models/profile_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/profile/domain/repositories/profile_repository.dart';
import 'package:flutter_sixvalley_ecommerce/utill/app_constants.dart';

class _FakeHttpHeaders implements HttpHeaders {
  final Map<String, List<String>> values = {};

  @override
  void set(String name, Object value, {bool preserveHeaderCase = false}) {
    values[name.toLowerCase()] = ['$value'];
  }

  @override
  void add(String name, Object value, {bool preserveHeaderCase = false}) {
    values.putIfAbsent(name.toLowerCase(), () => []).add('$value');
  }

  @override
  void forEach(void Function(String name, List<String> values) action) {
    values.forEach(action);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeHttpClientResponse extends Stream<List<int>>
    implements HttpClientResponse {
  @override
  int get statusCode => 200;

  @override
  int get contentLength => 0;

  @override
  HttpHeaders get headers => _FakeHttpHeaders();

  @override
  bool get isRedirect => false;

  @override
  List<RedirectInfo> get redirects => const [];

  @override
  bool get persistentConnection => false;

  @override
  String get reasonPhrase => 'OK';

  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int> event)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) {
    return const Stream<List<int>>.empty().listen(
      onData,
      onError: onError,
      onDone: onDone,
      cancelOnError: cancelOnError,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeHttpClientRequest implements HttpClientRequest {
  _FakeHttpClientRequest(this.method, this.uri);

  @override
  final String method;

  @override
  final Uri uri;

  @override
  bool followRedirects = true;

  @override
  int maxRedirects = 5;

  @override
  int contentLength = -1;

  @override
  bool persistentConnection = true;

  final _FakeHttpHeaders _headers = _FakeHttpHeaders();

  @override
  _FakeHttpHeaders get headers => _headers;

  final List<int> body = [];

  @override
  Future<void> addStream(Stream<List<int>> stream) async {
    await for (final chunk in stream) {
      body.addAll(chunk);
    }
  }

  @override
  Future<HttpClientResponse> close() async => _FakeHttpClientResponse();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeHttpClient implements HttpClient {
  final requests = <_FakeHttpClientRequest>[];
  Object? openError;

  @override
  Future<HttpClientRequest> openUrl(String method, Uri url) async {
    if (openError != null) {
      throw openError!;
    }
    final request = _FakeHttpClientRequest(method, url);
    requests.add(request);
    return request;
  }

  @override
  void close({bool force = false}) {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _ParsedMultipart {
  _ParsedMultipart(this.fields, this.fieldOrder, this.files);
  final Map<String, String> fields;
  final List<String> fieldOrder;
  final List<({String name, String filename, String content})> files;
}

_ParsedMultipart _parseMultipart(_FakeHttpClientRequest request) {
  final contentType = request.headers.values['content-type']!.single;
  final boundary =
      RegExp(r'boundary=(.+)$').firstMatch(contentType)!.group(1)!;
  final bodyText = latin1.decode(request.body);
  final fields = <String, String>{};
  final fieldOrder = <String>[];
  final files = <({String name, String filename, String content})>[];
  for (final rawPart in bodyText.split('--$boundary')) {
    if (rawPart.isEmpty || rawPart.startsWith('--')) continue;
    var part = rawPart;
    if (part.startsWith('\r\n')) part = part.substring(2);
    if (part.endsWith('\r\n')) part = part.substring(0, part.length - 2);
    final headerEnd = part.indexOf('\r\n\r\n');
    if (headerEnd < 0) continue;
    final headers = part.substring(0, headerEnd);
    final content = part.substring(headerEnd + 4);
    final name = RegExp(r'name="([^"]*)"').firstMatch(headers)?.group(1) ?? '';
    final filenameMatch =
        RegExp(r'filename="([^"]*)"').firstMatch(headers);
    if (filenameMatch != null) {
      files.add((
        name: name,
        filename: filenameMatch.group(1)!,
        content: content,
      ));
    } else {
      fields[name] = utf8.decode(latin1.encode(content));
      fieldOrder.add(name);
    }
  }
  return _ParsedMultipart(fields, fieldOrder, files);
}

Future<http.StreamedResponse> _send(
  _FakeHttpClient client,
  ProfileRepository repository,
  ProfileModel model,
  String pass,
  File? file,
  String token,
) async {
  late http.StreamedResponse response;
  await HttpOverrides.runZoned(() async {
    response = await repository.updateProfile(model, pass, file, token);
  }, createHttpClient: (_) => client);
  return response;
}

ProfileModel _model() => ProfileModel(
      id: 1,
      fName: 'Ahmed',
      lName: 'Ali',
      phone: '01000000123',
      email: 'ahmed@example.test',
    );

void main() {
  late _FakeHttpClient client;
  late ProfileRepository repository;

  setUp(() {
    client = _FakeHttpClient();
    repository = ProfileRepository(dioClient: null, sharedPreferences: null);
  });

  test('updateProfile without password posts expected multipart fields',
      () async {
    final model = _model()..currentPassword = 'stale-secret';
    final response = await _send(client, repository, model, '', null, 'tok-1');

    expect(response.statusCode, 200);
    expect(client.requests, hasLength(1));
    final request = client.requests.single;
    expect(request.method, 'POST');
    expect(request.uri.toString(),
        '${AppConstants.baseUrl}${AppConstants.updateProfileUri}');
    expect(request.headers.values['authorization'], ['Bearer tok-1']);
    expect(request.headers.values['accept'], ['application/json']);
    final parsed = _parseMultipart(request);
    expect(parsed.fieldOrder,
        ['_method', 'f_name', 'l_name', 'phone', 'email']);
    expect(parsed.fields, {
      '_method': 'put',
      'f_name': 'Ahmed',
      'l_name': 'Ali',
      'phone': '01000000123',
      'email': 'ahmed@example.test',
    });
    expect(parsed.files, isEmpty);
    expect(model.currentPassword, isNull);
  });

  test('updateProfile with password sends password and confirmation fields',
      () async {
    final model = _model()..currentPassword = 'old-secret';
    final response =
        await _send(client, repository, model, 'new-secret', null, 'tok-2');

    expect(response.statusCode, 200);
    final parsed = _parseMultipart(client.requests.single);
    expect(parsed.fieldOrder, [
      '_method',
      'f_name',
      'l_name',
      'phone',
      'password',
      'email',
      'current_password',
      'password_confirmation',
    ]);
    expect(parsed.fields, {
      '_method': 'put',
      'f_name': 'Ahmed',
      'l_name': 'Ali',
      'phone': '01000000123',
      'password': 'new-secret',
      'email': 'ahmed@example.test',
      'current_password': 'old-secret',
      'password_confirmation': 'new-secret',
    });
    expect(parsed.files, isEmpty);
    expect(model.currentPassword, isNull);
  });

  test('updateProfile with password and no current password sends empty value',
      () async {
    final model = _model();
    await _send(client, repository, model, 'new-secret', null, 'tok-3');

    final parsed = _parseMultipart(client.requests.single);
    expect(parsed.fields['current_password'], '');
    expect(parsed.fields['password_confirmation'], 'new-secret');
    expect(parsed.fields['password'], 'new-secret');
    expect(model.currentPassword, isNull);
  });

  test('updateProfile attaches an image file when provided', () async {
    final dir = Directory.systemTemp.createTempSync('profile_repo_test');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}${Platform.pathSeparator}avatar.png');
    file.writeAsBytesSync([1, 2, 3, 4, 5, 6]);

    await _send(client, repository, _model(), '', file, 'tok-4');

    final parsed = _parseMultipart(client.requests.single);
    expect(parsed.files, hasLength(1));
    expect(parsed.files.single.name, 'image');
    expect(parsed.files.single.filename, file.path.split('/').last);
    expect(latin1.encode(parsed.files.single.content), [1, 2, 3, 4, 5, 6]);
    expect(parsed.fields['f_name'], 'Ahmed');
  });

  test('updateProfile propagates transport failures', () async {
    client.openError = const SocketException('offline');
    await expectLater(
      _send(client, repository, _model(), '', null, 'tok-5'),
      throwsA(isA<http.ClientException>()),
    );
  });
}
