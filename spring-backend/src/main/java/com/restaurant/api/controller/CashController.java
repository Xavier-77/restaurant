package com.restaurant.api.controller;

import com.restaurant.api.model.entity.CashRegister;
import com.restaurant.api.model.entity.CashTransaction;
import com.restaurant.api.service.CashService;
import lombok.RequiredArgsConstructor;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.Map;

@RestController
@RequestMapping("/api/cash")
@RequiredArgsConstructor
public class CashController {

    private final CashService cashService;

    @GetMapping("/status")
    public ResponseEntity<CashRegister> getStatus(@RequestParam String restaurantId) {
        return cashService.getOpenRegister(restaurantId)
                .map(ResponseEntity::ok)
                .orElse(ResponseEntity.noContent().build());
    }

    @PostMapping("/open")
    @PreAuthorize("hasRole('ADMIN')")
    public ResponseEntity<CashRegister> open(@RequestParam String restaurantId, @RequestBody Map<String, Double> req) {
        return ResponseEntity.ok(cashService.openRegister(restaurantId, req.get("openingBalance")));
    }

    @PostMapping("/close")
    @PreAuthorize("hasRole('ADMIN')")
    public ResponseEntity<CashRegister> close(@RequestParam String restaurantId, @RequestBody Map<String, Double> req) {
        return ResponseEntity.ok(cashService.closeRegister(restaurantId, req.get("closingBalance")));
    }

    @PostMapping("/transactions")
    @PreAuthorize("hasRole('ADMIN')")
    public ResponseEntity<Void> recordTransaction(@RequestParam String restaurantId, @RequestBody Map<String, Object> req) {
        double amount = ((Number) req.get("amount")).doubleValue();
        String type = (String) req.get("type");
        String description = (String) req.get("description");
        String category = (String) req.get("category");
        cashService.recordTransaction(restaurantId, amount, type, description, category);
        return ResponseEntity.ok().build();
    }

    @GetMapping("/history")
    public ResponseEntity<List<CashRegister>> getHistory(@RequestParam String restaurantId) {
        return ResponseEntity.ok(cashService.getHistory(restaurantId));
    }

    @GetMapping("/history/{registerId}/transactions")
    public ResponseEntity<List<CashTransaction>> getTransactions(@PathVariable String registerId) {
        return ResponseEntity.ok(cashService.getTransactions(registerId));
    }
}
