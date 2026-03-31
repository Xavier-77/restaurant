package com.restaurant.api.repository;

import com.restaurant.api.model.entity.Restaurant;
import org.springframework.data.jpa.repository.JpaRepository;
import java.util.List;

public interface RestaurantRepository extends JpaRepository<Restaurant, String> {
    List<Restaurant> findByIsActiveTrue();

    List<Restaurant> findByOwnerId(String ownerId);
}
