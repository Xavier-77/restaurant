package com.restaurant.api.repository;

import com.restaurant.api.model.entity.CashTransaction;
import org.springframework.data.jpa.repository.JpaRepository;
import java.util.List;

public interface CashTransactionRepository extends JpaRepository<CashTransaction, String> {
    List<CashTransaction> findByCashRegisterIdOrderByCreatedAtDesc(String cashRegisterId);
}
