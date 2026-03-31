package com.restaurant.api.config;

import com.restaurant.api.model.entity.Restaurant;
import com.restaurant.api.repository.RestaurantRepository;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.context.annotation.Configuration;
import org.springframework.scheduling.annotation.EnableScheduling;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDateTime;
import java.util.List;

@Configuration
@EnableScheduling
@RequiredArgsConstructor
@Slf4j
public class SubscriptionScheduler {

    private final RestaurantRepository restaurantRepository;

    @Scheduled(cron = "0 0 * * * *") // Every hour
    @Transactional
    public void checkSubscriptions() {
        log.info("Checking restaurant subscriptions...");
        LocalDateTime now = LocalDateTime.now();
        
        List<Restaurant> expired = restaurantRepository.findByIsActiveTrue().stream()
                .filter(r -> r.getSubscriptionEndDate() != null && r.getSubscriptionEndDate().isBefore(now))
                .toList();

        if (!expired.isEmpty()) {
            expired.forEach(r -> {
                r.setActive(false);
                log.info("Restaurant blocked due to expired subscription: {} (ID: {})", r.getName(), r.getId());
            });
            restaurantRepository.saveAll(expired);
            log.info("Blocked {} restaurants with expired subscriptions.", expired.size());
        }
    }
}
