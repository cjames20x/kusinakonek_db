DROP DATABASE IF EXISTS kusinakonek;
CREATE DATABASE kusinakonek CHARACTER SET utf8mb4;
USE kusinakonek;

CREATE TABLE branches (
                          branch_id INT AUTO_INCREMENT PRIMARY KEY,
                          branch_name VARCHAR(100) NOT NULL,
                          location_address VARCHAR(250) NOT NULL,
                          contact_number VARCHAR(15) NOT NULL,
                          status ENUM('active','inactive') DEFAULT 'active',
                          created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE users (
                       user_id INT AUTO_INCREMENT PRIMARY KEY,
                       branch_id INT NULL,
                       username VARCHAR(50) NOT NULL UNIQUE,
                       password_hash VARCHAR(255) NOT NULL,
                       full_name VARCHAR(100) NOT NULL,
                       role ENUM('admin','branch_manager','inventory_staff','kitchen_staff') NOT NULL,
                       is_active TINYINT(1) DEFAULT 1,
                       FOREIGN KEY (branch_id) REFERENCES branches(branch_id)
);

CREATE TABLE categories (
                            category_id INT AUTO_INCREMENT PRIMARY KEY,
                            category_name VARCHAR(50) NOT NULL
);

CREATE TABLE items (
                       item_id INT AUTO_INCREMENT PRIMARY KEY,
                       category_id INT NOT NULL,
                       item_name VARCHAR(100) NOT NULL,
                       unit_of_measure VARCHAR(20) NOT NULL,
                       reorder_threshold DECIMAL(10,2) NOT NULL,
                       is_perishable TINYINT(1) DEFAULT 1,
                       FOREIGN KEY (category_id) REFERENCES categories(category_id)
);

CREATE TABLE branch_inventory (
                                  branch_inventory_id INT AUTO_INCREMENT PRIMARY KEY,
                                  branch_id INT NOT NULL,
                                  item_id INT NOT NULL,
                                  UNIQUE KEY (branch_id, item_id),
                                  FOREIGN KEY (branch_id) REFERENCES branches(branch_id),
                                  FOREIGN KEY (item_id) REFERENCES items(item_id)
);

CREATE TABLE suppliers (
                           supplier_id INT AUTO_INCREMENT PRIMARY KEY,
                           supplier_name VARCHAR(100) NOT NULL,
                           contact_number VARCHAR(15) NULL
);

CREATE TABLE inventory_batches (
                                   batch_id INT AUTO_INCREMENT PRIMARY KEY,
                                   branch_inventory_id INT NOT NULL,
                                   batch_number VARCHAR(50) NOT NULL,
                                   current_quantity DECIMAL(10,2) NOT NULL,
                                   cost_per_unit DECIMAL(10,2) NOT NULL,
                                   expiration_date DATE NULL,
                                   received_date DATETIME DEFAULT CURRENT_TIMESTAMP,
                                   supplier_id INT NULL,
                                   supplier_invoice_no VARCHAR(50) NULL,
                                   CONSTRAINT chk_batch_qty_nonneg CHECK (current_quantity >= 0),
                                   FOREIGN KEY (branch_inventory_id) REFERENCES branch_inventory(branch_inventory_id),
                                   FOREIGN KEY (supplier_id) REFERENCES suppliers(supplier_id)
);

CREATE INDEX idx_batches_expiry ON inventory_batches (expiration_date);
CREATE INDEX idx_batches_inventory ON inventory_batches (branch_inventory_id);

CREATE TABLE stock_transfers (
                                 transfer_id INT AUTO_INCREMENT PRIMARY KEY,
                                 source_branch_id INT NOT NULL,
                                 dest_branch_id INT NOT NULL,
                                 requested_by_user_id INT NOT NULL,
                                 approved_by_user_id INT NULL,
                                 status ENUM('pending','approved','in_transit','completed','rejected','cancelled') DEFAULT 'pending',
                                 created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
                                 completed_at TIMESTAMP NULL,
                                 remarks TEXT NULL,
                                 CONSTRAINT chk_diff_branch CHECK (source_branch_id <> dest_branch_id),
                                 FOREIGN KEY (source_branch_id) REFERENCES branches(branch_id),
                                 FOREIGN KEY (dest_branch_id) REFERENCES branches(branch_id),
                                 FOREIGN KEY (requested_by_user_id) REFERENCES users(user_id),
                                 FOREIGN KEY (approved_by_user_id) REFERENCES users(user_id)
);

CREATE TABLE stock_transfer_items (
                                      transfer_item_id INT AUTO_INCREMENT PRIMARY KEY,
                                      transfer_id INT NOT NULL,
                                      item_id INT NOT NULL,
                                      quantity_requested DECIMAL(10,2) NOT NULL,
                                      quantity_transferred DECIMAL(10,2) NULL,
                                      FOREIGN KEY (transfer_id) REFERENCES stock_transfers(transfer_id),
                                      FOREIGN KEY (item_id) REFERENCES items(item_id)
);

CREATE TABLE stock_transactions (
                                    transaction_id BIGINT AUTO_INCREMENT PRIMARY KEY,
                                    branch_id INT NOT NULL,
                                    item_id INT NOT NULL,
                                    batch_id INT NULL,
                                    user_id INT NOT NULL,
                                    transaction_type ENUM('stock_in','stock_out_usage','stock_out_spoilage','transfer_out','transfer_in') NOT NULL,
                                    quantity_delta DECIMAL(10,2) NOT NULL,
                                    remarks TEXT,
                                    transaction_timestamp TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
                                    transfer_id INT NULL,
                                    FOREIGN KEY (branch_id) REFERENCES branches(branch_id),
                                    FOREIGN KEY (item_id) REFERENCES items(item_id),
                                    FOREIGN KEY (batch_id) REFERENCES inventory_batches(batch_id),
                                    FOREIGN KEY (user_id) REFERENCES users(user_id),
                                    FOREIGN KEY (transfer_id) REFERENCES stock_transfers(transfer_id)
);

CREATE INDEX idx_tx_timestamp ON stock_transactions (transaction_timestamp);

-- =====================================================
-- DATASET
-- =====================================================

INSERT INTO branches (branch_id,branch_name,location_address,contact_number,created_at) VALUES
                                                                                            (1,'Branch 1 - Sta. Mesa','Sta. Mesa, Manila','09170000001','2026-01-05 08:00:00'),
                                                                                            (2,'Branch 2 - Cubao','Cubao, Quezon City','09170000002','2026-01-05 08:00:00'),
                                                                                            (3,'Branch 3 - Makati','Poblacion, Makati City','09170000003','2026-02-10 08:00:00'),
                                                                                            (4,'Branch 4 - Pasig','Kapitolyo, Pasig City','09170000004','2026-03-15 08:00:00'),
                                                                                            (5,'Branch 5 - Marikina','Concepcion Uno, Marikina City','09170000005','2026-04-20 08:00:00');

INSERT INTO users (user_id,branch_id,username,password_hash,full_name,role) VALUES
                                                                                (5,NULL,'admin_cruz','$2b$12$JehcsvpZ674ViiSajW4CHOC79x6sdbcj2V7lGX6eLH1yYqmKdNnpC','Paolo Cruz','admin'),
                                                                                (6,1,'jreyes_manager','$2b$12$JehcsvpZ674ViiSajW4CHOC79x6sdbcj2V7lGX6eLH1yYqmKdNnpC','Jose Reyes','branch_manager'),
                                                                                (7,2,'agarcia_manager','$2b$12$JehcsvpZ674ViiSajW4CHOC79x6sdbcj2V7lGX6eLH1yYqmKdNnpC','Ana Garcia','branch_manager'),
                                                                                (8,3,'mlim_manager','$2b$12$JehcsvpZ674ViiSajW4CHOC79x6sdbcj2V7lGX6eLH1yYqmKdNnpC','Marco Lim','branch_manager'),
                                                                                (9,1,'lramos_inventory','$2b$12$JehcsvpZ674ViiSajW4CHOC79x6sdbcj2V7lGX6eLH1yYqmKdNnpC','Liza Ramos','inventory_staff'),
                                                                                (10,2,'kdelacruz_inventory','$2b$12$JehcsvpZ674ViiSajW4CHOC79x6sdbcj2V7lGX6eLH1yYqmKdNnpC','Ken Dela Cruz','inventory_staff'),
                                                                                (11,4,'rbautista_manager','$2b$12$JehcsvpZ674ViiSajW4CHOC79x6sdbcj2V7lGX6eLH1yYqmKdNnpC','Rhea Bautista','branch_manager'),
                                                                                (12,5,'dmendoza_manager','$2b$12$JehcsvpZ674ViiSajW4CHOC79x6sdbcj2V7lGX6eLH1yYqmKdNnpC','Dan Mendoza','branch_manager'),
                                                                                (13,1,'tvillanueva_kitchen','$2b$12$JehcsvpZ674ViiSajW4CHOC79x6sdbcj2V7lGX6eLH1yYqmKdNnpC','Tina Villanueva','kitchen_staff'),
                                                                                (14,2,'mariasantos_kitchen','$2b$12$JehcsvpZ674ViiSajW4CHOC79x6sdbcj2V7lGX6eLH1yYqmKdNnpC','Maria Santos','kitchen_staff');

INSERT INTO categories VALUES
                           (1,'Poultry'),(2,'Produce'),(3,'Dry Goods'),(4,'Packaging'),(5,'Dairy'),
                           (6,'Meat'),(7,'Seafood'),(8,'Condiments'),(9,'Beverages'),(10,'Cooking Oil');

INSERT INTO items VALUES
                      (101,1,'Fresh Dressed Chicken','kg',20,1),
                      (102,2,'Red Onion','kg',10,1),
                      (103,3,'Jasmine Rice','kg',50,0),
                      (104,4,'Takeout Box','packs',15,0),
                      (105,5,'Fresh Cream','liters',3,1),
                      (106,6,'Pork Belly','kg',15,1),
                      (107,7,'Shrimp','kg',8,1),
                      (108,8,'Soy Sauce','liters',10,0),
                      (109,9,'Softdrinks','cans',48,0),
                      (204,10,'Cooking Oil','liters',30,0);

INSERT INTO branch_inventory (branch_inventory_id,branch_id,item_id) VALUES
                                                                                                 (1,2,101),
                                                                                                 (2,2,105),
                                                                                                 (3,2,204),
                                                                                                 (4,2,103),
                                                                                                 (5,1,101),
                                                                                                 (6,1,102),
                                                                                                 (7,3,106),
                                                                                                 (8,3,107),
                                                                                                 (9,4,108),
                                                                                                 (10,5,109),
                                                                                                 (11,4,106),
                                                                                                 (12,1,109);

INSERT INTO suppliers (supplier_id,supplier_name,contact_number) VALUES
                                                                     (1,'Metro Fresh Poultry Supply','09180000001'),
                                                                     (2,'Golden Grains Trading','09180000002'),
                                                                     (3,'Bay Seafood and Meats','09180000003');

INSERT INTO inventory_batches
(batch_id,branch_inventory_id,batch_number,current_quantity,cost_per_unit,expiration_date,received_date,supplier_id,supplier_invoice_no) VALUES
                                                                                                                                             (311,1,'CHK-20261112-B2',8,185.50,'2026-11-20','2026-11-12 08:00:00',1,'INV-2026-9921'),
                                                                                                                                             (312,2,'CRM-20261101',4,210.00,'2026-11-14','2026-11-01 09:00:00',NULL,NULL),
                                                                                                                                             (313,3,'OIL-20261112-B2',100,45.00,'2027-05-12','2026-11-12 08:00:00',1,'INV-2026-9921'),
                                                                                                                                             (314,4,'RCE-20261109-B2',75,52.00,'2027-03-09','2026-11-09 09:00:00',NULL,NULL),
                                                                                                                                             (315,5,'CHK-20261112-B1',60,184.00,'2026-11-19','2026-11-12 08:30:00',NULL,NULL),
                                                                                                                                             (316,6,'ONN-20261111-B1',25,120.00,'2026-11-30','2026-11-11 08:00:00',NULL,NULL),
                                                                                                                                             (317,7,'PRK-20261104-B3',12,320.00,'2026-11-15','2026-11-04 08:00:00',NULL,NULL),
                                                                                                                                             (318,8,'SHR-20261112-B3',11,380.00,'2026-11-18','2026-11-12 07:00:00',NULL,NULL),
                                                                                                                                             (319,9,'SOY-20261108-B4',18,60.00,'2027-11-08','2026-11-08 10:00:00',NULL,NULL),
                                                                                                                                             (320,10,'SFT-20261103-B5',120,22.00,'2027-08-10','2026-11-03 10:00:00',NULL,NULL),
                                                                                                                                             (321,5,'CHK-20261101-B1',0,184.00,'2026-11-08','2026-11-01 08:00:00',NULL,NULL),
                                                                                                                                             (322,1,'TR-B1-TO-B2-101',0,184.00,'2026-11-08','2026-11-05 14:00:00',NULL,NULL),
                                                                                                                                             (323,11,'TR-B3-TO-B4-106',5,320.00,'2026-11-15','2026-11-06 16:00:00',NULL,NULL),
                                                                                                                                             (324,12,'TR-B5-TO-B1-109',24,22.00,'2027-08-10','2026-11-07 13:00:00',NULL,NULL);

INSERT INTO stock_transfers
(transfer_id,source_branch_id,dest_branch_id,requested_by_user_id,approved_by_user_id,status,created_at,completed_at,remarks) VALUES
                                                                                                                                  (501,1,2,10,6,'completed','2026-11-05 09:00:00','2026-11-05 14:00:00',NULL),
                                                                                                                                  (502,3,4,11,8,'completed','2026-11-06 10:00:00','2026-11-06 16:00:00',NULL),
                                                                                                                                  (503,5,1,9,12,'completed','2026-11-07 09:30:00','2026-11-07 13:00:00',NULL),
                                                                                                                                  (504,4,3,8,11,'rejected','2026-11-08 11:00:00',NULL,NULL),
                                                                                                                                  (505,1,5,12,6,'cancelled','2026-11-09 08:00:00',NULL,NULL),
                                                                                                                                  (506,3,2,10,8,'in_transit','2026-11-11 14:00:00',NULL,NULL),
                                                                                                                                  (507,2,4,11,7,'approved','2026-11-11 16:00:00',NULL,NULL),
                                                                                                                                  (508,1,2,7,NULL,'pending','2026-11-12 12:54:00',NULL,'Critical dinner shortage expected at Branch 2'),
                                                                                                                                  (509,5,3,8,NULL,'pending','2026-11-12 13:10:00',NULL,NULL),
                                                                                                                                  (510,4,5,12,NULL,'pending','2026-11-12 13:30:00',NULL,NULL);

INSERT INTO stock_transfer_items VALUES
                                     (1,501,101,10,10),(2,502,106,5,5),(3,503,109,24,24),(4,504,106,6,NULL),(5,505,102,5,NULL),
                                     (6,506,107,3,NULL),(7,507,103,10,NULL),(8,508,101,15,NULL),(9,509,109,24,NULL),(10,510,108,4,NULL);

INSERT INTO stock_transactions
(transaction_id,branch_id,item_id,batch_id,user_id,transaction_type,quantity_delta,remarks,transaction_timestamp,transfer_id) VALUES
                                                                                                                                  (4501,2,101,311,10,'stock_in',50,'Morning poultry delivery','2026-11-12 08:00:00',NULL),
                                                                                                                                  (4502,2,204,313,10,'stock_in',100,'Cooking oil delivery','2026-11-12 08:00:00',NULL),
                                                                                                                                  (4503,2,101,311,14,'stock_out_usage',-12.5,'Breakfast prep','2026-11-12 09:00:00',NULL),
                                                                                                                                  (4504,2,101,311,14,'stock_out_usage',-27,'Lunch shift batch prep','2026-11-12 10:30:00',NULL),
                                                                                                                                  (4505,2,101,311,14,'stock_out_spoilage',-2.5,'Damaged on handling','2026-11-12 11:00:00',NULL),
                                                                                                                                  (4506,1,101,321,9,'transfer_out',-10,'Transfer 501','2026-11-05 11:00:00',501),
                                                                                                                                  (4507,2,101,322,10,'transfer_in',10,'Transfer 501','2026-11-05 14:00:00',501),
                                                                                                                                  (4508,2,101,322,14,'stock_out_usage',-10,'Dinner service','2026-11-05 18:00:00',NULL),
                                                                                                                                  (4509,1,101,315,9,'stock_in',60,'Poultry delivery','2026-11-12 08:30:00',NULL),
                                                                                                                                  (4510,3,106,317,8,'stock_out_usage',-8,'Dinner prep','2026-11-11 15:00:00',NULL),
                                                                                                                                  (4511,1,101,321,9,'stock_in',10,'Poultry delivery','2026-11-01 08:00:00',NULL),
                                                                                                                                  (4512,2,105,312,10,'stock_in',4,'Fresh cream delivery','2026-11-01 09:00:00',NULL),
                                                                                                                                  (4513,2,103,314,10,'stock_in',75,'Rice delivery','2026-11-09 09:00:00',NULL),
                                                                                                                                  (4514,1,102,316,9,'stock_in',25,'Produce delivery','2026-11-11 08:00:00',NULL),
                                                                                                                                  (4515,3,106,317,8,'stock_in',25,'Pork belly delivery','2026-11-04 08:00:00',NULL),
                                                                                                                                  (4516,3,107,318,8,'stock_in',14,'Seafood delivery','2026-11-12 07:00:00',NULL),
                                                                                                                                  (4517,4,108,319,11,'stock_in',18,'Soy sauce delivery','2026-11-08 10:00:00',NULL),
                                                                                                                                  (4518,5,109,320,12,'stock_in',144,'Softdrinks delivery','2026-11-03 10:00:00',NULL),
                                                                                                                                  (4519,3,106,317,8,'transfer_out',-5,'Transfer 502','2026-11-06 12:00:00',502),
                                                                                                                                  (4520,4,106,323,11,'transfer_in',5,'Transfer 502','2026-11-06 16:00:00',502),
                                                                                                                                  (4521,5,109,320,12,'transfer_out',-24,'Transfer 503','2026-11-07 10:00:00',503),
                                                                                                                                  (4522,1,109,324,9,'transfer_in',24,'Transfer 503','2026-11-07 13:00:00',503),
                                                                                                                                  (4523,3,107,318,8,'transfer_out',-3,'Transfer 506','2026-11-12 09:00:00',506);

-- =====================================================
-- SAMPLE QUERIES
-- =====================================================

-- Query 1: Login lookup (LEFT JOIN so admin accounts with branch_id NULL can log in)
SELECT u.user_id, u.full_name, u.role, b.branch_id, b.branch_name
FROM users u LEFT JOIN branches b ON b.branch_id = u.branch_id
WHERE u.username = 'mariasantos_kitchen' AND u.is_active = 1;

-- Query 2: Branch 2 stock levels
SELECT i.item_id, i.item_name,
       COALESCE(SUM(ib.current_quantity), 0) AS total_quantity,
       i.unit_of_measure
FROM branch_inventory bi
         JOIN items i ON i.item_id = bi.item_id
         LEFT JOIN inventory_batches ib ON ib.branch_inventory_id = bi.branch_inventory_id
WHERE bi.branch_id = 2
GROUP BY i.item_id, i.item_name, i.unit_of_measure
ORDER BY i.item_id;

-- Query 3: Low-stock alert (Branch 2)
SELECT i.item_name,
       COALESCE(SUM(ib.current_quantity), 0) AS current_stock,
       i.reorder_threshold,
       i.reorder_threshold - COALESCE(SUM(ib.current_quantity), 0) AS deficit
FROM branch_inventory bi
         JOIN items i ON i.item_id = bi.item_id
         LEFT JOIN inventory_batches ib ON ib.branch_inventory_id = bi.branch_inventory_id
WHERE bi.branch_id = 2
GROUP BY i.item_id, i.item_name, i.reorder_threshold
HAVING COALESCE(SUM(ib.current_quantity), 0) <= i.reorder_threshold;

-- Query 4: Expiring within 3 days (all branches)
SELECT bi.branch_id, i.item_name, ib.batch_number, ib.current_quantity AS qty,
       ib.expiration_date, DATEDIFF(ib.expiration_date,'2026-11-12') AS days_left
FROM inventory_batches ib
         JOIN branch_inventory bi ON bi.branch_inventory_id = ib.branch_inventory_id
         JOIN items i ON i.item_id = bi.item_id
WHERE ib.current_quantity > 0
  AND ib.expiration_date BETWEEN '2026-11-12' AND DATE_ADD('2026-11-12', INTERVAL 3 DAY)
ORDER BY ib.expiration_date;

-- Query 5: Inventory summary for any date range, not only ranges ending today.
-- @e is exclusive (end_date + 1 day). Opening/closing are rolled back from current stock.
SET @b = 2, @i = 101, @s = '2026-11-01', @e = '2026-11-13';

SELECT
    cur.total_quantity - COALESCE(SUM(CASE WHEN t.transaction_timestamp >= @s THEN t.quantity_delta END), 0) AS opening,
    COALESCE(SUM(CASE WHEN t.transaction_timestamp >= @s AND t.transaction_timestamp < @e AND t.transaction_type = 'stock_in'           THEN  t.quantity_delta END), 0) AS stock_in,
    COALESCE(SUM(CASE WHEN t.transaction_timestamp >= @s AND t.transaction_timestamp < @e AND t.transaction_type = 'stock_out_usage'    THEN -t.quantity_delta END), 0) AS used,
    COALESCE(SUM(CASE WHEN t.transaction_timestamp >= @s AND t.transaction_timestamp < @e AND t.transaction_type = 'transfer_in'        THEN  t.quantity_delta END), 0) AS transfer_in,
    COALESCE(SUM(CASE WHEN t.transaction_timestamp >= @s AND t.transaction_timestamp < @e AND t.transaction_type = 'transfer_out'       THEN -t.quantity_delta END), 0) AS transfer_out,
    COALESCE(SUM(CASE WHEN t.transaction_timestamp >= @s AND t.transaction_timestamp < @e AND t.transaction_type = 'stock_out_spoilage' THEN -t.quantity_delta END), 0) AS spoiled,
    cur.total_quantity - COALESCE(SUM(CASE WHEN t.transaction_timestamp >= @e THEN t.quantity_delta END), 0) AS closing
FROM (SELECT COALESCE(SUM(ib.current_quantity), 0) AS total_quantity
      FROM branch_inventory bi
               JOIN inventory_batches ib ON ib.branch_inventory_id = bi.branch_inventory_id
      WHERE bi.branch_id = @b AND bi.item_id = @i) cur
         LEFT JOIN stock_transactions t ON t.branch_id = @b AND t.item_id = @i
GROUP BY cur.total_quantity;

-- Query 6: Pending transfer requests
SELECT t.transfer_id, s.branch_name AS source, d.branch_name AS destination,
       i.item_name, ti.quantity_requested AS qty
FROM stock_transfers t
         JOIN branches s ON s.branch_id = t.source_branch_id
         JOIN branches d ON d.branch_id = t.dest_branch_id
         JOIN stock_transfer_items ti ON ti.transfer_id = t.transfer_id
         JOIN items i ON i.item_id = ti.item_id
WHERE t.status = 'pending' ORDER BY t.transfer_id;
