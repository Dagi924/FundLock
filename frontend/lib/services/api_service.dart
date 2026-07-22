import 'dart:convert';
import 'dart:typed_data'; // For Uint8List
import 'package:http/http.dart' as http;
import '../config/api.dart';
import 'package:http_parser/http_parser.dart';
import 'package:mime/mime.dart';
import '../models/user.dart';
import '../models/transaction.dart';

class ApiService {
  /// Helper function for error-safe decoding
  static Map<String, dynamic> _decodeResponse(http.Response response) {
    try {
      return jsonDecode(response.body) as Map<String, dynamic>;
    } catch (e) {
      return {
        'error': 'Invalid server response',
        'status': response.statusCode,
        'raw': response.body,
      };
    }
  }

  /// Simple Register (no KYC)
  static Future<Map<String, dynamic>> register(
      String name, String email, String password) async {
    final response = await http.post(
      Uri.parse('${ApiConfig.baseUrl}/register'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'name': name, 'email': email, 'password': password}),
    );
    return _decodeResponse(response);
  }

  /// Register with KYC documents, face image, and role
  static Future<Map<String, dynamic>> registerWithKyc({
    required String name,
    required String email,
    required String password,
    required String role, // 'raiser' or 'receiver'
    Uint8List? kycBytes,
    String? kycFileName,
    Uint8List? faceBytes,
    String? faceFileName,
  }) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}/register_kyc');
    final request = http.MultipartRequest('POST', uri);

    request.fields['name'] = name;
    request.fields['email'] = email;
    request.fields['password'] = password;
    request.fields['role'] = role;

    if (role == 'receiver' && kycBytes != null && kycFileName != null) {
      final kycMimeType = lookupMimeType(kycFileName) ?? 'application/octet-stream';
      request.files.add(
        http.MultipartFile.fromBytes(
          'trade_permit',
          kycBytes,
          filename: kycFileName,
          contentType: MediaType.parse(kycMimeType),
        ),
      );
    }

    if (faceBytes != null && faceFileName != null) {
      final faceMimeType = lookupMimeType(faceFileName) ?? 'application/octet-stream';
      request.files.add(
        http.MultipartFile.fromBytes(
          'face_image',
          faceBytes,
          filename: faceFileName,
          contentType: MediaType.parse(faceMimeType),
        ),
      );
    }

    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);

    return _decodeResponse(response);
  }

  /// Login (returns a User + token map if available)
  static Future<Map<String, dynamic>> login(String email, String password) async {
    try {
      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': email.trim(), 'password': password}),
      );

      if (response.statusCode == 401) {
        return {
          'status': 'unauthorized',
          'message': 'Invalid email or password',
        };
      }

      final decoded = _decodeResponse(response);

      if (decoded.containsKey('user') && decoded['user'] is Map<String, dynamic>) {
        decoded['user'] = User.fromJson(decoded['user']);
      }

      return decoded;
    } catch (e) {
      return {
        'status': 'error',
        'message': 'Failed to connect to server: $e',
      };
    }
  }

  /// Get user by ID
  static Future<Map<String, dynamic>> getUser(int userId) async {
    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/users/$userId'),
        headers: {'Content-Type': 'application/json'},
      );

      final decoded = _decodeResponse(response);

      if (decoded.containsKey('user') && decoded['user'] is Map<String, dynamic>) {
        decoded['user'] = User.fromJson(decoded['user']);
      }

      return decoded;
    } catch (e) {
      return {
        'status': 'error',
        'message': 'Failed to fetch user: $e',
      };
    }
  }

  /// Use a token for a transaction
  static Future<Map<String, dynamic>> useToken({
    required int userId,
    required String token,
    required double amount,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/tokens/use_token'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'user_id': userId,
          'token': token,
          'amount': amount,
        }),
      );

      final decoded = _decodeResponse(response);

      // decoded may include updated balance
      if (decoded.containsKey('balance')) {
        decoded['balance'] = decoded['balance'];
      }

      return decoded;
    } catch (e) {
      return {
        'status': 'error',
        'message': 'Failed to use token: $e',
      };
    }
  }

  /// Create transaction (deposit / transfer)
  static Future<bool> createTransaction(
    int? senderId,
    int? receiverId,
    double amount,
  ) async {
    final response = await http.post(
      Uri.parse('${ApiConfig.baseUrl}/transaction'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'sender_id': senderId,
        'receiver_id': receiverId,
        'amount': amount,
      }),
    );

    final decoded = _decodeResponse(response);
    return decoded['status'] == 'success';
  }

  /// Get transactions of a user (returns typed list)
  static Future<List<Transaction>> getTransactions(int userId) async {
    final response = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/transactions/$userId'),
    );

    try {
      final List<dynamic> decoded = jsonDecode(response.body);
      return decoded.map((e) => Transaction.fromJson(e)).toList();
    } catch (e) {
      return [];
    }
  }
}
