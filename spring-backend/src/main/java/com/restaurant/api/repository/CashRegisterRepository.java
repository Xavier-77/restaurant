package com.restaurant.api.repository;

import com.restaurant.api.model.entity.CashRegister;
import org.springframework.data.jpa.repository.JpaRepository;
import java.util.Optional;
import java.util.List;

public interface CashRegisterRepository extends JpaRepository<CashRegister, String> {
    Optional<CashRegister> findFirstByRestaurantIdAndStatusOrderByOpeningDateDesc(String restaurantId, String status);
    List<CashRegister> findByRestaurantIdOrderByOpeningDateDesc(String restaurantId);
}
