package com.restaurant.api.service;

import com.restaurant.api.model.dto.AuthDto;
import com.restaurant.api.model.entity.Referral;
import com.restaurant.api.model.entity.Restaurant;
import com.restaurant.api.model.entity.User;
import com.restaurant.api.repository.ReferralRepository;
import com.restaurant.api.repository.RestaurantRepository;
import com.restaurant.api.repository.UserRepository;
import com.restaurant.api.security.JwtUtil;
import lombok.RequiredArgsConstructor;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDateTime;

@Service
@RequiredArgsConstructor
public class AuthService {

    private final UserRepository userRepository;
    private final RestaurantRepository restaurantRepository;
    private final JwtUtil jwtUtil;
    private final PasswordEncoder passwordEncoder;
    private final ReferralRepository referralRepository;

    @Transactional
    public AuthDto.AuthResponse registerClient(AuthDto.RegisterRequest req) {
        if (userRepository.existsByEmail(req.getEmail())) {
            throw new IllegalArgumentException("Email already in use");
        }

        String referrerId = null;
        if (req.getReferralCode() != null && !req.getReferralCode().isEmpty()) {
            referrerId = userRepository.findByReferralCode(req.getReferralCode().toUpperCase())
                    .map(User::getId)
                    .orElse(null);
        }

        final String finalReferrerId = referrerId;

        User user = User.builder()
                .email(req.getEmail())
                .password(passwordEncoder.encode(req.getPassword()))
                .name(req.getName())
                .role("client")
                .referralCode(generateUniqueReferralCode())
                .referredBy(finalReferrerId)
                .rewardCredits(0.0)
                .build();
        user = userRepository.save(user);

        if (finalReferrerId != null) {
            Referral referral = Referral.builder()
                    .referrerId(finalReferrerId)
                    .referredId(user.getId())
                    .completed(false)
                    .build();
            referralRepository.save(referral);
        }

        String token = jwtUtil.generateToken(user.getEmail(), user.getRole(), user.getId());
        return new AuthDto.AuthResponse(token, user.getId(), user.getEmail(), user.getName(), user.getRole(), null,
                true, user.getReferralCode(), user.getRewardCredits());
    }

    @Transactional
    public AuthDto.AuthResponse registerAdmin(AuthDto.RegisterAdminRequest req) {
        if (userRepository.existsByEmail(req.getEmail())) {
            throw new IllegalArgumentException("Email already in use");
        }
        // Generate restaurant ID from name
        String slug = req.getRestaurantName().toLowerCase().replaceAll("[^a-z0-9]", "-");
        String restaurantId = slug + "-" + System.currentTimeMillis() % 10000;

        Restaurant restaurant = Restaurant.builder()
                .id(restaurantId)
                .name(req.getRestaurantName())
                .ownerId("temp") // updated after user save
                .isActive(true)
                .isOpen(true)
                .currency("FCFA")
                .email(req.getEmail())
                .build();

        User user = User.builder()
                .email(req.getEmail())
                .password(passwordEncoder.encode(req.getPassword()))
                .name(req.getName())
                .role("admin")
                .restaurantId(restaurantId)
                .referralCode(generateUniqueReferralCode())
                .build();

        user = userRepository.save(user);
        restaurant.setOwnerId(user.getId());
        restaurantRepository.save(restaurant);

        String token = jwtUtil.generateToken(user.getEmail(), user.getRole(), user.getId());
        return new AuthDto.AuthResponse(token, user.getId(), user.getEmail(), user.getName(), user.getRole(),
                restaurantId, true, user.getReferralCode(), user.getRewardCredits());
    }

    public AuthDto.AuthResponse login(AuthDto.LoginRequest req) {
        User user = userRepository.findByEmail(req.getEmail())
                .orElseThrow(() -> new IllegalArgumentException("Invalid email or password"));

        if (!passwordEncoder.matches(req.getPassword(), user.getPassword())) {
            throw new IllegalArgumentException("Invalid email or password");
        }
        String token = jwtUtil.generateToken(user.getEmail(), user.getRole(), user.getId());

        boolean isRestaurantActive = true;
        if (user.getRestaurantId() != null) {
            isRestaurantActive = restaurantRepository.findById(user.getRestaurantId())
                    .map(Restaurant::isActive)
                    .orElse(true);
        }

        // Ensure legacy users get a referral code
        if (user.getReferralCode() == null) {
            user.setReferralCode(generateUniqueReferralCode());
            user = userRepository.save(user);
        }
        
        // Ensure rewardCredits is not null
        if (user.getRewardCredits() == null) {
            user.setRewardCredits(0.0);
            user = userRepository.save(user);
        }

        return new AuthDto.AuthResponse(token, user.getId(), user.getEmail(), user.getName(), user.getRole(),
                user.getRestaurantId(), isRestaurantActive, user.getReferralCode(), user.getRewardCredits());
    }

    public AuthDto.AuthResponse loginAsGuest() {
        String guestId = "guest-" + System.currentTimeMillis();
        String token = jwtUtil.generateToken(guestId, "guest", guestId);
        return new AuthDto.AuthResponse(token, guestId, guestId, "Invité", "guest", null, true, null, 0.0);
    }

    private String generateUniqueReferralCode() {
        String code;
        do {
            code = java.util.UUID.randomUUID().toString().substring(0, 8).toUpperCase();
        } while (userRepository.existsByReferralCode(code));
        return code;
    }
}
