import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/network/api_client.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late HttpServer server;
  late bool refreshWorks;
  var refreshCalls = 0;

  setUpAll(() {
    // Logout reads the navigator key, which needs a binding; the test binding
    // blocks real HTTP, so turn that off to reach the local server.
    TestWidgetsFlutterBinding.ensureInitialized();
    HttpOverrides.global = null;
  });

  setUp(() async {
    refreshCalls = 0;
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((req) async {
      final auth = req.headers.value('authorization');
      req.response.headers.contentType = ContentType.json;
      if (req.uri.path == '/auth/refresh/') {
        refreshCalls++;
        req.response.statusCode = refreshWorks ? 200 : 401;
        req.response.write(jsonEncode(
            refreshWorks ? {'access': 'new', 'refresh': 'r2'} : {'detail': 'expired'}));
      } else {
        req.response.statusCode = auth == 'Bearer new' ? 200 : 401;
        req.response.write(jsonEncode({'username': 'u'}));
      }
      await req.response.close();
    });
    SharedPreferences.setMockInitialValues(
        {'token': 'old', 'refresh_token': 'r1', 'role': 'worker'});
  });

  tearDown(() => server.close(force: true));

  ApiClient client() =>
      ApiClient(baseUrl: 'http://127.0.0.1:${server.port}/');

  test('expired token is refreshed and the request retried', () async {
    refreshWorks = true;

    final results = await Future.wait(
        [client().get('auth/profile/'), client().get('auth/profile/')]);

    expect(results.every((r) => r.statusCode == 200), isTrue);
    expect(refreshCalls, 1);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('token'), 'new');
    expect(prefs.getString('refresh_token'), 'r2');
  });

  test('failed refresh clears the session', () async {
    refreshWorks = false;

    await expectLater(client().get('auth/profile/'), throwsException);
    await Future<void>.delayed(Duration.zero);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('token'), isNull);
    expect(prefs.getString('refresh_token'), isNull);
    expect(prefs.getString('role'), isNull);
  });
}
