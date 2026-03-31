package com.restaurant.api.controller;

import com.restaurant.api.model.entity.Category;
import com.restaurant.api.repository.CategoryRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.Map;
import java.util.stream.Collectors;

@RestController
@RequestMapping("/api/restaurants/{restaurantId}/categories")
@RequiredArgsConstructor
public class CategoryController {

    private final CategoryRepository categoryRepository;

    @GetMapping
    public ResponseEntity<List<String>> getCategories(@PathVariable String restaurantId) {
        List<String> cats = categoryRepository.findByRestaurantIdOrderByNameAsc(restaurantId)
                .stream().map(Category::getName).collect(Collectors.toList());
        return ResponseEntity.ok(cats);
    }

    @PostMapping
    @PreAuthorize("hasRole('ADMIN')")
    public ResponseEntity<?> addCategory(@PathVariable String restaurantId,
            @RequestBody Map<String, String> body) {
        String name = body.get("name");
        if (categoryRepository.findByRestaurantIdOrderByNameAsc(restaurantId).stream()
                .anyMatch(c -> c.getName().equalsIgnoreCase(name))) {
            return ResponseEntity.badRequest().body(Map.of("error", "Category already exists"));
        }
        Category category = Category.builder()
                .restaurantId(restaurantId)
                .name(name)
                .build();
        return ResponseEntity.ok(categoryRepository.save(category));
    }

    @DeleteMapping("/{name}")
    @PreAuthorize("hasRole('ADMIN')")
    @Transactional
    public ResponseEntity<Map<String, String>> deleteCategory(@PathVariable String restaurantId,
            @PathVariable String name) {
        categoryRepository.deleteByRestaurantIdAndName(restaurantId, name);
        return ResponseEntity.ok(Map.of("message", "Category deleted"));
    }
}
