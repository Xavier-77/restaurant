package com.restaurant.api.service;

import com.restaurant.api.model.entity.MenuItem;
import com.restaurant.api.repository.MenuItemRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.multipart.MultipartFile;

import java.io.IOException;
import java.nio.file.*;
import java.util.List;
import java.util.UUID;

@Service
@RequiredArgsConstructor
public class MenuService {

    private final MenuItemRepository menuItemRepository;

    public List<MenuItem> getMenu(String restaurantId) {
        return menuItemRepository.findByRestaurantId(restaurantId);
    }

    public List<MenuItem> getAvailableMenu(String restaurantId) {
        return menuItemRepository.findByRestaurantIdAndAvailableTrue(restaurantId);
    }

    @Transactional
    public MenuItem addItem(String restaurantId, MenuItem item) {
        item.setRestaurantId(restaurantId);
        return menuItemRepository.save(item);
    }

    @Transactional
    public MenuItem updateItem(String restaurantId, String itemId, MenuItem updatedItem) {
        MenuItem existing = menuItemRepository.findById(itemId)
                .filter(m -> m.getRestaurantId().equals(restaurantId))
                .orElseThrow(() -> new IllegalArgumentException("Menu item not found"));

        existing.setName(updatedItem.getName());
        existing.setDescription(updatedItem.getDescription());
        existing.setPrice(updatedItem.getPrice());
        existing.setCategory(updatedItem.getCategory());
        existing.setAvailable(updatedItem.isAvailable());
        existing.setStockQuantity(updatedItem.getStockQuantity());
        existing.setLowStockThreshold(updatedItem.getLowStockThreshold());
        existing.setTrackStock(updatedItem.isTrackStock());
        if (updatedItem.getImageUrl() != null) {
            existing.setImageUrl(updatedItem.getImageUrl());
        }
        return menuItemRepository.save(existing);
    }

    @Transactional
    public void deleteItem(String restaurantId, String itemId) {
        menuItemRepository.deleteByIdAndRestaurantId(itemId, restaurantId);
    }

    public String uploadImage(String restaurantId, String itemId, MultipartFile file, String uploadDir)
            throws IOException {
        String ext = getExtension(file.getOriginalFilename());
        String filename = "menu_" + itemId + "_" + UUID.randomUUID() + ext;
        Path dir = Paths.get(uploadDir, "restaurants", restaurantId, "menu");
        Files.createDirectories(dir);
        Files.copy(file.getInputStream(), dir.resolve(filename), StandardCopyOption.REPLACE_EXISTING);
        return "/uploads/restaurants/" + restaurantId + "/menu/" + filename;
    }

    private String getExtension(String filename) {
        if (filename == null || !filename.contains("."))
            return ".jpg";
        return filename.substring(filename.lastIndexOf('.'));
    }
}
