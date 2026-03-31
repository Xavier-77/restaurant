package com.restaurant.api.controller;

import com.restaurant.api.model.entity.Restaurant;
import com.restaurant.api.repository.RestaurantRepository;
import com.restaurant.api.service.RestaurantService;
import lombok.RequiredArgsConstructor;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.multipart.MultipartFile;

import java.io.IOException;
import java.util.List;
import java.util.Map;

import org.springframework.security.core.Authentication;

@RestController
@RequestMapping("/api/restaurants")
@RequiredArgsConstructor
public class RestaurantController {

    private final RestaurantRepository restaurantRepository;
    private final RestaurantService restaurantService;

    @Value("${app.upload.dir}")
    private String uploadDir;

    @GetMapping
    public ResponseEntity<List<Restaurant>> getActiveRestaurants(Authentication authentication) {
        if (authentication != null && authentication.getAuthorities().stream()
                .anyMatch(a -> a.getAuthority().equals("ROLE_SUPER_ADMIN"))) {
            return ResponseEntity.ok(restaurantRepository.findAll());
        }
        // Return all restaurants so the mobile app can show blocked ones as grayed out
        return ResponseEntity.ok(restaurantRepository.findAll());
    }

    @GetMapping("/{id}")
    public ResponseEntity<Restaurant> getRestaurant(@PathVariable String id) {
        return ResponseEntity.ok(
                restaurantRepository.findById(id)
                        .orElseThrow(() -> new IllegalArgumentException("Restaurant not found")));
    }

    @PatchMapping("/{id}")
    @PreAuthorize("hasRole('ADMIN')")
    public ResponseEntity<Restaurant> updateRestaurant(@PathVariable String id,
            @RequestBody Map<String, Object> updates) {
        Restaurant restaurant = restaurantRepository.findById(id)
                .orElseThrow(() -> new IllegalArgumentException("Restaurant not found"));

        if (updates.containsKey("name"))
            restaurant.setName((String) updates.get("name"));
        if (updates.containsKey("address"))
            restaurant.setAddress((String) updates.get("address"));
        if (updates.containsKey("phone"))
            restaurant.setPhone((String) updates.get("phone"));
        if (updates.containsKey("description"))
            restaurant.setDescription((String) updates.get("description"));
        if (updates.containsKey("currency"))
            restaurant.setCurrency((String) updates.get("currency"));
        if (updates.containsKey("whatsappNumber"))
            restaurant.setWhatsappNumber((String) updates.get("whatsappNumber"));
        if (updates.containsKey("isActive"))
            restaurant.setActive((Boolean) updates.get("isActive"));
        if (updates.containsKey("isOpen"))
            restaurant.setOpen((Boolean) updates.get("isOpen"));
        if (updates.containsKey("logoUrl"))
            restaurant.setLogoUrl((String) updates.get("logoUrl"));
        if (updates.containsKey("prepTime"))
            restaurant.setPrepTime(((Number) updates.get("prepTime")).doubleValue());
        if (updates.containsKey("dailyRevenueGoal"))
            restaurant.setDailyRevenueGoal(((Number) updates.get("dailyRevenueGoal")).doubleValue());
        if (updates.containsKey("latitude"))
            restaurant.setLatitude(((Number) updates.get("latitude")).doubleValue());
        if (updates.containsKey("longitude"))
            restaurant.setLongitude(((Number) updates.get("longitude")).doubleValue());

        return ResponseEntity.ok(restaurantRepository.save(restaurant));
    }

    @PostMapping("/{id}/image")
    @PreAuthorize("hasRole('ADMIN')")
    public ResponseEntity<Map<String, String>> uploadLogo(@PathVariable String id,
            @RequestParam("file") MultipartFile file) throws IOException {
        String url = restaurantService.uploadLogo(id, file, uploadDir);
        return ResponseEntity.ok(Map.of("imageUrl", url));
    }

    @DeleteMapping("/{id}")
    @PreAuthorize("hasRole('SUPER_ADMIN')")
    public ResponseEntity<Void> deleteRestaurant(@PathVariable String id) {
        restaurantService.deleteRestaurant(id);
        return ResponseEntity.ok().build();
    }
}
