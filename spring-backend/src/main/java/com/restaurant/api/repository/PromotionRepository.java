package com.restaurant.api.repository;

import com.restaurant.api.model.entity.Promotion;
import org.springframework.data.jpa.repository.JpaRepository;
import java.time.LocalDateTime;
import java.util.List;

public interface PromotionRepository extends JpaRepository<Promotion, String> {
    List<Promotion> findByRestaurantIdOrderByStartDateDesc(String restaurantId);

    List<Promotion> findByRestaurantIdAndIsActiveTrueAndEndDateAfter(String restaurantId, LocalDateTime now);
    
    List<Promotion> findByIsActiveTrueAndEndDateAfter(LocalDateTime now);
}
