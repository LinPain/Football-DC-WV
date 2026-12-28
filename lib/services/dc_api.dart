import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:socket_io_client/socket_io_client.dart' as io;

/// DC Football API adapter. Set --dart-define=DC_API_URL=https://your-api-host.
class DcApi {
  DcApi._();
  static final DcApi instance = DcApi._();
  static const baseUrl = String.fromEnvironment('DC_API_URL',
      defaultValue: 'https://apifootbal.deeplearn.vn');
  String? token;
  io.Socket? socket;

  Future<Map<String, dynamic>> get(String path) => _request('GET', path);
  Future<Map<String, dynamic>> post(String path,
          [Map<String, dynamic>? body]) =>
      _request('POST', path, body);
  Future<Map<String, dynamic>> put(String path, Map<String, dynamic> body) =>
      _request('PUT', path, body);
  Future<Map<String, dynamic>> _request(String method, String path,
      [Map<String, dynamic>? body]) async {
    final uri = Uri.parse('$baseUrl/api$path');
    final headers = {
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token'
    };
    final request = switch (method) {
      'GET' => http.get(uri, headers: headers),
      'PUT' => http.put(uri, headers: headers, body: jsonEncode(body ?? {})),
      _ => http.post(uri, headers: headers, body: jsonEncode(body ?? {})),
    };
    final response = await request.timeout(const Duration(seconds: 12));
    final data = jsonDecode(response.body.isEmpty ? '{}' : response.body);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(data is Map
          ? (data['error'] ?? 'Request failed (${response.statusCode})')
          : 'Request failed');
    }
    return Map<String, dynamic>.from(data as Map);
  }

  Future<Map<String, dynamic>> guest(String name, String country) =>
      post('/auth/guest', {'displayName': name, 'countryCode': country});
  Future<Map<String, dynamic>> login(String identifier, String password) =>
      post('/auth/login', {'identifier': identifier, 'password': password});
  Future<Map<String, dynamic>> register(
          String username, String email, String password, String country) =>
      post('/auth/register', {
        'username': username,
        'email': email,
        'password': password,
        'countryCode': country
      });
  Future<Map<String, dynamic>> getSkillLoadout() => get('/skills/loadout');
  Future<Map<String, dynamic>> saveSkillLoadout(Map<String, dynamic> loadout) =>
      put('/skills/loadout', {'loadout': loadout});
  Future<Map<String, dynamic>> getClub(String clubId) =>
      get('/clubs/${Uri.encodeComponent(clubId)}');
  Future<Map<String, dynamic>> createSoloMatch(Map<String, dynamic> settings) =>
      post('/matches/solo', settings);
  Future<Map<String, dynamic>> completeSoloMatch(
          String matchId, Map<String, dynamic> result) =>
      post('/matches/${Uri.encodeComponent(matchId)}/complete', result);
  void connectSocket() {
    socket?.dispose();
    socket = io.io(baseUrl, <String, dynamic>{
      'path': '/socket.io',
      'transports': ['websocket'],
      'auth': {'token': token},
      'reconnection': true,
      'reconnectionAttempts': 12
    });
  }

  void signOut() {
    token = null;
    socket?.dispose();
    socket = null;
  }
}
