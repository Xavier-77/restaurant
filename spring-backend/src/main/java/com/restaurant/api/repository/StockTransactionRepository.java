package com.restaurant.api.repository;

import com.restaurant.api.model.entity.StockTransaction;
import org.springframework.data.jpa.repository.JpaRepository;
import java.util.List;

public interface StockTransactionRepository extends JpaRepository<StockTransaction, String> {
    List<StockTransaction> findByRawMaterialIdOrderByCreatedAtDesc(String rawMaterialId);
}
