import 'dart:convert';

import 'package:http/http.dart' as http;

class PaystackApi {
  PaystackApi._();

  static const _baseUrl = 'https://g-value-backend.vercel.app/api';

  static Future<Map<String, dynamic>> initializeTransaction({
    required String email,
    required int amount,
    required String reference,
  }) async {
    final response = await http.post(
      Uri.parse('$_baseUrl/initialize'),
      headers: const {'Content-Type': 'application/json'},
      body: jsonEncode({
        'email': email,
        'amount': amount,
        'reference': reference,
      }),
    );
    return _decodeResponse(response);
  }

  static Future<Map<String, dynamic>> verifyTransaction(
    String reference,
  ) async {
    final response = await http.get(
      Uri.parse('$_baseUrl/verify').replace(
        queryParameters: {'reference': reference},
      ),
    );
    return _decodeResponse(response);
  }

  static Map<String, dynamic> _decodeResponse(http.Response response) {
    Object? decoded;
    try {
      decoded = jsonDecode(response.body);
    } on FormatException {
      throw const FormatException('Unexpected payment service response');
    }
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Unexpected payment service response');
    }
    if (response.statusCode < 200 ||
        response.statusCode >= 300 ||
        decoded['status'] != true) {
      throw Exception(
        decoded['message']?.toString() ?? 'Payment request failed',
      );
    }
    return decoded;
  }
}
