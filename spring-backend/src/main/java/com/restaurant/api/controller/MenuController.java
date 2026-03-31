package com.restaurant.api.controller;

import com.restaurant.api.model.entity.MenuItem;
import com.restaurant.api.service.MenuService;
import lombok.RequiredArgsConstructor;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.multipart.MultipartFile;

import java.io.IOException;
import java.util.List;
import java.util.Map;

@RestController
@RequestMapping("/api/restaurants/{restaurantId}/menu")
@RequiredArgsConstructor
public class MenuController {

    private final MenuService menuService;

    @Value("${app.upload.dir}")
    private String uploadDir;

    @GetMapping
    public ResponseEntity<List<MenuItem>> getMenu(@PathVariable String restaurantId,
            @RequestParam(defaultValue = "false") boolean onlyAvailable) {
        if (onlyAvailable) {
            return ResponseEntity.ok(menuService.getAvailableMenu(restaurantId));
        }
        return ResponseEntity.ok(menuService.getMenu(restaurantId));
    }

    @PostMapping
    @PreAuthorize("hasRole('ADMIN')")
    public ResponseEntity<MenuItem> addItem(@PathVariable String restaurantId,
            @RequestBody MenuItem item) {
        return ResponseEntity.ok(menuService.addItem(restaurantId, item));
    }

    @PutMapping("/{itemId}")
    @PreAuthorize("hasRole('ADMIN')")
    public ResponseEntity<MenuItem> updateItem(@PathVariable String restaurantId,
            @PathVariable String itemId,
            @RequestBody MenuItem item) {
        return ResponseEntity.ok(menuService.updateItem(restaurantId, itemId, item));
    }

    @DeleteMapping("/{itemId}")
    @PreAuthorize("hasRole('ADMIN')")
    public ResponseEntity<Map<String, String>> deleteItem(@PathVariable String restaurantId,
            @PathVariable String itemId) {
        menuService.deleteItem(restaurantId, itemId);
        return ResponseEntity.ok(Map.of("message", "Item deleted"));
    }

    @PostMapping("/{itemId}/image")
    @PreAuthorize("hasRole('ADMIN')")
    public ResponseEntity<Map<String, String>> uploadImage(@PathVariable String restaurantId,
            @PathVariable String itemId,
            @RequestParam("file") MultipartFile file) throws IOException {
        String url = menuService.uploadImage(restaurantId, itemId, file, uploadDir);
        return ResponseEntity.ok(Map.of("imageUrl", url));
    }
}
