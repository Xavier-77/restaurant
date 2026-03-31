package com.restaurant.api.repository;

import com.restaurant.api.model.entity.Order;
import org.springframework.data.jpa.repository.JpaRepository;
import java.util.List;

public interface OrderRepository extends JpaRepository<Order, String> {
    List<Order> findByRestaurantIdOrderByCreatedAtDesc(String restaurantId);

    List<Order> findByRestaurantIdAndOrderStatusOrderByCreatedAtDesc(String restaurantId, String status);

    List<Order> findByUserIdOrderByCreatedAtDesc(String userId);
}
