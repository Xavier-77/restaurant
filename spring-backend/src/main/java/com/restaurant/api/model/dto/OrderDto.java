package com.restaurant.api.model.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import lombok.Data;
import java.util.List;

public class OrderDto {

    @Data
    public static class OrderItemRequest {
        @NotBlank
        private String menuItemId;
        @NotBlank
        private String name;
        @NotNull
        private Integer quantity;
        @NotNull
        private Double price;
    }

    @Data
    public static class CreateOrderRequest {
        @NotNull
        private List<OrderItemRequest> items;
        @NotNull
        private Double totalAmount;
        private String orderType = "dine_in";
        private String location;
        private String arrivalTime;
        private String paymentNumber;
        private String paymentStatus = "pending";
        private String customerName;
        private String customerPhone;
        private String voiceNoteUrl;
        private String responseVoiceNoteUrl;
    }

    @Data
    public static class UpdateStatusRequest {
        @NotBlank
        private String status;
    }

    @Data
    public static class UpdatePaymentStatusRequest {
        @NotBlank
        private String paymentStatus;
    }
}
