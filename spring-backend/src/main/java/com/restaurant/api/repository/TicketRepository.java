package com.restaurant.api.repository;

import com.restaurant.api.model.entity.Ticket;
import org.springframework.data.jpa.repository.JpaRepository;
import java.util.List;

public interface TicketRepository extends JpaRepository<Ticket, String> {
    List<Ticket> findByRestaurantIdOrderByGeneratedAtDesc(String restaurantId);

    List<Ticket> findByOrderId(String orderId);
}
