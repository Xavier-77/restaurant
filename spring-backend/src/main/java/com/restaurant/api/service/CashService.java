package com.restaurant.api.service;

import com.restaurant.api.model.entity.CashRegister;
import com.restaurant.api.model.entity.CashTransaction;
import com.restaurant.api.repository.CashRegisterRepository;
import com.restaurant.api.repository.CashTransactionRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDateTime;
import java.util.List;
import java.util.Optional;

@Service
@RequiredArgsConstructor
public class CashService {

    private final CashRegisterRepository cashRegisterRepository;
    private final CashTransactionRepository cashTransactionRepository;

    @Transactional
    public Optional<CashRegister> getOpenRegister(String restaurantId) {
        Optional<CashRegister> registerOpt = cashRegisterRepository.findFirstByRestaurantIdAndStatusOrderByOpeningDateDesc(restaurantId, "OPEN");
        registerOpt.ifPresent(this::syncRegisterTotals);
        return registerOpt;
    }

    public List<CashRegister> getHistory(String restaurantId) {
        return cashRegisterRepository.findByRestaurantIdOrderByOpeningDateDesc(restaurantId);
    }

    @Transactional
    public CashRegister openRegister(String restaurantId, double openingBalance) {
        if (getOpenRegister(restaurantId).isPresent()) {
            throw new IllegalStateException("A register is already open for this restaurant");
        }

        CashRegister register = CashRegister.builder()
                .restaurantId(restaurantId)
                .openingBalance(openingBalance)
                .openingDate(LocalDateTime.now())
                .status("OPEN")
                .build();
        return cashRegisterRepository.save(register);
    }

    @Transactional
    public CashRegister closeRegister(String restaurantId, double closingBalance) {
        CashRegister register = getOpenRegister(restaurantId)
                .orElseThrow(() -> new IllegalStateException("No open register found"));

        register.setClosingBalance(closingBalance);
        register.setClosingDate(LocalDateTime.now());
        register.setStatus("CLOSED");

        return cashRegisterRepository.save(register);
    }

    @Transactional
    public void recordTransaction(String restaurantId, double amount, String type, String description, String category) {
        CashRegister register = getOpenRegister(restaurantId)
                .orElseThrow(() -> new IllegalStateException("Open a register first to record transactions"));

        if ("INCOME".equals(type)) {
            register.setTotalSales(register.getTotalSales() + amount);
        } else if ("EXPENSE".equals(type)) {
            register.setTotalExpenses(register.getTotalExpenses() + amount);
        }

        cashRegisterRepository.save(register);

        CashTransaction transaction = CashTransaction.builder()
                .cashRegisterId(register.getId())
                .type(type)
                .amount(amount)
                .description(description)
                .category(category)
                .build();
        cashTransactionRepository.save(transaction);
    }

    @Transactional
    public void recordReversal(String restaurantId, double amount, String description, String category) {
        CashRegister register = getOpenRegister(restaurantId)
                .orElseThrow(() -> new IllegalStateException("Open a register first to record reversals"));

        // For a reversal, we decrement total sales instead of incrementing expenses
        register.setTotalSales(Math.max(0, register.getTotalSales() - amount));
        cashRegisterRepository.save(register);

        CashTransaction transaction = CashTransaction.builder()
                .cashRegisterId(register.getId())
                .type("REVERSAL")
                .amount(amount)
                .description(description)
                .category(category)
                .build();
        cashTransactionRepository.save(transaction);
    }

    @Transactional
    public void syncRegisterTotals(CashRegister register) {
        List<CashTransaction> transactions = cashTransactionRepository.findByCashRegisterIdOrderByCreatedAtDesc(register.getId());
        double sales = 0;
        double expenses = 0;
        boolean modified = false;

        for (CashTransaction t : transactions) {
            String type = t.getType();
            if ("INCOME".equals(type)) {
                sales += t.getAmount();
            } else if ("EXPENSE".equals(type)) {
                // Migrate legacy cancellation expenses to reversals
                if (t.getDescription() != null && t.getDescription().contains("Annulation Vente")) {
                    t.setType("REVERSAL");
                    cashTransactionRepository.save(t);
                    modified = true;
                    sales -= t.getAmount();
                } else {
                    expenses += t.getAmount();
                }
            } else if ("REVERSAL".equals(type)) {
                sales -= t.getAmount();
            }
        }

        // Only save if values changed significantly or types were migrated
        if (modified || Math.abs(register.getTotalSales() - sales) > 0.01 || Math.abs(register.getTotalExpenses() - expenses) > 0.01) {
            register.setTotalSales(Math.max(0, sales));
            register.setTotalExpenses(expenses);
            cashRegisterRepository.save(register);
        }
    }

    public List<CashTransaction> getTransactions(String registerId) {
        return cashTransactionRepository.findByCashRegisterIdOrderByCreatedAtDesc(registerId);
    }
}
