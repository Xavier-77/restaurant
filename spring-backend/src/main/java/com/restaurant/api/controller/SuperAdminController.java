package com.restaurant.api.controller;

import com.restaurant.api.model.dto.SuperAdminDto;
import com.restaurant.api.model.entity.Restaurant;
import com.restaurant.api.model.entity.User;
import com.restaurant.api.repository.RestaurantRepository;
import com.restaurant.api.repository.UserRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.*;

import java.time.LocalDateTime;

@RestController
@RequestMapping("/api/super-admin")
@RequiredArgsConstructor
@PreAuthorize("hasRole('SUPER_ADMIN')")
public class SuperAdminController {

    private final RestaurantRepository restaurantRepository;
    private final UserRepository userRepository;
    private final PasswordEncoder passwordEncoder;

    @PostMapping("/restaurants")
    @Transactional
    public ResponseEntity<Restaurant> createRestaurant(@RequestBody SuperAdminDto.CreateRestaurantRequest req) {
        if (userRepository.existsByEmail(req.getAdminEmail())) {
            throw new IllegalArgumentException("Email already exists");
        }

        String restaurantId = "rest-" + (System.currentTimeMillis() % 100000);

        User admin = User.builder()
                .email(req.getAdminEmail())
                .password(passwordEncoder.encode(req.getAdminPassword()))
                .name(req.getAdminName())
                .role("admin")
                .restaurantId(restaurantId)
                .build();

        admin = userRepository.save(admin);

        Restaurant restaurant = Restaurant.builder()
                .id(restaurantId)
                .name(req.getName())
                .address(req.getAddress())
                .ownerId(admin.getId())
                .email(req.getAdminEmail())
                .isActive(true)
                .isOpen(true)
                .subscriptionEndDate(LocalDateTime.now().plusMonths(1).withHour(23).withMinute(59).withSecond(59).withNano(0)) // 1 month free by default, normalized to end of day
                .subscriptionMonths(1)
                .currency("FCFA")
                .build();

        return ResponseEntity.ok(restaurantRepository.save(restaurant));
    }

    @PatchMapping("/restaurants/{id}/subscription")
    public ResponseEntity<Restaurant> updateSubscription(@PathVariable String id,
            @RequestBody SuperAdminDto.UpdateSubscriptionRequest req) {
        Restaurant restaurant = restaurantRepository.findById(id)
                .orElseThrow(() -> new IllegalArgumentException("Restaurant not found"));

        LocalDateTime currentEnd = restaurant.getSubscriptionEndDate();
        if (currentEnd == null || currentEnd.isBefore(LocalDateTime.now())) {
            currentEnd = LocalDateTime.now();
        }

        restaurant.setSubscriptionEndDate(currentEnd.plusMonths(req.getMonths()).withHour(23).withMinute(59).withSecond(59).withNano(0));
        restaurant.setSubscriptionMonths((restaurant.getSubscriptionMonths() != null ? restaurant.getSubscriptionMonths() : 0) + req.getMonths());
        restaurant.setActive(true); // Re-activate if it was blocked

        return ResponseEntity.ok(restaurantRepository.save(restaurant));
    }

    @PatchMapping("/restaurants/{id}/status")
    public ResponseEntity<Restaurant> updateStatus(@PathVariable String id,
            @RequestBody SuperAdminDto.UpdateStatusRequest req) {
        Restaurant restaurant = restaurantRepository.findById(id)
                .orElseThrow(() -> new IllegalArgumentException("Restaurant not found"));
        restaurant.setActive(req.isActive());
        return ResponseEntity.ok(restaurantRepository.save(restaurant));
    }

    @GetMapping("/restaurants/{id}/admin")
    public ResponseEntity<SuperAdminDto.AdminDetailsResponse> getAdminDetails(@PathVariable String id) {
        User admin = userRepository.findByRestaurantId(id)
                .orElseThrow(() -> new IllegalArgumentException("Admin not found for this restaurant"));

        return ResponseEntity.ok(SuperAdminDto.AdminDetailsResponse.builder()
                .id(admin.getId())
                .email(admin.getEmail())
                .name(admin.getName())
                .build());
    }

    @GetMapping("/stats")
    public ResponseEntity<SuperAdminDto.GlobalStatsResponse> getGlobalStats() {
        long total = restaurantRepository.count();
        long active = restaurantRepository.findByIsActiveTrue().size();
        
        return ResponseEntity.ok(SuperAdminDto.GlobalStatsResponse.builder()
                .totalRestaurants(total)
                .activeRestaurants(active)
                .inactiveRestaurants(total - active)
                .build());
    }
}
