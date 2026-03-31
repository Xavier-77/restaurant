package com.restaurant.api.model.entity;

import jakarta.persistence.*;
import lombok.*;

@Entity
@Table(name = "menu_items")
@Data
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class MenuItem {

    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    private String id;

    @Column(name = "restaurant_id", nullable = false)
    private String restaurantId;

    @Column(nullable = false)
    private String name;

    @Column(columnDefinition = "TEXT")
    private String description;

    @Column(nullable = false)
    private double price;

    private String category;

    @Column(name = "image_url")
    private String imageUrl;

    @Builder.Default
    private boolean available = true;

    @Builder.Default
    @Column(name = "stock_quantity")
    private int stockQuantity = 0;

    @Builder.Default
    @Column(name = "low_stock_threshold")
    private int lowStockThreshold = 5;

    @Builder.Default
    @Column(name = "track_stock")
    private boolean trackStock = false;
}
