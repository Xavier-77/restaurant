package com.restaurant.api.controller;

import com.restaurant.api.model.entity.Notification;
import com.restaurant.api.model.entity.Review;
import com.restaurant.api.repository.NotificationRepository;
import com.restaurant.api.repository.ReviewRepository;
import com.restaurant.api.service.SseService;
import lombok.RequiredArgsConstructor;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.*;

import java.time.LocalDateTime;
import java.util.List;
import java.util.Map;

@RestController
@RequestMapping("/api/restaurants/{restaurantId}/reviews")
@RequiredArgsConstructor
public class ReviewController {

    private final ReviewRepository reviewRepository;
    private final NotificationRepository notificationRepository;
    private final SseService sseService;

    @GetMapping
    public ResponseEntity<List<Review>> getReviews(@PathVariable String restaurantId) {
        return ResponseEntity.ok(reviewRepository.findByRestaurantIdOrderByCreatedAtDesc(restaurantId));
    }

    @GetMapping("/order/{orderId}")
    public ResponseEntity<Review> getReviewByOrderId(@PathVariable String restaurantId,
            @PathVariable String orderId) {
        return reviewRepository.findByOrderId(orderId)
                .filter(r -> r.getRestaurantId().equals(restaurantId))
                .map(ResponseEntity::ok)
                .orElse(ResponseEntity.notFound().build());
    }

    @PostMapping
    public ResponseEntity<Review> addReview(@PathVariable String restaurantId,
            @RequestBody Review review,
            Authentication auth) {
        review.setRestaurantId(restaurantId);
        if (auth != null) {
            review.setUserId(auth.getName());
        } else if (review.getUserId() == null || review.getUserId().isEmpty()) {
            review.setUserId("guest");
        }
        // If userId is passed in request body (for guest persistence), it is already set in the review object via JSON deserialization
        Review saved = reviewRepository.save(review);

        // Notify restaurant owner
        Notification notification = Notification.builder()
                .restaurantId(restaurantId)
                .type("NEW_REVIEW")
                .title("Nouvel avis")
                .message("Un client a laissé un avis : "
                        + (saved.getComment() != null ? saved.getComment() : "Pas de commentaire"))
                .priority("medium")
                .relatedId(saved.getId())
                .build();
        notificationRepository.save(notification);
        sseService.broadcast(restaurantId, "NEW_NOTIFICATION", "New review received");
        sseService.broadcast(restaurantId, "REVIEW_UPDATED", saved.getId());

        return ResponseEntity.ok(saved);
    }

    @PatchMapping("/{reviewId}/response")
    @PreAuthorize("hasRole('ADMIN')")
    public ResponseEntity<Review> respondToReview(@PathVariable String restaurantId,
            @PathVariable String reviewId,
            @RequestBody Map<String, String> body) {
        Review review = reviewRepository.findById(reviewId)
                .filter(r -> r.getRestaurantId().equals(restaurantId))
                .orElseThrow(() -> new IllegalArgumentException("Review not found"));
        review.setOwnerResponse(body.get("response"));
        review.setRespondedAt(LocalDateTime.now());
        Review saved = reviewRepository.save(review);

        // Notify dashboard to refresh
        sseService.broadcast(restaurantId, "REVIEW_UPDATED", reviewId);

        return ResponseEntity.ok(saved);
    }
}
