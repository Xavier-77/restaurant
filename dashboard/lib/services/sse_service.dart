import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'api_service.dart';

class SseService extends ChangeNotifier {
  static final SseService _instance = SseService._internal();
  factory SseService() => _instance;
  SseService._internal();

  http.Client? _client;
  bool _isListening = false;
  final _eventController = StreamController<SseEvent>.broadcast();

  Stream<SseEvent> get eventStream => _eventController.stream;

  void startListening(String restaurantId) async {
    if (_isListening) return;
    _isListening = true;
    _client = http.Client();

    // Use the base URL but strip /api if necessary.
    // OrderController has @GetMapping("/api/sse/{restaurantId}")
    final String url = '${ApiService.baseUrl}/sse/$restaurantId';
    debugPrint('🚀 Starting Dashboard SSE listener: $url');

    try {
      final request = http.Request('GET', Uri.parse(url));
      request.headers['Accept'] = 'text/event-stream';
      request.headers['Cache-Control'] = 'no-cache';

      final response = await _client!.send(request);
      
      String? lastEventType;
      response.stream.transform(utf8.decoder).transform(const LineSplitter()).listen((line) {
        if (line.startsWith('event:')) {
          lastEventType = line.substring(6).trim();
        } else if (line.startsWith('data:')) {
          final data = line.substring(5).trim();
          debugPrint('🔔 Dashboard SSE Received: event=$lastEventType, data=$data');
          
          _eventController.add(SseEvent(type: lastEventType ?? 'ORDER_UPDATED', data: data));
          lastEventType = null; // Reset for next data
        }
      }, onError: (e) {
        debugPrint('❌ Dashboard SSE Error: $e');
        _isListening = false;
        _reconnect(restaurantId);
      }, onDone: () {
        debugPrint('⏹️ Dashboard SSE Connection closed');
        _isListening = false;
        _reconnect(restaurantId);
      });
    } catch (e) {
      debugPrint('❌ Failed to start Dashboard SSE: $e');
      _isListening = false;
      _reconnect(restaurantId);
    }
  }

  void _reconnect(String restaurantId) {
    if (!_isListening) {
      Future.delayed(const Duration(seconds: 5), () => startListening(restaurantId));
    }
  }

  void stopListening() {
    _client?.close();
    _client = null;
    _isListening = false;
  }
}

class SseEvent {
  final String type;
  final String data;
  SseEvent({required this.type, required this.data});
}
