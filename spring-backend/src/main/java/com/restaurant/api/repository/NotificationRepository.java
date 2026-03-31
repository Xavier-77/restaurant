package com.restaurant.api.repository;

import com.restaurant.api.model.entity.Notification;
import org.springframework.data.jpa.repository.JpaRepository;
import java.util.List;

public interface NotificationRepository extends JpaRepository<Notification, String> {
    List<Notification> findByRestaurantIdAndUserIdIsNullOrderByTimestampDesc(String restaurantId, org.springframework.data.domain.Pageable pageable);

    long countByRestaurantIdAndUserIdIsNullAndIsReadFalse(String restaurantId);

    void deleteByRestaurantIdAndUserIdIsNullAndIsReadTrue(String restaurantId);

    void deleteByRestaurantIdAndId(String restaurantId, String id);

    List<Notification> findByRestaurantIdAndUserIdIsNullAndIsReadFalse(String restaurantId);

    List<Notification> findByUserIdOrderByTimestampDesc(String userId);
}
