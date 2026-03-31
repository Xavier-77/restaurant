package com.restaurant.api.controller;

import com.restaurant.api.model.entity.Notification;
import com.restaurant.api.model.entity.Ticket;
import com.restaurant.api.repository.NotificationRepository;
import com.restaurant.api.repository.TicketRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.Map;

@RestController
@RequiredArgsConstructor
public class DashboardController {

    private final NotificationRepository notificationRepository;
    private final TicketRepository ticketRepository;

    // ── Notifications ────────────────────────────────────────────────────────

    @GetMapping("/api/restaurants/{restaurantId}/notifications")
    public ResponseEntity<List<Notification>> getNotifications(@PathVariable String restaurantId) {
        return ResponseEntity.ok(notificationRepository.findByRestaurantIdAndUserIdIsNullOrderByTimestampDesc(restaurantId,
                org.springframework.data.domain.PageRequest.of(0, 50)));
    }

    @PatchMapping("/api/restaurants/{restaurantId}/notifications/{id}/read")
    @PreAuthorize("hasRole('ADMIN')")
    public ResponseEntity<Notification> markAsRead(@PathVariable String restaurantId,
            @PathVariable String id) {
        Notification notification = notificationRepository.findById(id)
                .filter(n -> n.getRestaurantId().equals(restaurantId))
                .orElseThrow(() -> new IllegalArgumentException("Notification not found"));
        notification.setRead(true);
        return ResponseEntity.ok(notificationRepository.save(notification));
    }

    @GetMapping("/api/restaurants/{restaurantId}/notifications/unread-count")
    public ResponseEntity<Map<String, Long>> getUnreadCount(@PathVariable String restaurantId) {
        long count = notificationRepository.countByRestaurantIdAndUserIdIsNullAndIsReadFalse(restaurantId);
        return ResponseEntity.ok(Map.of("count", count));
    }

    @PatchMapping("/api/restaurants/{restaurantId}/notifications/read-all")
    @PreAuthorize("hasRole('ADMIN')")
    @Transactional
    public ResponseEntity<Map<String, String>> markAllAsRead(@PathVariable String restaurantId) {
        List<Notification> unread = notificationRepository.findByRestaurantIdAndUserIdIsNullAndIsReadFalse(restaurantId);
        unread.forEach(n -> n.setRead(true));
        notificationRepository.saveAll(unread);
        return ResponseEntity.ok(Map.of("message", "All notifications marked as read"));
    }

    @DeleteMapping("/api/restaurants/{restaurantId}/notifications/{id}")
    @PreAuthorize("hasRole('ADMIN')")
    @Transactional
    public ResponseEntity<Map<String, String>> deleteNotification(@PathVariable String restaurantId,
            @PathVariable String id) {
        notificationRepository.deleteByRestaurantIdAndId(restaurantId, id);
        return ResponseEntity.ok(Map.of("message", "Notification deleted"));
    }

    @DeleteMapping("/api/restaurants/{restaurantId}/notifications/clear-read")
    @PreAuthorize("hasRole('ADMIN')")
    @Transactional
    public ResponseEntity<Map<String, String>> clearReadNotifications(@PathVariable String restaurantId) {
        notificationRepository.deleteByRestaurantIdAndUserIdIsNullAndIsReadTrue(restaurantId);
        return ResponseEntity.ok(Map.of("message", "Read notifications cleared"));
    }

    // ── Tickets ──────────────────────────────────────────────────────────────

    @PatchMapping("/api/restaurants/{restaurantId}/tickets/{id}/status")
    @PreAuthorize("hasRole('ADMIN')")
    public ResponseEntity<Ticket> updateTicketStatus(@PathVariable String restaurantId,
            @PathVariable String id,
            @RequestBody Map<String, String> body) {
        Ticket ticket = ticketRepository.findById(id)
                .filter(t -> t.getRestaurantId().equals(restaurantId))
                .orElseThrow(() -> new IllegalArgumentException("Ticket not found"));
        ticket.setStatus(body.get("status"));
        return ResponseEntity.ok(ticketRepository.save(ticket));
    }
}
