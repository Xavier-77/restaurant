package com.restaurant.api.service;

import com.restaurant.api.model.dto.OrderDto;
import com.restaurant.api.model.entity.*;
import com.restaurant.api.repository.*;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDateTime;
import java.io.IOException;
import java.nio.file.*;
import java.util.List;
import java.util.UUID;
import java.util.stream.Collectors;
import org.springframework.web.multipart.MultipartFile;

@Service
@RequiredArgsConstructor
public class OrderService {

    private final OrderRepository orderRepository;
    private final OrderItemRepository orderItemRepository;
    private final MenuItemRepository menuItemRepository;
    private final TicketRepository ticketRepository;
    private final NotificationRepository notificationRepository;
    private final SseService sseService;
    private final CashService cashService;
    private final UserRepository userRepository;
    private final ReferralRepository referralRepository;

    public List<Order> getOrders(String restaurantId) {
        return orderRepository.findByRestaurantIdOrderByCreatedAtDesc(restaurantId);
    }

    public Order getOrder(String restaurantId, String orderId) {
        return orderRepository.findById(orderId)
                .filter(o -> o.getRestaurantId().equals(restaurantId))
                .orElseThrow(() -> new IllegalArgumentException("Order not found"));
    }

    @Transactional
    public Order createOrder(String restaurantId, String userId, OrderDto.CreateOrderRequest req) {
        Order order = Order.builder()
                .restaurantId(restaurantId)
                .userId(userId)
                .totalAmount(req.getTotalAmount())
                .orderStatus("pending")
                .paymentStatus(req.getPaymentStatus())
                .orderType(req.getOrderType())
                .location(req.getLocation())
                .arrivalTime(req.getArrivalTime())
                .paymentNumber(req.getPaymentNumber())
                .customerName(req.getCustomerName())
                .customerPhone(req.getCustomerPhone())
                .voiceNoteUrl(req.getVoiceNoteUrl())
                .build();

        order = orderRepository.save(order);

        // Save order items
        final Order savedOrder = order;
        List<OrderItem> items = req.getItems().stream().map(itemReq -> OrderItem.builder()
                .order(savedOrder)
                .menuItemId(itemReq.getMenuItemId())
                .name(itemReq.getName())
                .quantity(itemReq.getQuantity())
                .price(itemReq.getPrice())
                .build()).collect(Collectors.toList());
        orderItemRepository.saveAll(items);
        order.setItems(items);

        // Deduct stock
        deductStock(req.getItems());

        // Create ticket
        createTicket(savedOrder, restaurantId, userId);

        // Create notification
        String orderIdAbbr = savedOrder.getId() != null && savedOrder.getId().length() >= 5
                ? savedOrder.getId().substring(0, 5).toUpperCase()
                : "PEND";
        createNotification(savedOrder, restaurantId, "newOrder", "Nouvelle commande",
                "Nouvelle commande #" + orderIdAbbr, "high");

        // Broadcast SSE
        sseService.broadcast(restaurantId, "NEW_ORDER", savedOrder.getId());

        // Update Cash Register automatically (all mobile/web orders)
        try {
            cashService.recordTransaction(restaurantId, savedOrder.getTotalAmount(), "INCOME",
                    "Vente (App): " + savedOrder.getId().substring(0, 5).toUpperCase(), "Vente");
            savedOrder.setIsCashRecorded(true);
        } catch (Exception e) {
            // Register might be closed, just log and continue
            System.err.println("Failed to record cash transaction: " + e.getMessage());
        }

        return order;
    }

    @Transactional
    public Order updatePaymentStatus(String restaurantId, String orderId, String paymentStatus) {
        Order order = orderRepository.findById(orderId)
                .filter(o -> o.getRestaurantId().equals(restaurantId))
                .orElseThrow(() -> new IllegalArgumentException("Order not found"));

        String oldPaymentStatus = order.getPaymentStatus();
        order.setPaymentStatus(paymentStatus);

        boolean wasRecorded = order.getIsCashRecorded() != null && order.getIsCashRecorded();
        if ("paid".equals(paymentStatus) && !"paid".equals(oldPaymentStatus) && !wasRecorded) {
            try {
                cashService.recordTransaction(restaurantId, order.getTotalAmount(), "INCOME",
                        "Vente: " + order.getId().substring(0, 5).toUpperCase(), "Vente");
                order.setIsCashRecorded(true);
            } catch (Exception e) {
                System.err.println("Failed to record cash transaction: " + e.getMessage());
            }
        }

        order = orderRepository.save(order);
        sseService.broadcast(restaurantId, "ORDER_UPDATED", orderId);
        return order;
    }

    @Transactional
    public Order cancelOrder(String restaurantId, String orderId, String userId) {
        Order order = orderRepository.findById(orderId)
                .orElseThrow(() -> new IllegalArgumentException("Order " + orderId + " not found in database"));

        if (!order.getRestaurantId().equals(restaurantId)) {
            System.err.println("DEBUG: Restaurant ID mismatch. Expected " + order.getRestaurantId() + " but got " + restaurantId);
            throw new IllegalArgumentException("Order " + orderId + " does not belong to restaurant " + restaurantId);
        }

        System.out.println("DEBUG: Order owner is " + order.getUserId() + ", status is " + order.getOrderStatus());

        // Security check: Only the owner of the order can cancel it
        // Allow if:
        // 1. Current user is guest/anonymous
        // 2. Original owner was guest/anonymous
        // 3. Current user matches original owner
        boolean isCurrentUserGuest = userId == null || userId.equals("guest") || userId.equals("anonymousUser");
        boolean isOriginalOwnerGuest = order.getUserId() == null || order.getUserId().equals("guest") || order.getUserId().equals("anonymousUser");

        if (!isCurrentUserGuest && !isOriginalOwnerGuest && !userId.equals(order.getUserId())) {
            System.err.println("DEBUG: Authorization failed. Current user " + userId + " != order owner " + order.getUserId());
            throw new IllegalArgumentException("You are not authorized to cancel this order");
        }

        String status = order.getOrderStatus();
        if ("ready".equals(status) || "completed".equals(status) || "cancelled".equals(status)) {
            throw new IllegalStateException("Order cannot be cancelled as it is already " + status);
        }

        Order cancelledOrder = updateStatus(restaurantId, orderId, "cancelled");
        
        // Notify restaurant
        createNotification(cancelledOrder, restaurantId, "orderCancelled", "Commande annulée",
                "La commande #" + orderId.substring(0, 5).toUpperCase() + " a été annulée par le client", "high");
        
        System.out.println("DEBUG: Order " + orderId + " successfully cancelled");
        return cancelledOrder;
    }

    @Transactional
    public Order updateResponse(String restaurantId, String orderId, String responseUrl) {
        Order order = orderRepository.findById(orderId)
                .filter(o -> o.getRestaurantId().equals(restaurantId))
                .orElseThrow(() -> new IllegalArgumentException("Order not found"));

        order.setResponseVoiceNoteUrl(responseUrl);
        order = orderRepository.save(order);
        
        // Notify client
        createNotification(order, restaurantId, "orderResponse", "Réponse du restaurant",
                "Le restaurant a répondu à votre commande #" + orderId.substring(0, 5).toUpperCase(), "medium");
        
        sseService.broadcast(restaurantId, "ORDER_UPDATED", orderId);
        return order;
    }

    @Transactional
    public Order updateStatus(String restaurantId, String orderId, String status) {
        Order order = orderRepository.findById(orderId)
                .filter(o -> o.getRestaurantId().equals(restaurantId))
                .orElseThrow(() -> new IllegalArgumentException("Order not found"));

        String oldStatus = order.getOrderStatus();
        order.setOrderStatus(status);

        if ("ready".equals(status) && !"ready".equals(oldStatus)) {
            // Set location expiry (1 hour)
            order.setLocationExpiry(LocalDateTime.now().plusHours(1));
            createNotification(order, restaurantId, "readyOrder", "Commande prête",
                    "Commande #" + orderId.substring(0, 5).toUpperCase() + " est prête", "medium");
            // Update associated tickets
            ticketRepository.findByOrderId(orderId).forEach(ticket -> {
                ticket.setLocationExpiry(LocalDateTime.now().plusHours(1));
                ticketRepository.save(ticket);
            });
        } else if ("completed".equals(status) && !"completed".equals(oldStatus)) {
            // Check for referral rewards
            awardReferralRewards(order);
        } else if ("cancelled".equals(status) && !"cancelled".equals(oldStatus)) {
            // Restock
            order.getItems().forEach(item -> restoreStock(item.getMenuItemId(), item.getQuantity()));
            // Cancel tickets
            ticketRepository.findByOrderId(orderId).forEach(ticket -> {
                ticket.setStatus("cancelled");
                ticketRepository.save(ticket);
            });
            // Reverse Cash Transaction if it was recorded
            boolean wasRecorded = order.getIsCashRecorded() != null && order.getIsCashRecorded();
            if (wasRecorded) {
                try {
                    cashService.recordReversal(restaurantId, order.getTotalAmount(),
                            "Annulation Vente: " + order.getId().substring(0, 5).toUpperCase(), "Annulation");
                    order.setIsCashRecorded(false);
                } catch (Exception e) {
                    System.err.println("Failed to reverse cash transaction: " + e.getMessage());
                }
            }
        }

        order = orderRepository.save(order);
        sseService.broadcast(restaurantId, "ORDER_UPDATED", orderId);
        return order;
    }

    private void deductStock(List<OrderDto.OrderItemRequest> items) {
        items.forEach(item -> menuItemRepository.findById(item.getMenuItemId()).ifPresent(menuItem -> {
            if (menuItem.isTrackStock() && menuItem.getStockQuantity() >= item.getQuantity()) {
                menuItem.setStockQuantity(menuItem.getStockQuantity() - item.getQuantity());
                menuItemRepository.save(menuItem);
            }
        }));
    }

    private void restoreStock(String menuItemId, int quantity) {
        menuItemRepository.findById(menuItemId).ifPresent(menuItem -> {
            if (menuItem.isTrackStock()) {
                menuItem.setStockQuantity(menuItem.getStockQuantity() + quantity);
                menuItemRepository.save(menuItem);
            }
        });
    }

    private void createTicket(Order order, String restaurantId, String userId) {
        String orderIdAbbr = order.getId() != null && order.getId().length() >= 6
                ? order.getId().substring(0, 6).toUpperCase()
                : "ORDER";
        Ticket ticket = Ticket.builder()
                .orderId(order.getId())
                .restaurantId(restaurantId)
                .userId(userId)
                .status("active")
                .ticketNumber("T-" + orderIdAbbr)
                .totalAmount(order.getTotalAmount())
                .build();
        ticketRepository.save(ticket);
    }

    private void createNotification(Order order, String restaurantId, String type, String title, String message,
            String priority) {
        Notification notification = Notification.builder()
                .restaurantId(restaurantId)
                .type(type)
                .title(title)
                .message(message)
                .isRead(false)
                .relatedId(order.getId())
                .priority(priority)
                .build();
        notificationRepository.save(notification);
        sseService.broadcast(restaurantId, "NEW_NOTIFICATION", notification.getId());
    }

    private void awardReferralRewards(Order order) {
        if (order.getUserId() == null || order.getUserId().startsWith("guest"))
            return;

        // 1. Check if it's the user's FIRST ever completed order (any restaurant)
        long totalCompleted = orderRepository.findAll().stream()
                .filter(o -> order.getUserId().equals(o.getUserId()) && "completed".equals(o.getOrderStatus()))
                .count();

        if (totalCompleted != 1) return;

        // 2. Find the referral record for this new user
        referralRepository.findByReferredId(order.getUserId()).ifPresent(referral -> {
            if (referral.isCompleted()) return;

            // Mark referral as completed for THIS restaurant
            referral.setCompleted(true);
            referral.setRestaurantId(order.getRestaurantId());
            referral.setCompletedAt(LocalDateTime.now());
            referralRepository.save(referral);

            // 3. New Client Reward (Welcome gift - can be smaller or fixed)
            userRepository.findById(order.getUserId()).ifPresent(user -> {
                double welcomeReward = 2000.0; // Fixed welcome gift for the first order
                user.setRewardCredits(user.getRewardCredits() + welcomeReward);
                userRepository.save(user);

                createNotification(order, order.getRestaurantId(), "welcomeReward", "Cadeau de bienvenue",
                        "Bienvenue ! Vous avez gagné " + welcomeReward + " FCFA pour votre première commande !",
                        "medium");
                sseService.broadcast(order.getRestaurantId(), "REWARD_RECEIVED", user.getId());
            });

            // 4. Referrer Reward (Threshold check: 5 referrals in the SAME restaurant)
            String referrerId = referral.getReferrerId();
            List<Referral> restaurantReferrals = referralRepository.findByReferrerIdAndRestaurantIdAndCompletedTrue(
                    referrerId, order.getRestaurantId());

            if (restaurantReferrals.size() > 0 && restaurantReferrals.size() % 5 == 0) {
                userRepository.findById(referrerId).ifPresent(referrer -> {
                    double milestoneReward = 5000.0; // The "Free Meal" value
                    referrer.setRewardCredits(referrer.getRewardCredits() + milestoneReward);
                    userRepository.save(referrer);

                    createNotification(order, order.getRestaurantId(), "referralMilestone", "Récompense de parrainage",
                            "Félicitations ! Vous avez parrainé 5 amis chez nous. Voici votre plat offert (" + milestoneReward + " FCFA) !",
                            "high");
                    sseService.broadcast(order.getRestaurantId(), "REWARD_RECEIVED", referrer.getId());
                });
            }
        });
    }

    public String uploadVoiceNote(String restaurantId, MultipartFile file, String uploadDir) throws IOException {
        String ext = getExtension(file.getOriginalFilename());
        if (ext == null || ext.isEmpty()) ext = ".webm"; // Default for MediaRecorder
        String filename = "voice_" + UUID.randomUUID() + ext;
        Path dir = Paths.get(uploadDir, "restaurants", restaurantId, "orders", "voice");
        Files.createDirectories(dir);
        Files.copy(file.getInputStream(), dir.resolve(filename), StandardCopyOption.REPLACE_EXISTING);
        return "/uploads/restaurants/" + restaurantId + "/orders/voice/" + filename;
    }

    private String getExtension(String filename) {
        if (filename == null || !filename.contains("."))
            return "";
        return filename.substring(filename.lastIndexOf('.'));
    }
}
