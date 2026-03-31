package com.restaurant.api.model.entity;

import jakarta.persistence.*;
import lombok.*;
import java.time.LocalDateTime;

@Entity
@Table(name = "restaurants")
@Data
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class Restaurant {

    @Id
    private String id;

    @Column(nullable = false)
    private String name;

    @Column(name = "owner_id", nullable = false)
    private String ownerId;

    @Builder.Default
    @Column(name = "is_active")
    @com.fasterxml.jackson.annotation.JsonProperty("isActive")
    private boolean isActive = true;

    @Builder.Default
    @Column(name = "is_open")
    @com.fasterxml.jackson.annotation.JsonProperty("isOpen")
    private boolean isOpen = true;

    @Builder.Default
    private String currency = "FCFA";
    private String address;
    private String phone;
    private String email;
    private String description;

    @Column(name = "logo_url")
    private String logoUrl;

    @Column(name = "whatsapp_number")
    private String whatsappNumber;

    @Builder.Default
    @Column(name = "prep_time")
    private Double prepTime = 25.0;

    @Builder.Default
    @Column(name = "daily_revenue_goal")
    private Double dailyRevenueGoal = 100000.0;

    private Double latitude;
    private Double longitude;

    @Column(name = "subscription_end_date")
    private LocalDateTime subscriptionEndDate;

    @Column(name = "subscription_months")
    private Integer subscriptionMonths;

    @Column(name = "created_at")
    private LocalDateTime createdAt;

    @PrePersist
    protected void onCreate() {
        createdAt = LocalDateTime.now();
    }
}
