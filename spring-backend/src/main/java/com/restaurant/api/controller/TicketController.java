package com.restaurant.api.controller;

import com.restaurant.api.model.dto.TicketResponseDto;
import com.restaurant.api.model.entity.Order;
import com.restaurant.api.model.entity.Ticket;
import com.restaurant.api.repository.OrderRepository;
import com.restaurant.api.repository.TicketRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.stream.Collectors;

@RestController
@RequestMapping("/api/restaurants/{restaurantId}/tickets")
@RequiredArgsConstructor
public class TicketController {

    private final TicketRepository ticketRepository;
    private final OrderRepository orderRepository;

    @GetMapping
    public ResponseEntity<List<TicketResponseDto>> getTickets(@PathVariable String restaurantId) {
        List<Ticket> tickets = ticketRepository.findByRestaurantIdOrderByGeneratedAtDesc(restaurantId);
        List<TicketResponseDto> response = tickets.stream()
                .map(this::mapToResponseDto)
                .collect(Collectors.toList());
        return ResponseEntity.ok(response);
    }

    @GetMapping("/order/{orderId}")
    public ResponseEntity<List<TicketResponseDto>> getTicketsByOrder(@PathVariable String restaurantId,
            @PathVariable String orderId) {
        List<Ticket> tickets = ticketRepository.findByOrderId(orderId);
        List<TicketResponseDto> response = tickets.stream()
                .map(this::mapToResponseDto)
                .collect(Collectors.toList());
        return ResponseEntity.ok(response);
    }

    private TicketResponseDto mapToResponseDto(Ticket ticket) {
        Order order = orderRepository.findById(ticket.getOrderId()).orElse(null);

        TicketResponseDto.TicketResponseDtoBuilder builder = TicketResponseDto.builder()
                .id(ticket.getId())
                .orderId(ticket.getOrderId())
                .ticketCode(ticket.getTicketNumber())
                .status(ticket.getStatus())
                .totalAmount(ticket.getTotalAmount())
                .generatedAt(ticket.getGeneratedAt())
                .locationExpiry(ticket.getLocationExpiry());

        if (order != null) {
            builder.paymentNumber(order.getPaymentNumber())
                    .arrivalTime(order.getArrivalTime())
                    .location(order.getLocation())
                    .items(order.getItems().stream()
                            .map(item -> TicketResponseDto.OrderItemDto.builder()
                                    .name(item.getName())
                                    .quantity(item.getQuantity())
                                    .build())
                            .collect(Collectors.toList()));
        }

        return builder.build();
    }
}
