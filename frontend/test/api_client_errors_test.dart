import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/error/exceptions.dart';
import 'package:frontend/core/network/api_client.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Serves [status] with [body] for every request and returns the message
/// the app would show the user.
Future<String> shownMessage(int status, Object body) async {
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
  server.listen((req) async {
    req.response.statusCode = status;
    req.response.headers.contentType = ContentType.json;
    req.response.write(jsonEncode(body));
    await req.response.close();
  });
  try {
    await ApiClient(baseUrl: 'http://127.0.0.1:${server.port}/')
        .get('services/', requireAuth: false);
    return 'no error';
  } catch (e) {
    return userMessage(e);
  } finally {
    await server.close(force: true);
  }
}

void main() {
  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    HttpOverrides.global = null;
    SharedPreferences.setMockInitialValues({});
  });

  test('shows the server sentence for a rejected action', () async {
    expect(await shownMessage(400, {'error': 'Incorrect username or password.'}),
        'Incorrect username or password.');
  });

  test('shows the first form error, not the raw map', () async {
    expect(
        await shownMessage(400, {
          'username': ['A user with that username already exists.']
        }),
        'A user with that username already exists.');
  });

  test('hides technical text from server crashes', () async {
    expect(await shownMessage(500, {'message': 'KeyError: choices'}),
        'Something went wrong on our side. Please try again later.');
  });

  test('explains a missing connection in plain words', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final port = server.port;
    await server.close(force: true);

    final message = await ApiClient(baseUrl: 'http://127.0.0.1:$port/')
        .get('services/', requireAuth: false)
        .then((_) => 'no error', onError: (Object e) => userMessage(e));

    expect(message,
        "Can't reach FixIT. Check your internet connection and try again.");
  });

  test('never shows raw text from unexpected errors', () {
    expect(userMessage(const FormatException('Unexpected character')),
        'Something went wrong. Please try again.');
  });
}
