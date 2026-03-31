package com.restaurant.api.repository;

import com.restaurant.api.model.entity.Referral;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.util.List;
import java.util.Optional;

@Repository
public interface ReferralRepository extends JpaRepository<Referral, Long> {
    List<Referral> findByReferrerId(String referrerId);
    List<Referral> findByReferrerIdAndRestaurantIdAndCompletedTrue(String referrerId, String restaurantId);
    Optional<Referral> findByReferredId(String referredId);
}
