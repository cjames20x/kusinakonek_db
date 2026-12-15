USE kusinakonek;

SET @today = '2026-11-12';

-- =====================================================
-- PART 1: MONITORING TRANSFERS
-- =====================================================

-- 1. All transfers (header + items)
SELECT t.transfer_id, s.branch_name AS source_branch, d.branch_name AS dest_branch,
       i.item_name, ti.quantity_requested, ti.quantity_transferred,
       t.status, t.created_at, t.completed_at, t.remarks
FROM stock_transfers t
         JOIN branches s ON s.branch_id = t.source_branch_id
         JOIN branches d ON d.branch_id = t.dest_branch_id
         JOIN stock_transfer_items ti ON ti.transfer_id = t.transfer_id
         JOIN items i ON i.item_id = ti.item_id
ORDER BY t.transfer_id;

-- 2. Number of transfers per status
SELECT status, COUNT(*) AS total
FROM stock_transfers
GROUP BY status
ORDER BY total DESC;

-- 3. Pending transfers (awaiting approval)
SELECT t.transfer_id, s.branch_name AS source_branch, d.branch_name AS dest_branch,
       i.item_name, ti.quantity_requested, t.created_at, t.remarks
FROM stock_transfers t
         JOIN branches s ON s.branch_id = t.source_branch_id
         JOIN branches d ON d.branch_id = t.dest_branch_id
         JOIN stock_transfer_items ti ON ti.transfer_id = t.transfer_id
         JOIN items i ON i.item_id = ti.item_id
WHERE t.status = 'PENDING'
ORDER BY t.transfer_id;

-- 4. Active transfers (approved or in transit, not yet completed)
SELECT t.transfer_id, s.branch_name AS source_branch, d.branch_name AS dest_branch,
       i.item_name, ti.quantity_requested, t.status
FROM stock_transfers t
         JOIN branches s ON s.branch_id = t.source_branch_id
         JOIN branches d ON d.branch_id = t.dest_branch_id
         JOIN stock_transfer_items ti ON ti.transfer_id = t.transfer_id
         JOIN items i ON i.item_id = ti.item_id
WHERE t.status IN ('APPROVED','IN_TRANSIT')
ORDER BY t.transfer_id;

-- 5. Completed transfers
SELECT t.transfer_id, s.branch_name AS source_branch, d.branch_name AS dest_branch,
       i.item_name, ti.quantity_transferred, t.completed_at
FROM stock_transfers t
         JOIN branches s ON s.branch_id = t.source_branch_id
         JOIN branches d ON d.branch_id = t.dest_branch_id
         JOIN stock_transfer_items ti ON ti.transfer_id = t.transfer_id
         JOIN items i ON i.item_id = ti.item_id
WHERE t.status = 'COMPLETED'
ORDER BY t.completed_at;

-- 6. Rejected and cancelled transfers
SELECT t.transfer_id, s.branch_name AS source_branch, d.branch_name AS dest_branch,
       i.item_name, ti.quantity_requested, t.status, t.remarks
FROM stock_transfers t
         JOIN branches s ON s.branch_id = t.source_branch_id
         JOIN branches d ON d.branch_id = t.dest_branch_id
         JOIN stock_transfer_items ti ON ti.transfer_id = t.transfer_id
         JOIN items i ON i.item_id = ti.item_id
WHERE t.status IN ('REJECTED','CANCELLED')
ORDER BY t.transfer_id;

-- 7. In-transit transfers (shipped out, not yet received)
SELECT t.transfer_id, s.branch_name AS source_branch, d.branch_name AS dest_branch,
       i.item_name, x.quantity_delta, x.transaction_timestamp
FROM stock_transfers t
         JOIN branches s ON s.branch_id = t.source_branch_id
         JOIN branches d ON d.branch_id = t.dest_branch_id
         JOIN stock_transactions x ON x.transfer_id = t.transfer_id AND x.transaction_type = 'TRANSFER_OUT'
         JOIN items i ON i.item_id = x.item_id
WHERE t.status = 'IN_TRANSIT'
  AND NOT EXISTS (SELECT 1 FROM stock_transactions r
                  WHERE r.transfer_id = t.transfer_id
                    AND r.item_id = x.item_id
                    AND r.transaction_type = 'TRANSFER_IN');

-- 8. Approved transfers not yet shipped
SELECT t.transfer_id, s.branch_name AS source_branch, d.branch_name AS dest_branch, t.created_at
FROM stock_transfers t
         JOIN branches s ON s.branch_id = t.source_branch_id
         JOIN branches d ON d.branch_id = t.dest_branch_id
WHERE t.status = 'APPROVED'
  AND NOT EXISTS (SELECT 1 FROM stock_transactions x
                  WHERE x.transfer_id = t.transfer_id AND x.transaction_type = 'TRANSFER_OUT');

-- 9. How long open transfers have been waiting (as of @today)
SELECT t.transfer_id, t.status, t.created_at,
       TIMESTAMPDIFF(HOUR, t.created_at, CONCAT(@today, ' 23:59:59')) AS hours_open
FROM stock_transfers t
WHERE t.status IN ('PENDING','APPROVED','IN_TRANSIT')
ORDER BY hours_open DESC;

-- 10. Transfers sent and received per branch
SELECT b.branch_id, b.branch_name,
       (SELECT COUNT(*) FROM stock_transfers x WHERE x.source_branch_id = b.branch_id) AS total_sent,
       (SELECT COUNT(*) FROM stock_transfers x WHERE x.dest_branch_id = b.branch_id)   AS total_received
FROM branches b
ORDER BY b.branch_id;

-- 11. Pending requests each source branch must approve
SELECT t.transfer_id, s.branch_name AS source_branch, d.branch_name AS dest_branch,
       i.item_name, ti.quantity_requested, rq.full_name AS requested_by, t.created_at
FROM stock_transfers t
         JOIN branches s ON s.branch_id = t.source_branch_id
         JOIN branches d ON d.branch_id = t.dest_branch_id
         JOIN users rq ON rq.user_id = t.requested_by_user_id
         JOIN stock_transfer_items ti ON ti.transfer_id = t.transfer_id
         JOIN items i ON i.item_id = ti.item_id
WHERE t.status = 'PENDING'
ORDER BY t.created_at;

-- 12. Can the source branch fulfil each pending transfer?
SELECT t.transfer_id, s.branch_name AS source_branch, i.item_name,
       ti.quantity_requested,
       COALESCE(bi.total_quantity, 0) AS current_stock,
       CASE WHEN COALESCE(bi.total_quantity, 0) >= ti.quantity_requested
                THEN 'SUFFICIENT' ELSE 'INSUFFICIENT' END AS stock_check
FROM stock_transfers t
         JOIN stock_transfer_items ti ON ti.transfer_id = t.transfer_id
         JOIN items i ON i.item_id = ti.item_id
         JOIN branches s ON s.branch_id = t.source_branch_id
         LEFT JOIN (SELECT bi.branch_id, bi.item_id,
                           COALESCE(SUM(ib.current_quantity), 0) AS total_quantity
                    FROM branch_inventory bi
                             LEFT JOIN inventory_batches ib
                                       ON ib.branch_inventory_id = bi.branch_inventory_id
                    GROUP BY bi.branch_id, bi.item_id) bi
                   ON bi.branch_id = t.source_branch_id AND bi.item_id = ti.item_id
WHERE t.status = 'PENDING';

-- 13. Stock movements logged for transfers
SELECT x.transaction_id, x.transfer_id, b.branch_name, i.item_name,
       x.transaction_type, x.quantity_delta, x.transaction_timestamp
FROM stock_transactions x
         JOIN branches b ON b.branch_id = x.branch_id
         JOIN items i ON i.item_id = x.item_id
WHERE x.transaction_type IN ('TRANSFER_OUT','TRANSFER_IN')
ORDER BY x.transaction_timestamp;

-- 14. Reconciliation: completed transfers whose ledger does not match (should return no rows)
SELECT t.transfer_id, ti.item_id, ti.quantity_transferred,
       COALESCE(SUM(CASE WHEN x.transaction_type = 'TRANSFER_OUT' THEN -x.quantity_delta END), 0) AS logged_out,
       COALESCE(SUM(CASE WHEN x.transaction_type = 'TRANSFER_IN'  THEN  x.quantity_delta END), 0) AS logged_in
FROM stock_transfers t
         JOIN stock_transfer_items ti ON ti.transfer_id = t.transfer_id
         LEFT JOIN stock_transactions x ON x.transfer_id = t.transfer_id AND x.item_id = ti.item_id
WHERE t.status = 'COMPLETED'
GROUP BY t.transfer_id, ti.item_id, ti.quantity_transferred
HAVING logged_out <> ti.quantity_transferred OR logged_in <> ti.quantity_transferred;

-- =====================================================
-- PART 2: INVENTORY SUMMARY (3 ITEMS, 3 DIFFERENT BRANCHES)
-- Branch 2 - Fresh Dressed Chicken
-- Branch 3 - Pork Belly
-- Branch 1 - Softdrinks
-- Output columns follow GET /api/v1/reports/inventory-summary
-- =====================================================

SET @start_date = '2026-11-06', @end_date = '2026-11-12';
SET @end_exclusive = DATE_ADD(@end_date, INTERVAL 1 DAY);

SELECT bi.branch_id, b.branch_name, bi.item_id, i.item_name,
       cur.total_quantity - COALESCE(SUM(CASE WHEN t.transaction_timestamp >= @start_date THEN t.quantity_delta END), 0) AS opening_stock,
       COALESCE(SUM(CASE WHEN t.transaction_timestamp >= @start_date AND t.transaction_timestamp < @end_exclusive AND t.transaction_type = 'STOCK_IN'           THEN  t.quantity_delta END), 0) AS total_stock_in,
       COALESCE(SUM(CASE WHEN t.transaction_timestamp >= @start_date AND t.transaction_timestamp < @end_exclusive AND t.transaction_type = 'STOCK_OUT_USAGE'    THEN -t.quantity_delta END), 0) AS total_used,
       COALESCE(SUM(CASE WHEN t.transaction_timestamp >= @start_date AND t.transaction_timestamp < @end_exclusive AND t.transaction_type = 'TRANSFER_IN'        THEN  t.quantity_delta END), 0) AS total_transferred_in,
       COALESCE(SUM(CASE WHEN t.transaction_timestamp >= @start_date AND t.transaction_timestamp < @end_exclusive AND t.transaction_type = 'TRANSFER_OUT'       THEN -t.quantity_delta END), 0) AS total_transferred_out,
       COALESCE(SUM(CASE WHEN t.transaction_timestamp >= @start_date AND t.transaction_timestamp < @end_exclusive AND t.transaction_type = 'STOCK_OUT_SPOILAGE' THEN -t.quantity_delta END), 0) AS total_spoiled,
       cur.total_quantity - COALESCE(SUM(CASE WHEN t.transaction_timestamp >= @end_exclusive THEN t.quantity_delta END), 0) AS closing_stock,
       i.unit_of_measure AS unit
FROM branch_inventory bi
         JOIN branches b ON b.branch_id = bi.branch_id
         JOIN items i ON i.item_id = bi.item_id
         JOIN (SELECT branch_inventory_id, COALESCE(SUM(current_quantity), 0) AS total_quantity
               FROM inventory_batches
               GROUP BY branch_inventory_id) cur
              ON cur.branch_inventory_id = bi.branch_inventory_id
         LEFT JOIN stock_transactions t ON t.branch_id = bi.branch_id AND t.item_id = bi.item_id
WHERE (bi.branch_id, bi.item_id) IN ((2,101), (3,106), (1,109))
GROUP BY bi.branch_inventory_id, bi.branch_id, b.branch_name, bi.item_id, i.item_name, i.unit_of_measure, cur.total_quantity
ORDER BY bi.branch_id;
