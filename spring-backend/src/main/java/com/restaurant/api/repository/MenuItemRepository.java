package com.restaurant.api.repository;

import com.restaurant.api.model.entity.MenuItem;
import org.springframework.data.jpa.repository.JpaRepository;
import java.util.List;

public interface MenuItemRepository extends JpaRepository<MenuItem, String> {
    List<MenuItem> findByRestaurantId(String restaurantId);

    List<MenuItem> findByRestaurantIdAndAvailableTrue(String restaurantId);

    void deleteByIdAndRestaurantId(String id, String restaurantId);
}
