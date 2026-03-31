package com.restaurant.api.model.dto;

import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;
import lombok.Data;

public class AuthDto {

    @Data
    public static class RegisterRequest {
        @NotBlank
        @Email
        private String email;
        @NotBlank
        @Size(min = 6)
        private String password;
        @NotBlank
        private String name;
        private String referralCode;
    }

    @Data
    public static class RegisterAdminRequest {
        @NotBlank
        @Email
        private String email;
        @NotBlank
        @Size(min = 6)
        private String password;
        @NotBlank
        private String name;
        @NotBlank
        private String restaurantName;
    }

    @Data
    public static class LoginRequest {
        @NotBlank
        @Email
        private String email;
        @NotBlank
        private String password;
    }

    @Data
    public static class AuthResponse {
        private String token;
        private String userId;
        private String email;
        private String name;
        private String role;
        private String restaurantId;
        private String referralCode;
        private Double rewardCredits;
        @com.fasterxml.jackson.annotation.JsonProperty("isRestaurantActive")
        private boolean isRestaurantActive;

        public AuthResponse(String token, String userId, String email,
                String name, String role, String restaurantId, boolean isRestaurantActive,
                String referralCode, Double rewardCredits) {
            this.token = token;
            this.userId = userId;
            this.email = email;
            this.name = name;
            this.role = role;
            this.restaurantId = restaurantId;
            this.isRestaurantActive = isRestaurantActive;
            this.referralCode = referralCode;
            this.rewardCredits = rewardCredits;
        }
    }
}
