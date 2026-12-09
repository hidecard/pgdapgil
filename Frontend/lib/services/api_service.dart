import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

class ApiService {
  static const String baseUrl = 'http://localhost:8000/api';

  String? _token;

  String? get token => _token;

  void setToken(String? token) => _token = token;

  void clearToken() => _token = null;

  Map<String, String> _headers() {
    final headers = {
      'Accept': 'application/json',
    };
    if (_token != null) {
      headers['Authorization'] = 'Bearer $_token';
    }
    return headers;
  }

  Future<Map<String, dynamic>> postMultipart(
    String path, {
    required Map<String, String> fields,
    String? fileFieldName,
    XFile? file,
  }) async {
    try {
      final request = http.MultipartRequest(
        'POST',
        Uri.parse('$baseUrl$path'),
      );
      request.headers.addAll(_headers());
      request.fields.addAll(fields);
      if (fileFieldName != null && file != null) {
        request.files.add(
          http.MultipartFile.fromBytes(
            fileFieldName,
            await file.readAsBytes(),
            filename: file.name,
          ),
        );
      }
      final streamedResponse = await request.send().timeout(
        const Duration(seconds: 30),
      );
      final response = await http.Response.fromStream(streamedResponse);
      return _decode(response);
    } on http.ClientException {
      throw Exception('Server-sa htwet hta ma hlwar.');
    } on FormatException {
      throw Exception('Server mwayya data tin mal.');
    } catch (e) {
      throw Exception('Connection error: $e');
    }
  }

  /// Raw text response (used for the CSV export, which is not JSON).
  Future<String> getText(String path) async {
    try {
      final response = await http
          .get(Uri.parse('$baseUrl$path'), headers: _headers())
          .timeout(const Duration(seconds: 15));
      if (response.statusCode >= 400) {
        throw Exception('Request failed (${response.statusCode})');
      }
      return response.body;
    } on http.ClientException {
      throw Exception('Server-sa htwet hta ma hlwar.');
    } catch (e) {
      throw Exception('Connection error: $e');
    }
  }

  Future<Map<String, dynamic>> get(String path) async {
    try {
      final response = await http
          .get(Uri.parse('$baseUrl$path'), headers: _headers())
          .timeout(const Duration(seconds: 15));
      return _decode(response);
    } on http.ClientException {
      throw Exception('Server-sa htwet hta ma hlwar.');
    } on FormatException {
      throw Exception('Server mwayya data tin mal.');
    } catch (e) {
      throw Exception('Connection error: $e');
    }
  }

  Future<Map<String, dynamic>> post(String path, Map<String, dynamic> body) async {
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl$path'),
            // The body is JSON, so say so: without this some servers /
            // proxies will not treat the body as JSON.
            headers: {..._headers(), 'Content-Type': 'application/json'},
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 15));
      return _decode(response);
    } on http.ClientException {
      throw Exception('Server-sa htwet hta ma hlwar.');
    } on FormatException {
      throw Exception('Server mwayya data tin mal.');
    } catch (e) {
      throw Exception('Connection error: $e');
    }
  }

  Future<Map<String, dynamic>> put(String path, Map<String, dynamic> body) async {
    try {
      final response = await http
          .put(
            Uri.parse('$baseUrl$path'),
            headers: {..._headers(), 'Content-Type': 'application/json'},
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 15));
      return _decode(response);
    } on http.ClientException {
      throw Exception('Server-sa htwet hta ma hlwar.');
    } on FormatException {
      throw Exception('Server mwayya data tin mal.');
    } catch (e) {
      throw Exception('Connection error: $e');
    }
  }

  Future<Map<String, dynamic>> delete(String path) async {
    try {
      final response = await http
          .delete(Uri.parse('$baseUrl$path'), headers: _headers())
          .timeout(const Duration(seconds: 15));
      return _decode(response);
    } on http.ClientException {
      throw Exception('Server-sa htwet hta ma hlwar.');
    } on FormatException {
      throw Exception('Server mwayya data tin mal.');
    } catch (e) {
      throw Exception('Connection error: $e');
    }
  }

  Map<String, dynamic> _decode(http.Response response) {
    try {
      if (response.body.isEmpty) {
        throw Exception('Empty response from server (${response.statusCode})');
      }
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      if (response.statusCode >= 400) {
        throw Exception(data['error'] ?? 'Request failed (${response.statusCode})');
      }
      return data;
    } on FormatException catch (e) {
      throw Exception('Server response format error: ${e.message}. Body: ${response.body}');
    }
  }
}
