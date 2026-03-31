package com.restaurant.api.controller;

import com.restaurant.api.model.entity.User;
import com.restaurant.api.repository.OrderRepository;
import com.restaurant.api.repository.ReferralRepository;
import com.restaurant.api.repository.RestaurantRepository;
import com.restaurant.api.repository.UserRepository;
import com.restaurant.api.model.entity.Restaurant;
import lombok.RequiredArgsConstructor;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.util.HashMap;
import java.util.List;
import java.util.Map;

@RestController
@RequestMapping("/api/referral")
@RequiredArgsConstructor
public class ReferralController {

    private final UserRepository userRepository;
    private final ReferralRepository referralRepository;
    private final RestaurantRepository restaurantRepository;

    @GetMapping("/stats")
    public ResponseEntity<Map<String, Object>> getReferralStats(@AuthenticationPrincipal String email) {
        User user = userRepository.findByEmail(email)
                .orElseThrow(() -> new IllegalArgumentException("User not found"));

        List<com.restaurant.api.model.entity.Referral> referrals = referralRepository.findByReferrerId(user.getId());
        
        long totalInvited = referrals.stream().filter(com.restaurant.api.model.entity.Referral::isCompleted).count();

        // Group progress by restaurant
        Map<String, Map<String, Object>> progress = new HashMap<>();
        referrals.stream()
                .filter(com.restaurant.api.model.entity.Referral::isCompleted)
                .forEach(r -> {
                    String restId = r.getRestaurantId();
                    progress.putIfAbsent(restId, new HashMap<>());
                    Map<String, Object> stat = progress.get(restId);
                    stat.putIfAbsent("count", 0);
                    stat.put("count", (int)stat.get("count") + 1);
                    
                    // Add restaurant name
                    if (!stat.containsKey("name")) {
                        String name = restaurantRepository.findById(restId)
                                .map(Restaurant::getName)
                                .orElse("Restaurant inconnu");
                        stat.put("name", name);
                    }
                });

        Map<String, Object> stats = new HashMap<>();
        stats.put("referralCode", user.getReferralCode());
        stats.put("invitedCount", totalInvited);
        stats.put("rewardCredits", user.getRewardCredits());
        stats.put("restaurantProgress", progress.values());
        
        return ResponseEntity.ok(stats);
    }
}
