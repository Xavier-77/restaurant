import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:restaurant_mobile/main.dart';
import 'package:restaurant_mobile/services/api_service.dart';
import 'dart:convert';
import 'dart:async';

class NotificationService {
  static http.Client? _client;
  static bool _isListening = false;
  static String? _currentUserId;

  static void _showInAppNotification(String message, {bool isError = false}) {
    final state = RestaurantApp.scaffoldMessengerKey.currentState;
    if (state == null) {
      debugPrint('⚠️ Cannot show notification: scaffoldMessengerKey.currentState is NULL');
      return;
    }
    state.showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : Colors.green,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 4),
      ),
    );
  }

  static Future<void> startListening(String userId) async {
    // If already listening to THE SAME user, do nothing
    if (_isListening && _currentUserId == userId) return;
    
    // If listening to a DIFFERENT user, stop first
    if (_isListening) {
      stopListening();
    }
    
    _isListening = true;
    _currentUserId = userId;
    _client = http.Client();

    final String url = '${ApiService.baseUrl}/sse/user/$userId';
    debugPrint('🚀 Starting SSE listener for user: $userId at $url');

    try {
      final request = http.Request('GET', Uri.parse(url));
      request.headers['Accept'] = 'text/event-stream';
      request.headers['Cache-Control'] = 'no-cache';

      final response = await _client!.send(request);
      
      response.stream.transform(utf8.decoder).transform(const LineSplitter()).listen((line) {
        if (line.startsWith('data:')) {
          final data = line.substring(5).trim();
          debugPrint('🔔 SSE Notification Received for $userId: $data');
          if (data == "Review reply received") {
            _showInAppNotification("Le restaurant a répondu à votre avis ! 💬");
          } else if (data != "ok" && data.isNotEmpty) {
            _showInAppNotification(data);
          }
        }
      }, onError: (e) {
        debugPrint('❌ SSE Error for $userId: $e');
        if (_currentUserId == userId) {
          _isListening = false;
          _reconnect(userId);
        }
      }, onDone: () {
        debugPrint('⏹️ SSE Connection closed for $userId');
        if (_currentUserId == userId) {
          _isListening = false;
          _reconnect(userId);
        }
      });
    } catch (e) {
      debugPrint('❌ Failed to start SSE for $userId: $e');
      if (_currentUserId == userId) {
        _isListening = false;
        _reconnect(userId);
      }
    }
  }

  static void _reconnect(String userId) {
    if (!_isListening && _currentUserId == userId) {
      Future.delayed(const Duration(seconds: 5), () => startListening(userId));
    }
  }

  static void stopListening() {
    _client?.close();
    _client = null;
    _isListening = false;
    _currentUserId = null;
    debugPrint('Stopped listening to notifications');
  }
}
