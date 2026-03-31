-- Seed Admin User
-- Password is 'password123'
INSERT INTO users (id, email, password, name, role, restaurant_id, created_at)
VALUES ('user_admin_001', 'admin@test.com', '$2a$10$8.UnVuG9HHgffUDAlk8qfOuVGkqRzgVymGe07xd00DMxs.TVuHOn2', 'Admin Test', 'admin', 'rest_001', NOW());

-- Seed Restaurant
INSERT INTO restaurants (id, name, owner_id, is_active, is_open, currency, address, phone, email, description, created_at, daily_revenue_goal, prep_time)
VALUES ('rest_001', 'Le Gourmet Express', 'user_admin_001', true, true, 'FCFA', 'Rue 123, Dakar', '+221 77 000 00 00', 'contact@gourmet.com', 'Une cuisine rapide et savoureuse.', NOW(), 100000.0, 25.0);

-- Seed Categories
INSERT INTO categories (id, restaurant_id, name)
VALUES ('cat_entr', 'rest_001', 'Entrées'),
       ('cat_plat', 'rest_001', 'Plats'),
       ('cat_dess', 'rest_001', 'Desserts');

-- Seed Menu Items
INSERT INTO menu_items (id, restaurant_id, name, description, price, category, available, stock_quantity, low_stock_threshold, track_stock)
VALUES ('item_001', 'rest_001', 'Salade César', 'Laitue, poulet grillé, croûtons et sauce César.', 4500.0, 'Entrées', true, 50, 5, false),
       ('item_002', 'rest_001', 'Burger Gourmet', 'Bœuf wagyu, cheddar, oignons caramélisés et frites.', 7500.0, 'Plats', true, 30, 5, false),
       ('item_003', 'rest_001', 'Fondant Chocolat', 'Cœur coulant au chocolat noir et sa boule vanille.', 3000.0, 'Desserts', true, 20, 5, false);
