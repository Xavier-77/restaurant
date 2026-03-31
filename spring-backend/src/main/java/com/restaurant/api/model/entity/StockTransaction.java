package com.restaurant.api.model.entity;

import jakarta.persistence.*;
import lombok.*;
import java.time.LocalDateTime;

@Entity
@Table(name = "stock_transactions")
@Data
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class StockTransaction {

    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    private String id;

    @Column(name = "raw_material_id", nullable = false)
    private String rawMaterialId;

    @Column(nullable = false)
    private String type; // IN | OUT

    @Column(nullable = false)
    private double quantity;

    private String reason; // Purchase, Usage, Loss, Correction

    @Column(name = "created_at")
    private LocalDateTime createdAt;

    @PrePersist
    protected void onCreate() {
        createdAt = LocalDateTime.now();
    }
}
