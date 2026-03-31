package com.restaurant.api.service;

import com.restaurant.api.model.entity.RawMaterial;
import com.restaurant.api.model.entity.StockTransaction;
import com.restaurant.api.repository.RawMaterialRepository;
import com.restaurant.api.repository.StockTransactionRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;

@Service
@RequiredArgsConstructor
public class StockService {

    private final RawMaterialRepository rawMaterialRepository;
    private final StockTransactionRepository stockTransactionRepository;

    public List<RawMaterial> getRawMaterials(String restaurantId) {
        return rawMaterialRepository.findByRestaurantId(restaurantId);
    }

    public RawMaterial createRawMaterial(RawMaterial rawMaterial) {
        return rawMaterialRepository.save(rawMaterial);
    }

    @Transactional
    public void addTransaction(String materialId, double quantity, String type, String reason) {
        RawMaterial material = rawMaterialRepository.findById(materialId)
                .orElseThrow(() -> new IllegalArgumentException("Material not found"));

        if (type.equals("IN")) {
            material.setCurrentStock(material.getCurrentStock() + quantity);
        } else if (type.equals("OUT")) {
            if (material.getCurrentStock() < quantity) {
                throw new IllegalArgumentException("Insufficient stock for: " + material.getName());
            }
            material.setCurrentStock(material.getCurrentStock() - quantity);
        }

        rawMaterialRepository.save(material);

        StockTransaction transaction = StockTransaction.builder()
                .rawMaterialId(materialId)
                .type(type)
                .quantity(quantity)
                .reason(reason)
                .build();
        stockTransactionRepository.save(transaction);
    }

    public List<StockTransaction> getHistory(String materialId) {
        return stockTransactionRepository.findByRawMaterialIdOrderByCreatedAtDesc(materialId);
    }
}
