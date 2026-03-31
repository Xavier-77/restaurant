package com.restaurant.api.model.entity;

import jakarta.persistence.*;
import lombok.*;

@Entity
@Table(name = "raw_materials")
@Data
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class RawMaterial {

    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    private String id;

    @Column(name = "restaurant_id", nullable = false)
    private String restaurantId;

    @Column(nullable = false)
    private String name;

    private String unit; // KG, LITER, UNIT, etc.

    @Builder.Default
    @Column(name = "current_stock")
    private double currentStock = 0.0;

    @Builder.Default
    @Column(name = "low_stock_threshold")
    private double lowStockThreshold = 5.0;
}
