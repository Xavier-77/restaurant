package com.restaurant.api.controller;

import com.restaurant.api.model.entity.RawMaterial;
import com.restaurant.api.model.entity.StockTransaction;
import com.restaurant.api.service.StockService;
import lombok.RequiredArgsConstructor;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.Map;

@RestController
@RequestMapping("/api/stock")
@RequiredArgsConstructor
public class StockController {

    private final StockService stockService;

    @GetMapping
    public ResponseEntity<List<RawMaterial>> getStock(@RequestParam String restaurantId) {
        return ResponseEntity.ok(stockService.getRawMaterials(restaurantId));
    }

    @PostMapping
    @PreAuthorize("hasRole('ADMIN')")
    public ResponseEntity<RawMaterial> createMaterial(@RequestBody RawMaterial material) {
        return ResponseEntity.ok(stockService.createRawMaterial(material));
    }

    @PostMapping("/{id}/transaction")
    @PreAuthorize("hasRole('ADMIN')")
    public ResponseEntity<Void> addTransaction(@PathVariable String id, @RequestBody Map<String, Object> req) {
        double quantity = ((Number) req.get("quantity")).doubleValue();
        String type = (String) req.get("type");
        String reason = (String) req.get("reason");
        stockService.addTransaction(id, quantity, type, reason);
        return ResponseEntity.ok().build();
    }

    @GetMapping("/{id}/history")
    public ResponseEntity<List<StockTransaction>> getHistory(@PathVariable String id) {
        return ResponseEntity.ok(stockService.getHistory(id));
    }
}
