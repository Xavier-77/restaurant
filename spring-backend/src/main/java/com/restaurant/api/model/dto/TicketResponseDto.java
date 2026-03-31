package com.restaurant.api.model.dto;

import lombok.Builder;
import lombok.Data;
import java.time.LocalDateTime;
import java.util.List;

@Data
@Builder
public class TicketResponseDto {
    private String id;
    private String orderId;
    private String ticketCode; // Mapped from ticketNumber for frontend
    private String status;
    private double totalAmount;
    private LocalDateTime generatedAt;
    private List<OrderItemDto> items;
    private String paymentNumber;
    private String arrivalTime;
    private String location;
    private LocalDateTime locationExpiry;

    @Data
    @Builder
    public static class OrderItemDto {
        private String name;
        private int quantity;
    }
}
