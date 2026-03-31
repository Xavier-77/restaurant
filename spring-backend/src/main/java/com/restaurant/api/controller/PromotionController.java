package com.restaurant.api.controller;

import com.restaurant.api.model.entity.Promotion;
import com.restaurant.api.repository.PromotionRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.*;

import java.time.LocalDateTime;
import java.util.List;
import java.util.Map;

@RestController
@RequestMapping("/api/restaurants/{restaurantId}/promotions")
@RequiredArgsConstructor
public class PromotionController {

    private final PromotionRepository promotionRepository;

    @GetMapping
    public ResponseEntity<List<Promotion>> getPromotions(
            @PathVariable String restaurantId,
            @RequestParam(defaultValue = "false") boolean onlyActive) {
        if (onlyActive) {
            return ResponseEntity.ok(
                    promotionRepository.findByRestaurantIdAndIsActiveTrueAndEndDateAfter(restaurantId,
                            LocalDateTime.now()));
        }
        return ResponseEntity.ok(promotionRepository.findByRestaurantIdOrderByStartDateDesc(restaurantId));
    }

    @PostMapping
    @PreAuthorize("hasRole('ADMIN')")
    public ResponseEntity<Promotion> createPromotion(@PathVariable String restaurantId,
            @RequestBody Promotion promotion) {
        promotion.setRestaurantId(restaurantId);
        return ResponseEntity.ok(promotionRepository.save(promotion));
    }

    @PutMapping("/{id}")
    @PreAuthorize("hasRole('ADMIN')")
    public ResponseEntity<Promotion> updatePromotion(@PathVariable String restaurantId,
            @PathVariable String id,
            @RequestBody Promotion updatedPromotion) {
        Promotion existing = promotionRepository.findById(id)
                .filter(p -> p.getRestaurantId().equals(restaurantId))
                .orElseThrow(() -> new IllegalArgumentException("Promotion not found"));

        existing.setTitle(updatedPromotion.getTitle());
        existing.setDescription(updatedPromotion.getDescription());
        existing.setDiscountValue(updatedPromotion.getDiscountValue());
        existing.setDiscountType(updatedPromotion.getDiscountType());
        existing.setMinOrderAmount(updatedPromotion.getMinOrderAmount());
        existing.setStartDate(updatedPromotion.getStartDate());
        existing.setEndDate(updatedPromotion.getEndDate());
        existing.setActive(updatedPromotion.isActive());
        existing.setBirthdayPromo(updatedPromotion.isBirthdayPromo());
        existing.setTargetItems(updatedPromotion.getTargetItems());

        return ResponseEntity.ok(promotionRepository.save(existing));
    }

    @DeleteMapping("/{id}")
    @PreAuthorize("hasRole('ADMIN')")
    public ResponseEntity<Map<String, String>> deletePromotion(@PathVariable String restaurantId,
            @PathVariable String id) {
        promotionRepository.deleteById(id);
        return ResponseEntity.ok(Map.of("message", "Promotion deleted"));
    }
}
