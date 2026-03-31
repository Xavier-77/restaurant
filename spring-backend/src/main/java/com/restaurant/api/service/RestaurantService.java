package com.restaurant.api.service;

import com.restaurant.api.model.entity.Restaurant;
import com.restaurant.api.repository.RestaurantRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.web.multipart.MultipartFile;

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.Paths;
import java.nio.file.StandardCopyOption;
import java.util.UUID;

import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.transaction.annotation.Transactional;

@Service
@RequiredArgsConstructor
public class RestaurantService {

    private final RestaurantRepository restaurantRepository;
    private final JdbcTemplate jdbcTemplate;

    @Transactional
    public void deleteRestaurant(String id) {
        String[] tables = {
            "cash_transactions", "cash_registers", "order_items", "orders", "promotion_target_items", "promotions", "menu_items", "categories",
            "stock_transactions", "raw_materials", "reviews", "notifications", "referrals", "tickets"
        };
        for (String table : tables) {
            if (table.equals("order_items")) {
                jdbcTemplate.update("DELETE FROM order_items WHERE order_id IN (SELECT id FROM orders WHERE restaurant_id = ?)", id);
            } else if (table.equals("cash_transactions")) {
                jdbcTemplate.update("DELETE FROM cash_transactions WHERE cash_register_id IN (SELECT id FROM cash_registers WHERE restaurant_id = ?)", id);
            } else if (table.equals("stock_transactions")) {
                jdbcTemplate.update("DELETE FROM stock_transactions WHERE raw_material_id IN (SELECT id FROM raw_materials WHERE restaurant_id = ?)", id);
            } else if (table.equals("promotion_target_items")) {
                jdbcTemplate.update("DELETE FROM promotion_target_items WHERE promotion_id IN (SELECT id FROM promotions WHERE restaurant_id = ?)", id);
            } else {
                jdbcTemplate.update("DELETE FROM " + table + " WHERE restaurant_id = ?", id);
            }
        }
        try {
            jdbcTemplate.update("DELETE FROM users WHERE restaurant_id = ?", id);
        } catch (Exception e) {}

        restaurantRepository.deleteById(id);
    }

    public String uploadLogo(String restaurantId, MultipartFile file, String uploadDir) throws IOException {
        Restaurant restaurant = restaurantRepository.findById(restaurantId)
                .orElseThrow(() -> new IllegalArgumentException("Restaurant not found"));

        String ext = getExtension(file.getOriginalFilename());
        String filename = "logo_" + UUID.randomUUID() + ext;
        Path dir = Paths.get(uploadDir, "restaurants", restaurantId);
        Files.createDirectories(dir);
        Files.copy(file.getInputStream(), dir.resolve(filename), StandardCopyOption.REPLACE_EXISTING);

        String url = "/uploads/restaurants/" + restaurantId + "/" + filename;
        restaurant.setLogoUrl(url);
        restaurantRepository.save(restaurant);

        return url;
    }

    private String getExtension(String filename) {
        if (filename == null)
            return ".jpg";
        int lastDot = filename.lastIndexOf('.');
        return (lastDot == -1) ? ".jpg" : filename.substring(lastDot);
    }
}
