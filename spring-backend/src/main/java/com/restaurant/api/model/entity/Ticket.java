package com.restaurant.api.model.entity;

import jakarta.persistence.*;
import lombok.*;
import java.time.LocalDateTime;

@Entity
@Table(name = "tickets")
@Data
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class Ticket {

    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    private String id;

    @Column(name = "order_id", nullable = false)
    private String orderId;

    @Column(name = "restaurant_id", nullable = false)
    private String restaurantId;

    @Column(name = "user_id")
    private String userId;

    @Builder.Default
    private String status = "active"; // active | used | cancelled

    @Column(name = "ticket_number")
    private String ticketNumber;

    @Column(name = "total_amount")
    private double totalAmount;

    @Column(name = "location_expiry")
    private LocalDateTime locationExpiry;

    @Column(name = "generated_at")
    private LocalDateTime generatedAt;

    @PrePersist
    protected void onCreate() {
        generatedAt = LocalDateTime.now();
    }
}
