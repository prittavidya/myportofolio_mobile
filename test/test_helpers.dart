import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:myportofolio_mobile/main.dart';
import 'package:myportofolio_mobile/services/api_client.dart';
import 'package:myportofolio_mobile/services/auth_state.dart';
import 'package:provider/provider.dart';

// ApiClient palsu untuk test: setiap request dijawab oleh [handler] tanpa
// menghubungi server sungguhan. Default-nya mengembalikan daftar kosong.
ApiClient fakeApiClient([MockClientHandler? handler]) {
  return ApiClient(
    baseUrl: 'http://test.local',
    client: MockClient(handler ?? (_) async => http.Response('[]', 200)),
  );
}

MyApp buildTestApp([MockClientHandler? handler]) =>
    MyApp(apiClient: fakeApiClient(handler));

// Membungkus satu layar dengan provider yang sama seperti MyApp, dengan
// opsi [token] agar layar bisa diuji dalam keadaan sudah login.
Widget buildTestScreen(
  Widget screen, {
  MockClientHandler? handler,
  String? token,
}) {
  final apiClient = fakeApiClient(handler);
  return MultiProvider(
    providers: [
      Provider.value(value: apiClient),
      ChangeNotifierProvider(
        create: (_) => AuthState(apiClient, initialToken: token),
      ),
    ],
    child: MaterialApp(home: screen),
  );
}

// Backend palsu yang meniru endpoint Django: login token, logout, serta GET
// dan POST untuk achievements dan experiences. Entri experience yang dibuat
// lewat POST ikut muncul pada GET berikutnya.
class FakeBackend {
  FakeBackend({
    this.createStatus = 201,
    this.createErrorBody = '{}',
    List<Map<String, dynamic>>? experiences,
  }) : experiences = experiences ?? [];

  static const validUsername = 'joanna';
  static const validPassword = 'benar';
  static const token = 'token-joanna';

  final int createStatus;
  final String createErrorBody;
  final List<Map<String, dynamic>> experiences;
  final requests = <http.Request>[];

  Future<http.Response> handle(http.Request request) async {
    requests.add(request);
    final path = request.url.path;

    if (path == '/api/v1/auth/token/') {
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      if (body['username'] == validUsername &&
          body['password'] == validPassword) {
        return http.Response(jsonEncode({'token': token}), 200);
      }
      return http.Response(
        jsonEncode({
          'non_field_errors': ['Unable to log in with provided credentials.'],
        }),
        400,
      );
    }

    if (path == '/api/v1/auth/logout/') return http.Response('', 204);

    if (request.method == 'POST') {
      if (createStatus != 201) {
        return http.Response(createErrorBody, createStatus);
      }
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      final created = {
        ...body,
        'id':
            '3f9c1a52-0000-4000-8000-${requests.length.toString().padLeft(12, '0')}',
      };
      if (path == '/api/v1/experiences/') {
        created['is_ongoing'] = body['ended_at'] == null;
        experiences.add(created);
      } else {
        created['star_count'] = 0;
        created['is_starred'] = false;
      }
      return http.Response(jsonEncode(created), 201);
    }

    if (path == '/api/v1/experiences/') {
      return http.Response(jsonEncode(experiences), 200);
    }
    return http.Response('[]', 200);
  }

  Iterable<http.Request> to(String path) =>
      requests.where((r) => r.url.path == path);
}
