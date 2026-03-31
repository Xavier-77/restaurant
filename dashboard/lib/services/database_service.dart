import 'dart:async';
import 'dart:typed_data';
import 'package:restaurant_dashboard/models/menu_item.dart';
import 'package:restaurant_dashboard/models/restaurant_order.dart';
import 'package:restaurant_dashboard/services/menu_api_service.dart';
import 'package:restaurant_dashboard/services/order_api_service.dart';
import 'package:restaurant_dashboard/services/category_api_service.dart';
import 'package:restaurant_dashboard/services/ticket_api_service.dart';
import 'package:restaurant_dashboard/services/review_api_service.dart';
import 'package:restaurant_dashboard/services/restaurant_api_service.dart';

class DatabaseService {
  final String restaurantId;
  late final MenuApiService _menuApi;
  late final OrderApiService _orderApi;
  late final CategoryApiService _categoryApi;
  late final TicketApiService _ticketApi;
  late final ReviewApiService _reviewApi;
  late final RestaurantApiService _restaurantApi;

  // Persistent streams
  final _ordersController = StreamController<List<RestaurantOrder>>.broadcast();
  final _reviewsController = StreamController<List<Map<String, dynamic>>>.broadcast();
  final _ticketsController = StreamController<List<Map<String, dynamic>>>.broadcast();
  Timer? _pollingTimer;

  DatabaseService({this.restaurantId = 'default'}) {
    _menuApi = MenuApiService(restaurantId: restaurantId);
    _orderApi = OrderApiService(restaurantId: restaurantId);
    _categoryApi = CategoryApiService(restaurantId: restaurantId);
    _ticketApi = TicketApiService(restaurantId: restaurantId);
    _reviewApi = ReviewApiService(restaurantId: restaurantId);
    _restaurantApi = RestaurantApiService(restaurantId: restaurantId);
  }

  // --- Menu Operations ---

  Stream<List<MenuItem>> getMenuItems() {
    return Stream.fromFuture(_menuApi.getMenuItems());
  }

  Future<void> addMenuItem(MenuItem item) async {
    await _menuApi.addMenuItem(item);
  }

  Future<void> updateMenuItem(MenuItem item) async {
    await _menuApi.updateMenuItem(item);
  }

  Future<void> deleteMenuItem(String id) async {
    await _menuApi.deleteMenuItem(id);
  }

  Future<String> uploadImage(Uint8List fileData, String itemId) async {
    // API service handles image upload
    return await _menuApi.uploadImage(fileData, itemId);
  }

  // --- Category Operations ---

  Stream<List<String>> getCategories() {
    return Stream.fromFuture(_categoryApi.getCategories());
  }

  Future<void> addCategory(String name) async {
    await _categoryApi.addCategory(name);
  }

  Future<void> deleteCategory(String name) async {
    await _categoryApi.deleteCategory(name);
  }

  // --- Order Operations ---

  Stream<List<RestaurantOrder>> getOrders() {
    _refreshOrders();
    return _ordersController.stream;
  }

  Future<void> _refreshOrders() async {
    try {
      final orders = await _orderApi.getOrders();
      _ordersController.add(orders);
    } catch (e) {
      _ordersController.addError(e);
    }
  }

  void refreshOrders() {
    _refreshOrders();
  }

  Future<void> updateOrderStatus(String orderId, String status) async {
    await _orderApi.updateOrderStatus(orderId, status);
    _refreshOrders(); // Refresh after status update
  }

  Future<String> uploadVoiceNote(String filePath) async {
    return await _orderApi.uploadVoiceNote(filePath);
  }

  Future<void> updateOrderResponse(String orderId, String responseUrl) async {
    await _orderApi.updateOrderResponse(orderId, responseUrl);
    _refreshOrders();
  }

  // --- Ticket Operations ---

  Stream<List<Map<String, dynamic>>> getTickets() {
    _refreshTickets();
    return _ticketsController.stream;
  }

  Future<void> _refreshTickets() async {
    try {
      final tickets = await _ticketApi.getTickets();
      _ticketsController.add(tickets);
    } catch (e) {
      _ticketsController.addError(e);
    }
  }

  void refreshTickets() {
    _refreshTickets();
  }

  Future<void> updateTicketStatus(String ticketId, String status) async {
    await _ticketApi.updateTicketStatus(ticketId, status);
    _refreshTickets();
  }

  // --- Restaurant Configuration ---

  Stream<dynamic> getRestaurantConfig() {
    return Stream.fromFuture(_restaurantApi.getConfig());
  }

  Future<void> updateRestaurantConfig(Map<String, dynamic> data) async {
    await _restaurantApi.updateConfig(data);
  }

  Future<String> uploadLogo(Uint8List fileData) async {
    return await _restaurantApi.uploadImage(fileData);
  }

  // --- Review Operations ---
  
  Stream<List<Map<String, dynamic>>> getReviews() {
    _refreshReviews();
    return _reviewsController.stream;
  }

  Future<void> _refreshReviews() async {
    try {
      final reviews = await _reviewApi.getReviews();
      _reviewsController.add(reviews);
    } catch (e) {
      _reviewsController.addError(e);
    }
  }

  void refreshReviews() {
    _refreshReviews();
  }

  Future<void> addReviewResponse(String reviewId, String response) async {
    await _reviewApi.addReviewResponse(reviewId, response);
    _refreshReviews(); // Immediate refresh after saving
  }

  Future<List<Map<String, dynamic>>> getAllRestaurants() async {
    return await _restaurantApi.getAllRestaurants();
  }

  Future<void> deleteRestaurant() async {
    // This should ideally be handled by a dedicated service or admin API
    await _restaurantApi.deleteRestaurant();
  }
}
