package com.restaurant.api.repository;

import com.restaurant.api.model.entity.Category;
import org.springframework.data.jpa.repository.JpaRepository;
import java.util.List;
import java.util.Optional;

public interface CategoryRepository extends JpaRepository<Category, String> {
    List<Category> findByRestaurantIdOrderByNameAsc(String restaurantId);

    Optional<Category> findByRestaurantIdAndName(String restaurantId, String name);

    void deleteByRestaurantIdAndName(String restaurantId, String name);
}
