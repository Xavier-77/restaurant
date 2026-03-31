package com.restaurant.api.config;

import com.restaurant.api.model.entity.Restaurant;
import com.restaurant.api.model.entity.User;
import com.restaurant.api.repository.RestaurantRepository;
import com.restaurant.api.repository.UserRepository;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.boot.CommandLineRunner;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Component;

@Component
@RequiredArgsConstructor
@Slf4j
public class DataInitializer implements CommandLineRunner {

    private final UserRepository userRepository;
    private final RestaurantRepository restaurantRepository;
    private final PasswordEncoder passwordEncoder;

    @Override
    public void run(String... args) throws Exception {
        if (userRepository.count() == 0) {
            log.info("Seeding default data...");

            // --- Super Admin ---
            User superAdmin = User.builder()
                    .email("superadmin@resto.com")
                    .password(passwordEncoder.encode("superadmin123"))
                    .name("Super Administrateur")
                    .role("super_admin")
                    .build();
            userRepository.save(superAdmin);
            log.info("Default super_admin created: superadmin@resto.com / superadmin123");

            // --- Restaurant and Admin ---
            String restaurantId = "mon-restaurant-" + System.currentTimeMillis() % 10000;

            User admin = User.builder()
                    .email("admin@resto.com")
                    .password(passwordEncoder.encode("admin123"))
                    .name("Administrateur")
                    .role("admin")
                    .restaurantId(restaurantId)
                    .build();

            admin = userRepository.save(admin);

            Restaurant restaurant = Restaurant.builder()
                    .id(restaurantId)
                    .name("Mon Restaurant")
                    .ownerId(admin.getId())
                    .email("admin@resto.com")
                    .isActive(true)
                    .isOpen(true)
                    .currency("FCFA")
                    .build();

            restaurantRepository.save(restaurant);

            log.info("Default admin created: admin@resto.com / admin123");
            log.info("Default restaurant created: Mon Restaurant");
        }
    }
}
