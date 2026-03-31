package com.restaurant.api.model.entity;

import jakarta.persistence.*;
import lombok.*;
import java.time.LocalDateTime;

@Entity
@Table(name = "cash_registers")
@Data
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class CashRegister {

    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    private String id;

    @Column(name = "restaurant_id", nullable = false)
    private String restaurantId;

    @Column(name = "opening_date", nullable = false)
    private LocalDateTime openingDate;

    @Column(name = "closing_date")
    private LocalDateTime closingDate;

    @Column(name = "opening_balance", nullable = false)
    private double openingBalance;

    @Column(name = "closing_balance")
    private Double closingBalance;

    @Builder.Default
    @Column(nullable = false)
    private String status = "OPEN"; // OPEN | CLOSED

    @Builder.Default
    @Column(name = "total_sales")
    private double totalSales = 0.0;

    @Builder.Default
    @Column(name = "total_expenses")
    private double totalExpenses = 0.0;

    @PrePersist
    protected void onCreate() {
        if (openingDate == null) {
            openingDate = LocalDateTime.now();
        }
    }
}
