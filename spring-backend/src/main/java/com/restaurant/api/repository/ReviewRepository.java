package com.restaurant.api.repository;

import com.restaurant.api.model.entity.Review;
import org.springframework.data.jpa.repository.JpaRepository;
import java.util.List;

public interface ReviewRepository extends JpaRepository<Review, String> {
    List<Review> findByRestaurantIdOrderByCreatedAtDesc(String restaurantId);

    java.util.Optional<Review> findByOrderId(String orderId);
}
