package com.restaurant.api.repository;

import com.restaurant.api.model.entity.RawMaterial;
import org.springframework.data.jpa.repository.JpaRepository;
import java.util.List;

public interface RawMaterialRepository extends JpaRepository<RawMaterial, String> {
    List<RawMaterial> findByRestaurantId(String restaurantId);
}
