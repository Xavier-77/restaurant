package com.restaurant.api.controller;

import com.restaurant.api.model.dto.OrderDto;
import com.restaurant.api.model.entity.Order;
import com.restaurant.api.security.JwtUtil;
import com.restaurant.api.service.OrderService;
import com.restaurant.api.service.SseService;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.multipart.MultipartFile;
import org.springframework.web.servlet.mvc.method.annotation.SseEmitter;
import org.springframework.beans.factory.annotation.Value;

import java.io.IOException;
import java.util.List;
import java.util.Map;

@RestController
@RequiredArgsConstructor
public class OrderController {

    private final OrderService orderService;
    private final SseService sseService;
    private final JwtUtil jwtUtil;

    @Value("${app.upload.dir}")
    private String uploadDir;

    // ── SSE endpoint for real-time updates ──────────────────────────────────
    @GetMapping(value = "/api/sse/{restaurantId}", produces = MediaType.TEXT_EVENT_STREAM_VALUE)
    public SseEmitter subscribe(@PathVariable String restaurantId) {
        return sseService.subscribe(restaurantId);
    }

    @GetMapping(value = "/api/sse/user/{userId}", produces = MediaType.TEXT_EVENT_STREAM_VALUE)
    public SseEmitter subscribeUser(@PathVariable String userId) {
        return sseService.subscribeUser(userId);
    }

    // ── Orders ───────────────────────────────────────────────────────────────
    @GetMapping("/api/restaurants/{restaurantId}/orders")
    public ResponseEntity<List<Order>> getOrders(@PathVariable String restaurantId) {
        return ResponseEntity.ok(orderService.getOrders(restaurantId));
    }

    @GetMapping("/api/restaurants/{restaurantId}/orders/{orderId}")
    public ResponseEntity<Order> getOrder(@PathVariable String restaurantId,
            @PathVariable String orderId) {
        return ResponseEntity.ok(orderService.getOrder(restaurantId, orderId));
    }

    @PostMapping("/api/restaurants/{restaurantId}/orders")
    public ResponseEntity<Order> createOrder(@PathVariable String restaurantId,
            @Valid @RequestBody OrderDto.CreateOrderRequest req,
            Authentication auth) {
        String userId = auth != null ? auth.getName() : "guest";
        return ResponseEntity.ok(orderService.createOrder(restaurantId, userId, req));
    }

    @PatchMapping("/api/restaurants/{restaurantId}/orders/{orderId}/status")
    public ResponseEntity<Order> updateStatus(@PathVariable String restaurantId,
            @PathVariable String orderId,
            @Valid @RequestBody OrderDto.UpdateStatusRequest req) {
        return ResponseEntity.ok(orderService.updateStatus(restaurantId, orderId, req.getStatus()));
    }

    @PostMapping("/api/restaurants/{restaurantId}/orders/{orderId}/cancel")
    public ResponseEntity<Order> cancelOrder(@PathVariable String restaurantId,
            @PathVariable String orderId,
            Authentication auth) {
        String userId = auth != null ? auth.getName() : "guest";
        return ResponseEntity.ok(orderService.cancelOrder(restaurantId, orderId, userId));
    }

    @PatchMapping("/api/restaurants/{restaurantId}/orders/{orderId}/payment-status")
    public ResponseEntity<Order> updatePaymentStatus(@PathVariable String restaurantId,
            @PathVariable String orderId,
            @Valid @RequestBody OrderDto.UpdatePaymentStatusRequest req) {
        return ResponseEntity.ok(orderService.updatePaymentStatus(restaurantId, orderId, req.getPaymentStatus()));
    }

    @PostMapping("/api/restaurants/{restaurantId}/orders/voice-note")
    public ResponseEntity<Map<String, String>> uploadVoiceNote(@PathVariable String restaurantId,
            @RequestParam("file") MultipartFile file) throws IOException {
        String url = orderService.uploadVoiceNote(restaurantId, file, uploadDir);
        return ResponseEntity.ok(Map.of("url", url));
    }

    @PatchMapping("/api/restaurants/{restaurantId}/orders/{orderId}/response")
    public ResponseEntity<Order> updateResponse(@PathVariable String restaurantId,
            @PathVariable String orderId,
            @RequestBody Map<String, String> req) {
        return ResponseEntity.ok(orderService.updateResponse(restaurantId, orderId, req.get("url")));
    }
}
