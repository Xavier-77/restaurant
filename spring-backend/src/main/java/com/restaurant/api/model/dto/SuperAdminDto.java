package com.restaurant.api.model.dto;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

public class SuperAdminDto {

    @Data
    public static class CreateRestaurantRequest {
        private String name;
        private String address;
        private String adminEmail;
        private String adminName;
        private String adminPassword;
    }

    @Data
    public static class UpdateStatusRequest {
        private boolean active;
    }

    @Data
    public static class UpdateSubscriptionRequest {
        private int months;
    }

    @Data
    @Builder
    @NoArgsConstructor
    @AllArgsConstructor
    public static class AdminDetailsResponse {
        private String id;
        private String email;
        private String name;
    }

    @Data
    @Builder
    @NoArgsConstructor
    @AllArgsConstructor
    public static class GlobalStatsResponse {
        private long totalRestaurants;
        private long activeRestaurants;
        private long inactiveRestaurants;
    }
}
