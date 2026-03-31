package com.restaurant.api.controller;

import com.restaurant.api.model.entity.Promotion;
import com.restaurant.api.repository.PromotionRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.time.LocalDateTime;
import java.util.List;

@RestController
@RequestMapping("/api/promotions")
@RequiredArgsConstructor
public class GlobalPromotionController {

    private final PromotionRepository promotionRepository;

    @GetMapping("/active")
    public ResponseEntity<List<Promotion>> getAllActivePromotions() {
        return ResponseEntity.ok(promotionRepository.findByIsActiveTrueAndEndDateAfter(LocalDateTime.now()));
    }
}
