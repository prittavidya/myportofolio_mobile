import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:myportofolio_mobile/config.dart';
import 'package:myportofolio_mobile/models/achievement.dart';
import 'package:myportofolio_mobile/models/experience.dart';

// Dilempar ketika API mengembalikan status selain 2xx.
class ApiException implements Exception {
  const ApiException(this.statusCode, this.message);

  final int statusCode;
  final String message;

  // Pesan yang aman ditampilkan ke pengguna. response.body mentah tidak
  // ditampilkan karena bisa berisi halaman error HTML Django (DEBUG=True).
  String get friendlyMessage => switch (statusCode) {
    400 => 'Data yang dikirim tidak valid.',
    401 => 'Sesi berakhir, silakan login kembali.',
    403 => 'Kamu tidak berhak melakukan aksi ini.',
    404 => 'Data tidak ditemukan.',
    >= 500 => 'Terjadi kesalahan pada server.',
    _ => 'Permintaan gagal (status $statusCode).',
  };

  // Pesan validasi dari DRF pada respons 400, mis.
  // {"ended_at": ["Tanggal selesai ..."]} -> "Tanggal selesai ...".
  // Bernilai null jika body bukan JSON validasi DRF.
  String? get validationDetail {
    if (statusCode != 400) return null;
    try {
      final decoded = jsonDecode(message);
      if (decoded is! Map<String, dynamic>) return null;
      final messages = decoded.values
          .expand((value) => value is List ? value : [value])
          .whereType<String>()
          .toList();
      return messages.isEmpty ? null : messages.join(' ');
    } on FormatException {
      return null;
    }
  }

  @override
  String toString() => 'ApiException($statusCode): $message';
}

// Pesan error yang ramah untuk ditampilkan di UI dari error apa pun yang
// dilempar ApiClient (status non-2xx atau gagal terhubung ke server).
String describeApiError(Object? error) {
  if (error is ApiException) {
    return error.validationDetail ?? error.friendlyMessage;
  }
  if (error is http.ClientException) {
    return 'Tidak dapat terhubung ke server. Pastikan backend Django '
        'sedang berjalan.';
  }
  return 'Terjadi kesalahan yang tidak terduga.';
}

// Klien HTTP untuk backend Django REST Framework MyPortfolio.
//
// Header ditulis sebagai string biasa (bukan HttpHeaders dari dart:io)
// agar tetap bisa di-build untuk Flutter Web.
class ApiClient {
  ApiClient({http.Client? client, this.baseUrl = apiBaseUrl})
    : _client = client ?? http.Client();

  final http.Client _client;
  final String baseUrl;

  Uri _uri(String path) => Uri.parse('$baseUrl$path');

  Map<String, String> _jsonHeaders({String? token}) => {
    'Accept': 'application/json',
    'Content-Type': 'application/json; charset=UTF-8',
    if (token != null) 'Authorization': 'Token $token',
  };

  // === Achievements ===

  Future<List<Achievement>> getAchievements() =>
      _getList('/api/v1/achievements/', Achievement.fromJson);

  Future<Achievement> createAchievement(
    Achievement achievement, {
    required String token,
  }) async {
    final json = await _postJson(
      '/api/v1/achievements/',
      achievement.toJson(),
      token: token,
    );
    return Achievement.fromJson(json);
  }

  // === Experiences ===

  Future<List<Experience>> getExperiences() =>
      _getList('/api/v1/experiences/', Experience.fromJson);

  Future<Experience> createExperience(
    Experience experience, {
    required String token,
  }) async {
    final json = await _postJson(
      '/api/v1/experiences/',
      experience.toJson(),
      token: token,
    );
    return Experience.fromJson(json);
  }

  // === Auth ===

  Future<String> obtainToken(String username, String password) async {
    final json = await _postJson('/api/v1/auth/token/', {
      'username': username,
      'password': password,
    });
    return json['token'] as String;
  }

  Future<void> logout({required String token}) async {
    final response = await _client.post(
      _uri('/api/v1/auth/logout/'),
      headers: _jsonHeaders(token: token),
    );
    _ensureSuccess(response);
  }

  // === Helper ===

  // GET publik yang mengembalikan array JSON, diubah ke list model [T].
  Future<List<T>> _getList<T>(
    String path,
    T Function(Map<String, dynamic>) fromJson,
  ) async {
    final response = await _client.get(
      _uri(path),
      headers: const {'Accept': 'application/json'},
    );
    _ensureSuccess(response);

    final decoded = _decodeBody(response) as List<dynamic>;
    return decoded
        .map((item) => fromJson(item as Map<String, dynamic>))
        .toList();
  }

  // POST body JSON (dengan token jika ada) dan kembalikan objek JSON respons.
  Future<Map<String, dynamic>> _postJson(
    String path,
    Map<String, dynamic> body, {
    String? token,
  }) async {
    final response = await _client.post(
      _uri(path),
      headers: _jsonHeaders(token: token),
      body: jsonEncode(body),
    );
    _ensureSuccess(response);
    return _decodeBody(response) as Map<String, dynamic>;
  }

  // utf8.decode agar karakter non-ASCII (mis. nama dengan aksen) terbaca
  // benar walaupun server tidak menyertakan charset di Content-Type.
  Object? _decodeBody(http.Response response) =>
      jsonDecode(utf8.decode(response.bodyBytes));

  void _ensureSuccess(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return;
    }
    throw ApiException(response.statusCode, utf8.decode(response.bodyBytes));
  }
}
