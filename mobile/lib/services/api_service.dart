import 'dart:io';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

class ApiService {
  static String get baseUrl {
    // For web development
    if (kIsWeb) return 'http://localhost:8080/api';
    
    // Use your computer's local network IP for physical devices and emulators
    // Computer IP: 192.168.11.103
    return 'http://10.176.229.60:8080/api';
  }
  
  static Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('jwt_token');
  }

  static Future<Map<String, String>> getHeaders() async {
    final token = await getToken();
    return {
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  static Future<http.Response> get(String endpoint) async {
    final headers = await getHeaders();
    return await http.get(Uri.parse('$baseUrl$endpoint'), headers: headers);
  }

  static Future<http.Response> post(String endpoint, dynamic body) async {
    final headers = await getHeaders();
    return await http.post(
      Uri.parse('$baseUrl$endpoint'),
      headers: headers,
      body: jsonEncode(body),
    );
  }

  static Future<http.Response> put(String endpoint, dynamic body) async {
    final headers = await getHeaders();
    return await http.put(
      Uri.parse('$baseUrl$endpoint'),
      headers: headers,
      body: jsonEncode(body),
    );
  }

  static Future<http.Response> patch(String endpoint, dynamic body) async {
    final headers = await getHeaders();
    return await http.patch(
      Uri.parse('$baseUrl$endpoint'),
      headers: headers,
      body: jsonEncode(body),
    );
  }

  static Future<http.Response> delete(String endpoint) async {
    final headers = await getHeaders();
    return await http.delete(Uri.parse('$baseUrl$endpoint'), headers: headers);
  }

  static String buildImageUrl(String path) {
    if (path.isEmpty) return 'https://via.placeholder.com/300x200';
    if (path.startsWith('http')) return path;
    // Remove /api from baseUrl to get the server root (http://localhost:8080)
    final root = baseUrl.replaceAll('/api', '');
    return '$root$path';
  }

  static Future<List<dynamic>> getActivePromotions() async {
    final response = await http.get(Uri.parse('$baseUrl/promotions/active'));
    if (response.statusCode == 200) {
      return json.decode(response.body);
    }
    return [];
  }
}
