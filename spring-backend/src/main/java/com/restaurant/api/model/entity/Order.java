package com.restaurant.api.model.entity;

import jakarta.persistence.*;
import lombok.*;
import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.List;

@Entity
@Table(name = "orders")
@Data
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class Order {

    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    private String id;

    @Column(name = "restaurant_id", nullable = false)
    private String restaurantId;

    @Column(name = "user_id")
    private String userId;

    @OneToMany(mappedBy = "order", cascade = CascadeType.ALL, orphanRemoval = true, fetch = FetchType.EAGER)
    @Builder.Default
    private List<OrderItem> items = new ArrayList<>();

    @Column(name = "total_amount", nullable = false)
    private double totalAmount;

    @Builder.Default
    @Column(name = "order_status", nullable = false)
    private String orderStatus = "pending"; // pending | preparing | ready | completed | cancelled

    @Builder.Default
    @Column(name = "payment_status")
    private String paymentStatus = "pending"; // pending | paid

    @Builder.Default
    @Column(name = "order_type")
    private String orderType = "dine_in"; // dine_in | delivery | takeaway

    private String location; // Delivery geolocation link

    @Column(name = "location_expiry")
    private LocalDateTime locationExpiry;

    @Column(name = "arrival_time")
    private String arrivalTime;

    @Column(name = "payment_number")
    private String paymentNumber;

    @Column(name = "customer_name")
    private String customerName;

    @Column(name = "customer_phone")
    private String customerPhone;

    @Builder.Default
    @Column(name = "is_cash_recorded")
    private Boolean isCashRecorded = false;
    
    @Column(name = "voice_note_url")
    private String voiceNoteUrl;

    @Column(name = "response_voice_note_url")
    private String responseVoiceNoteUrl;

    @Column(name = "created_at")
    private LocalDateTime createdAt;

    @PrePersist
    protected void onCreate() {
        createdAt = LocalDateTime.now();
    }
}
