package com.restaurant.api.model.entity;

import jakarta.persistence.*;
import lombok.*;
import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.List;

@Entity
@Table(name = "promotions")
@Data
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class Promotion {

    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    private String id;

    @Column(name = "restaurant_id", nullable = false)
    private String restaurantId;

    @Column(nullable = false)
    private String title;

    @Column(columnDefinition = "TEXT")
    private String description;

    @Column(name = "discount_value", nullable = false)
    private double discountValue;

    @Builder.Default
    @Column(name = "discount_type")
    private String discountType = "percentage"; // percentage | fixed

    @Builder.Default
    @Column(name = "min_order_amount")
    private double minOrderAmount = 0;

    @Column(name = "start_date", nullable = false)
    private LocalDateTime startDate;

    @Column(name = "end_date", nullable = false)
    private LocalDateTime endDate;

    @Builder.Default
    @Column(name = "is_active")
    @com.fasterxml.jackson.annotation.JsonProperty("isActive")
    private boolean isActive = true;

    @Builder.Default
    @Column(name = "is_birthday_promo")
    @com.fasterxml.jackson.annotation.JsonProperty("isBirthdayPromo")
    private boolean isBirthdayPromo = false;

    @ElementCollection
    @CollectionTable(name = "promotion_target_items", joinColumns = @JoinColumn(name = "promotion_id"))
    @Column(name = "menu_item_id")
    @Builder.Default
    private List<String> targetItems = new ArrayList<>();
}
