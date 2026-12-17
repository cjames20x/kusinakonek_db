USE kusinakonek;

-- Reference date used by the dataset
SET @today = '2026-11-12';

-- =====================================================
-- A. VIEWING TRANSFERS
-- =====================================================

-- A1. All transfers (header + items)
SELECT t.transfer_id, s.branch_name AS source, d.branch_name AS destination,
       i.item_name, ti.quantity_requested, ti.quantity_transferred,
       t.status, t.created_at, t.completed_at, t.remarks
FROM stock_transfers t
         JOIN branches s ON s.branch_id = t.source_branch_id
         JOIN branches d ON d.branch_id = t.dest_branch_id
         JOIN stock_transfer_items ti ON ti.transfer_id = t.transfer_id
         JOIN items i ON i.item_id = ti.item_id
ORDER BY t.transfer_id;

-- A2. One transfer in full (with requester and approver)
SET @t = 501;
SELECT t.transfer_id, s.branch_name AS source, d.branch_name AS destination,
       t.status, rq.full_name AS requested_by, ap.full_name AS approved_by,
       t.created_at, t.completed_at, t.remarks,
       i.item_name, ti.quantity_requested, ti.quantity_transferred, i.unit_of_measure
FROM stock_transfers t
         JOIN branches s ON s.branch_id = t.source_branch_id
         JOIN branches d ON d.branch_id = t.dest_branch_id
         JOIN users rq ON rq.user_id = t.requested_by_user_id
         LEFT JOIN users ap ON ap.user_id = t.approved_by_user_id
         JOIN stock_transfer_items ti ON ti.transfer_id = t.transfer_id
         JOIN items i ON i.item_id = ti.item_id
WHERE t.transfer_id = @t;

-- A3. Transfers by status (change the status value)
SELECT t.transfer_id, s.branch_name AS source, d.branch_name AS destination,
       i.item_name, ti.quantity_requested AS qty, t.created_at
FROM stock_transfers t
         JOIN branches s ON s.branch_id = t.source_branch_id
         JOIN branches d ON d.branch_id = t.dest_branch_id
         JOIN stock_transfer_items ti ON ti.transfer_id = t.transfer_id
         JOIN items i ON i.item_id = ti.item_id
WHERE t.status = 'PENDING'   -- PENDING | APPROVED | IN_TRANSIT | COMPLETED | REJECTED | CANCELLED
ORDER BY t.created_at;

-- A4. Pending transfers (awaiting approval)
SELECT t.transfer_id, s.branch_name AS source, d.branch_name AS destination,
       i.item_name, ti.quantity_requested AS qty, t.created_at, t.remarks
FROM stock_transfers t
         JOIN branches s ON s.branch_id = t.source_branch_id
         JOIN branches d ON d.branch_id = t.dest_branch_id
         JOIN stock_transfer_items ti ON ti.transfer_id = t.transfer_id
         JOIN items i ON i.item_id = ti.item_id
WHERE t.status = 'PENDING'
ORDER BY t.transfer_id;

-- A5. Active transfers (approved or in transit, not yet completed)
SELECT t.transfer_id, s.branch_name AS source, d.branch_name AS destination,
       i.item_name, ti.quantity_requested AS qty, t.status
FROM stock_transfers t
         JOIN branches s ON s.branch_id = t.source_branch_id
         JOIN branches d ON d.branch_id = t.dest_branch_id
         JOIN stock_transfer_items ti ON ti.transfer_id = t.transfer_id
         JOIN items i ON i.item_id = ti.item_id
WHERE t.status IN ('APPROVED','IN_TRANSIT')
ORDER BY t.transfer_id;

-- A6. Completed transfers
SELECT t.transfer_id, s.branch_name AS source, d.branch_name AS destination,
       i.item_name, ti.quantity_transferred AS qty, t.completed_at
FROM stock_transfers t
         JOIN branches s ON s.branch_id = t.source_branch_id
         JOIN branches d ON d.branch_id = t.dest_branch_id
         JOIN stock_transfer_items ti ON ti.transfer_id = t.transfer_id
         JOIN items i ON i.item_id = ti.item_id
WHERE t.status = 'COMPLETED'
ORDER BY t.completed_at;

-- A7. Rejected and cancelled transfers
SELECT t.transfer_id, s.branch_name AS source, d.branch_name AS destination,
       i.item_name, ti.quantity_requested AS qty, t.status, t.remarks
FROM stock_transfers t
         JOIN branches s ON s.branch_id = t.source_branch_id
         JOIN branches d ON d.branch_id = t.dest_branch_id
         JOIN stock_transfer_items ti ON ti.transfer_id = t.transfer_id
         JOIN items i ON i.item_id = ti.item_id
WHERE t.status IN ('REJECTED','CANCELLED')
ORDER BY t.transfer_id;

-- =====================================================
-- B. PER-BRANCH VIEWS
-- =====================================================

-- B1. Outgoing transfers from a branch
SET @b = 1;
SELECT t.transfer_id, d.branch_name AS destination, i.item_name,
       ti.quantity_requested, ti.quantity_transferred, t.status, t.created_at
FROM stock_transfers t
         JOIN branches d ON d.branch_id = t.dest_branch_id
         JOIN stock_transfer_items ti ON ti.transfer_id = t.transfer_id
         JOIN items i ON i.item_id = ti.item_id
WHERE t.source_branch_id = @b
ORDER BY t.created_at DESC;

-- B2. Incoming transfers to a branch
SET @b = 2;
SELECT t.transfer_id, s.branch_name AS source, i.item_name,
       ti.quantity_requested, ti.quantity_transferred, t.status, t.created_at
FROM stock_transfers t
         JOIN branches s ON s.branch_id = t.source_branch_id
         JOIN stock_transfer_items ti ON ti.transfer_id = t.transfer_id
         JOIN items i ON i.item_id = ti.item_id
WHERE t.dest_branch_id = @b
ORDER BY t.created_at DESC;

-- B3. All transfers involving a branch (either direction)
SET @b = 3;
SELECT t.transfer_id,
       CASE WHEN t.source_branch_id = @b THEN 'OUT' ELSE 'IN' END AS direction,
       s.branch_name AS source, d.branch_name AS destination,
       i.item_name, ti.quantity_requested AS qty, t.status
FROM stock_transfers t
         JOIN branches s ON s.branch_id = t.source_branch_id
         JOIN branches d ON d.branch_id = t.dest_branch_id
         JOIN stock_transfer_items ti ON ti.transfer_id = t.transfer_id
         JOIN items i ON i.item_id = ti.item_id
WHERE @b IN (t.source_branch_id, t.dest_branch_id)
ORDER BY t.transfer_id;

-- B4. Pending requests a branch manager must approve (as source branch)
SET @b = 1;
SELECT t.transfer_id, d.branch_name AS requesting_branch, i.item_name,
       ti.quantity_requested AS qty, rq.full_name AS requested_by, t.created_at, t.remarks
FROM stock_transfers t
         JOIN branches d ON d.branch_id = t.dest_branch_id
         JOIN users rq ON rq.user_id = t.requested_by_user_id
         JOIN stock_transfer_items ti ON ti.transfer_id = t.transfer_id
         JOIN items i ON i.item_id = ti.item_id
WHERE t.source_branch_id = @b AND t.status = 'PENDING'
ORDER BY t.created_at;

-- B5. A branch's own pending requests (as destination)
SET @b = 2;
SELECT t.transfer_id, s.branch_name AS source, i.item_name,
       ti.quantity_requested AS qty, t.created_at
FROM stock_transfers t
         JOIN branches s ON s.branch_id = t.source_branch_id
         JOIN stock_transfer_items ti ON ti.transfer_id = t.transfer_id
         JOIN items i ON i.item_id = ti.item_id
WHERE t.dest_branch_id = @b AND t.status = 'PENDING'
ORDER BY t.created_at;

-- B6. Transfer history between two specific branches
SET @src = 1, @dst = 2;
SELECT t.transfer_id, i.item_name, ti.quantity_requested, ti.quantity_transferred,
       t.status, t.created_at
FROM stock_transfers t
         JOIN stock_transfer_items ti ON ti.transfer_id = t.transfer_id
         JOIN items i ON i.item_id = ti.item_id
WHERE t.source_branch_id = @src AND t.dest_branch_id = @dst
ORDER BY t.created_at;

-- =====================================================
-- C. FILTERS (ITEM, DATE, USER)
-- =====================================================

-- C1. Transfers of a specific item
SET @i = 101;
SELECT t.transfer_id, s.branch_name AS source, d.branch_name AS destination,
       ti.quantity_requested, ti.quantity_transferred, t.status
FROM stock_transfers t
         JOIN branches s ON s.branch_id = t.source_branch_id
         JOIN branches d ON d.branch_id = t.dest_branch_id
         JOIN stock_transfer_items ti ON ti.transfer_id = t.transfer_id
WHERE ti.item_id = @i
ORDER BY t.transfer_id;

-- C2. Transfers by category
SELECT c.category_name, t.transfer_id, i.item_name, ti.quantity_requested, t.status
FROM stock_transfers t
         JOIN stock_transfer_items ti ON ti.transfer_id = t.transfer_id
         JOIN items i ON i.item_id = ti.item_id
         JOIN categories c ON c.category_id = i.category_id
ORDER BY c.category_name, t.transfer_id;

-- C3. Transfers created within a date range (end date exclusive)
SET @s = '2026-11-05', @e = '2026-11-09';
SELECT t.transfer_id, s.branch_name AS source, d.branch_name AS destination,
       t.status, t.created_at
FROM stock_transfers t
         JOIN branches s ON s.branch_id = t.source_branch_id
         JOIN branches d ON d.branch_id = t.dest_branch_id
WHERE t.created_at >= @s AND t.created_at < @e
ORDER BY t.created_at;

-- C4. Transfers completed within a date range
SELECT t.transfer_id, s.branch_name AS source, d.branch_name AS destination, t.completed_at
FROM stock_transfers t
         JOIN branches s ON s.branch_id = t.source_branch_id
         JOIN branches d ON d.branch_id = t.dest_branch_id
WHERE t.status = 'COMPLETED' AND t.completed_at >= @s AND t.completed_at < @e
ORDER BY t.completed_at;

-- C5. Transfers requested by a user
SET @u = 10;
SELECT t.transfer_id, s.branch_name AS source, d.branch_name AS destination,
       t.status, t.created_at
FROM stock_transfers t
         JOIN branches s ON s.branch_id = t.source_branch_id
         JOIN branches d ON d.branch_id = t.dest_branch_id
WHERE t.requested_by_user_id = @u
ORDER BY t.created_at;

-- C6. Transfers approved by a user
SET @u = 6;
SELECT t.transfer_id, s.branch_name AS source, d.branch_name AS destination,
       t.status, t.created_at
FROM stock_transfers t
         JOIN branches s ON s.branch_id = t.source_branch_id
         JOIN branches d ON d.branch_id = t.dest_branch_id
WHERE t.approved_by_user_id = @u
ORDER BY t.created_at;

-- C7. Transfers with remarks
SELECT transfer_id, status, remarks
FROM stock_transfers
WHERE remarks IS NOT NULL
ORDER BY transfer_id;

-- C8. Search transfers by remarks keyword
SELECT transfer_id, status, remarks
FROM stock_transfers
WHERE remarks LIKE '%shortage%';

-- =====================================================
-- D. COUNTS AND TOTALS
-- =====================================================

-- D1. Number of transfers per status
SELECT status, COUNT(*) AS total
FROM stock_transfers
GROUP BY status
ORDER BY total DESC;

-- D2. Transfers sent and received per branch
SELECT b.branch_id, b.branch_name,
       (SELECT COUNT(*) FROM stock_transfers x WHERE x.source_branch_id = b.branch_id) AS sent,
       (SELECT COUNT(*) FROM stock_transfers x WHERE x.dest_branch_id = b.branch_id)   AS received
FROM branches b
ORDER BY b.branch_id;

-- D3. Transfer routes by frequency (source -> destination)
SELECT s.branch_name AS source, d.branch_name AS destination, COUNT(*) AS total_transfers
FROM stock_transfers t
         JOIN branches s ON s.branch_id = t.source_branch_id
         JOIN branches d ON d.branch_id = t.dest_branch_id
GROUP BY s.branch_name, d.branch_name
ORDER BY total_transfers DESC;

-- D4. Total quantity transferred per item (completed only)
SELECT i.item_id, i.item_name, SUM(ti.quantity_transferred) AS total_transferred, i.unit_of_measure
FROM stock_transfer_items ti
         JOIN stock_transfers t ON t.transfer_id = ti.transfer_id
         JOIN items i ON i.item_id = ti.item_id
WHERE t.status = 'COMPLETED'
GROUP BY i.item_id, i.item_name, i.unit_of_measure
ORDER BY total_transferred DESC;

-- D5. Total quantity requested per item (all statuses)
SELECT i.item_name, SUM(ti.quantity_requested) AS total_requested, i.unit_of_measure
FROM stock_transfer_items ti
         JOIN items i ON i.item_id = ti.item_id
GROUP BY i.item_id, i.item_name, i.unit_of_measure
ORDER BY total_requested DESC;

-- D6. Most active requesters
SELECT u.user_id, u.full_name, u.role, COUNT(*) AS requests
FROM stock_transfers t
         JOIN users u ON u.user_id = t.requested_by_user_id
GROUP BY u.user_id, u.full_name, u.role
ORDER BY requests DESC;

-- D7. Approver workload
SELECT u.user_id, u.full_name, COUNT(*) AS approvals
FROM stock_transfers t
         JOIN users u ON u.user_id = t.approved_by_user_id
GROUP BY u.user_id, u.full_name
ORDER BY approvals DESC;

-- D8. Transfers per month and status
SELECT DATE_FORMAT(created_at, '%Y-%m') AS month, status, COUNT(*) AS total
FROM stock_transfers
GROUP BY DATE_FORMAT(created_at, '%Y-%m'), status
ORDER BY month, status;

-- D9. Approval rate (approved/completed vs rejected/cancelled of decided requests)
SELECT
    SUM(status IN ('APPROVED','IN_TRANSIT','COMPLETED')) AS approved_or_beyond,
    SUM(status = 'REJECTED')  AS rejected,
    SUM(status = 'CANCELLED') AS cancelled,
    ROUND(100 * SUM(status IN ('APPROVED','IN_TRANSIT','COMPLETED'))
              / NULLIF(SUM(status <> 'PENDING'), 0), 2) AS approval_rate_pct
FROM stock_transfers;

-- =====================================================
-- E. FULFILLMENT AND TIMING
-- =====================================================

-- E1. Requested vs transferred (shortfall) for completed transfers
SELECT t.transfer_id, i.item_name, ti.quantity_requested, ti.quantity_transferred,
       ti.quantity_requested - ti.quantity_transferred AS shortfall
FROM stock_transfers t
         JOIN stock_transfer_items ti ON ti.transfer_id = t.transfer_id
         JOIN items i ON i.item_id = ti.item_id
WHERE t.status = 'COMPLETED'
ORDER BY shortfall DESC;

-- E2. Turnaround time of completed transfers (hours)
SELECT t.transfer_id, t.created_at, t.completed_at,
       TIMESTAMPDIFF(MINUTE, t.created_at, t.completed_at) AS minutes_to_complete,
       ROUND(TIMESTAMPDIFF(MINUTE, t.created_at, t.completed_at) / 60, 2) AS hours_to_complete
FROM stock_transfers t
WHERE t.status = 'COMPLETED'
ORDER BY hours_to_complete DESC;

-- E3. Average turnaround per route
SELECT s.branch_name AS source, d.branch_name AS destination,
       ROUND(AVG(TIMESTAMPDIFF(MINUTE, t.created_at, t.completed_at)) / 60, 2) AS avg_hours
FROM stock_transfers t
         JOIN branches s ON s.branch_id = t.source_branch_id
         JOIN branches d ON d.branch_id = t.dest_branch_id
WHERE t.status = 'COMPLETED'
GROUP BY s.branch_name, d.branch_name;

-- E4. How long open transfers have been waiting (as of @today)
SELECT t.transfer_id, t.status, t.created_at,
       TIMESTAMPDIFF(HOUR, t.created_at, CONCAT(@today, ' 23:59:59')) AS hours_open
FROM stock_transfers t
WHERE t.status IN ('PENDING','APPROVED','IN_TRANSIT')
ORDER BY hours_open DESC;

-- E5. Pending transfers older than 24 hours (stale requests)
SELECT t.transfer_id, t.created_at, t.remarks
FROM stock_transfers t
WHERE t.status = 'PENDING'
  AND t.created_at < DATE_SUB(CONCAT(@today, ' 23:59:59'), INTERVAL 24 HOUR);

-- E6. Approved transfers not yet shipped (approved, no transfer_out logged)
SELECT t.transfer_id, s.branch_name AS source, d.branch_name AS destination, t.created_at
FROM stock_transfers t
         JOIN branches s ON s.branch_id = t.source_branch_id
         JOIN branches d ON d.branch_id = t.dest_branch_id
WHERE t.status = 'APPROVED'
  AND NOT EXISTS (SELECT 1 FROM stock_transactions x
                  WHERE x.transfer_id = t.transfer_id AND x.transaction_type = 'TRANSFER_OUT');

-- E7. In-transit transfers (shipped out, not yet received)
SELECT t.transfer_id, s.branch_name AS source, d.branch_name AS destination,
       i.item_name, -x.quantity_delta AS qty_shipped, x.transaction_timestamp AS shipped_at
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

-- =====================================================
-- F. STOCK LEDGER AND RECONCILIATION
-- =====================================================

-- F1. Stock transactions of one transfer
SET @t = 502;
SELECT x.transaction_id, b.branch_name, i.item_name, x.batch_id,
       x.transaction_type, x.quantity_delta, u.full_name AS done_by,
       x.transaction_timestamp, x.remarks
FROM stock_transactions x
         JOIN branches b ON b.branch_id = x.branch_id
         JOIN items i ON i.item_id = x.item_id
         JOIN users u ON u.user_id = x.user_id
WHERE x.transfer_id = @t
ORDER BY x.transaction_timestamp;

-- F2. All transfer-related stock movements
SELECT x.transaction_id, x.transfer_id, b.branch_name, i.item_name,
       x.transaction_type, x.quantity_delta, x.transaction_timestamp
FROM stock_transactions x
         JOIN branches b ON b.branch_id = x.branch_id
         JOIN items i ON i.item_id = x.item_id
WHERE x.transaction_type IN ('TRANSFER_OUT','TRANSFER_IN')
ORDER BY x.transaction_timestamp;

-- F3. Reconciliation: transfer items vs logged out/in quantities
SELECT t.transfer_id, t.status, ti.item_id, ti.quantity_transferred,
       COALESCE(SUM(CASE WHEN x.transaction_type = 'TRANSFER_OUT' THEN -x.quantity_delta END), 0) AS logged_out,
       COALESCE(SUM(CASE WHEN x.transaction_type = 'TRANSFER_IN'  THEN  x.quantity_delta END), 0) AS logged_in
FROM stock_transfers t
         JOIN stock_transfer_items ti ON ti.transfer_id = t.transfer_id
         LEFT JOIN stock_transactions x ON x.transfer_id = t.transfer_id AND x.item_id = ti.item_id
GROUP BY t.transfer_id, t.status, ti.item_id, ti.quantity_transferred
ORDER BY t.transfer_id;

-- F4. Mismatches only (completed transfers whose ledger does not match)
SELECT t.transfer_id, ti.item_id, ti.quantity_transferred,
       COALESCE(SUM(CASE WHEN x.transaction_type = 'TRANSFER_OUT' THEN -x.quantity_delta END), 0) AS logged_out,
       COALESCE(SUM(CASE WHEN x.transaction_type = 'TRANSFER_IN'  THEN  x.quantity_delta END), 0) AS logged_in
FROM stock_transfers t
         JOIN stock_transfer_items ti ON ti.transfer_id = t.transfer_id
         LEFT JOIN stock_transactions x ON x.transfer_id = t.transfer_id AND x.item_id = ti.item_id
WHERE t.status = 'COMPLETED'
GROUP BY t.transfer_id, ti.item_id, ti.quantity_transferred
HAVING logged_out <> ti.quantity_transferred OR logged_in <> ti.quantity_transferred;

-- F5. Net transfer position per branch and item (in minus out)
SELECT b.branch_name, i.item_name,
       SUM(CASE WHEN x.transaction_type = 'TRANSFER_IN'  THEN  x.quantity_delta ELSE 0 END) AS received,
       SUM(CASE WHEN x.transaction_type = 'TRANSFER_OUT' THEN -x.quantity_delta ELSE 0 END) AS sent,
       SUM(x.quantity_delta) AS net
FROM stock_transactions x
         JOIN branches b ON b.branch_id = x.branch_id
         JOIN items i ON i.item_id = x.item_id
WHERE x.transaction_type IN ('TRANSFER_IN','TRANSFER_OUT')
GROUP BY b.branch_name, i.item_name
ORDER BY b.branch_name, i.item_name;

-- F6. Batches created by transfers (batch numbers starting with TR-)
SELECT ib.batch_id, ib.batch_number, b.branch_name, i.item_name,
       ib.current_quantity, ib.cost_per_unit, ib.expiration_date, ib.received_date
FROM inventory_batches ib
         JOIN branch_inventory bi ON bi.branch_inventory_id = ib.branch_inventory_id
         JOIN branches b ON b.branch_id = bi.branch_id
         JOIN items i ON i.item_id = bi.item_id
WHERE ib.batch_number LIKE 'TR-%'
ORDER BY ib.received_date;

-- F7. Transfer ledger with batch and expiry info
SELECT x.transfer_id, b.branch_name, i.item_name, ib.batch_number,
       ib.expiration_date, x.transaction_type, x.quantity_delta
FROM stock_transactions x
         JOIN branches b ON b.branch_id = x.branch_id
         JOIN items i ON i.item_id = x.item_id
         LEFT JOIN inventory_batches ib ON ib.batch_id = x.batch_id
WHERE x.transfer_id IS NOT NULL
ORDER BY x.transfer_id, x.transaction_timestamp;

-- F8. Transfers whose items are expiring within 3 days at the destination
SELECT t.transfer_id, d.branch_name AS destination, i.item_name, ib.batch_number,
       ib.current_quantity, ib.expiration_date,
       DATEDIFF(ib.expiration_date, @today) AS days_left
FROM stock_transfers t
         JOIN branches d ON d.branch_id = t.dest_branch_id
         JOIN stock_transactions x ON x.transfer_id = t.transfer_id AND x.transaction_type = 'TRANSFER_IN'
         JOIN inventory_batches ib ON ib.batch_id = x.batch_id
         JOIN items i ON i.item_id = x.item_id
WHERE ib.current_quantity > 0
  AND ib.expiration_date BETWEEN @today AND DATE_ADD(@today, INTERVAL 3 DAY);

-- =====================================================
-- G. VALIDATION AND DECISION SUPPORT
-- =====================================================

-- G1. Can the source branch fulfil each pending transfer?
SELECT t.transfer_id, s.branch_name AS source, i.item_name,
       ti.quantity_requested AS requested,
       COALESCE(bi.total_quantity, 0) AS source_stock,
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

-- G2. Would the transfer push the source below its reorder threshold?
SELECT t.transfer_id, s.branch_name AS source, i.item_name,
       bi.total_quantity AS source_stock, ti.quantity_requested,
       bi.total_quantity - ti.quantity_requested AS stock_after,
       i.reorder_threshold,
       (bi.total_quantity - ti.quantity_requested) < i.reorder_threshold AS goes_below_threshold
FROM stock_transfers t
         JOIN stock_transfer_items ti ON ti.transfer_id = t.transfer_id
         JOIN items i ON i.item_id = ti.item_id
         JOIN branches s ON s.branch_id = t.source_branch_id
         JOIN (SELECT bi.branch_id, bi.item_id,
                      COALESCE(SUM(ib.current_quantity), 0) AS total_quantity
               FROM branch_inventory bi
                        LEFT JOIN inventory_batches ib
                                  ON ib.branch_inventory_id = bi.branch_inventory_id
               GROUP BY bi.branch_id, bi.item_id) bi
              ON bi.branch_id = t.source_branch_id AND bi.item_id = ti.item_id
WHERE t.status = 'PENDING';

-- G3. Does the destination actually need the item? (destination stock vs threshold)
SELECT t.transfer_id, d.branch_name AS destination, i.item_name,
       COALESCE(bi.total_quantity, 0) AS dest_stock, i.reorder_threshold,
       ti.quantity_requested,
       COALESCE(bi.total_quantity, 0) <= i.reorder_threshold AS dest_is_low
FROM stock_transfers t
         JOIN stock_transfer_items ti ON ti.transfer_id = t.transfer_id
         JOIN items i ON i.item_id = ti.item_id
         JOIN branches d ON d.branch_id = t.dest_branch_id
         LEFT JOIN (SELECT bi.branch_id, bi.item_id,
                           COALESCE(SUM(ib.current_quantity), 0) AS total_quantity
                    FROM branch_inventory bi
                             LEFT JOIN inventory_batches ib
                                       ON ib.branch_inventory_id = bi.branch_inventory_id
                    GROUP BY bi.branch_id, bi.item_id) bi
                   ON bi.branch_id = t.dest_branch_id AND bi.item_id = ti.item_id
WHERE t.status = 'PENDING';

-- G4. Low-stock items in a branch with branches that can donate
SET @b = 2;
SELECT i.item_name, my.total_quantity AS my_stock, i.reorder_threshold,
       donor.branch_name AS donor_branch, donor_stock.total_quantity AS donor_stock,
       donor_stock.total_quantity - i.reorder_threshold AS donor_surplus
FROM branch_inventory my_bi
         JOIN items i ON i.item_id = my_bi.item_id
         JOIN (SELECT bi.branch_inventory_id,
                      COALESCE(SUM(ib.current_quantity), 0) AS total_quantity
               FROM branch_inventory bi
                        LEFT JOIN inventory_batches ib
                                  ON ib.branch_inventory_id = bi.branch_inventory_id
               GROUP BY bi.branch_inventory_id) my
              ON my.branch_inventory_id = my_bi.branch_inventory_id
         JOIN branch_inventory donor_bi
              ON donor_bi.item_id = my_bi.item_id AND donor_bi.branch_id <> @b
         JOIN (SELECT bi.branch_inventory_id,
                      COALESCE(SUM(ib.current_quantity), 0) AS total_quantity
               FROM branch_inventory bi
                        LEFT JOIN inventory_batches ib
                                  ON ib.branch_inventory_id = bi.branch_inventory_id
               GROUP BY bi.branch_inventory_id) donor_stock
              ON donor_stock.branch_inventory_id = donor_bi.branch_inventory_id
         JOIN branches donor ON donor.branch_id = donor_bi.branch_id
WHERE my_bi.branch_id = @b
  AND my.total_quantity <= i.reorder_threshold
  AND donor_stock.total_quantity > i.reorder_threshold
ORDER BY i.item_name, donor_surplus DESC;

-- G5. Duplicate open requests (same route and item already pending/approved/in transit)
SELECT t.source_branch_id, t.dest_branch_id, ti.item_id, COUNT(*) AS open_requests
FROM stock_transfers t
         JOIN stock_transfer_items ti ON ti.transfer_id = t.transfer_id
WHERE t.status IN ('PENDING','APPROVED','IN_TRANSIT')
GROUP BY t.source_branch_id, t.dest_branch_id, ti.item_id
HAVING COUNT(*) > 1;

-- G6. Approval integrity: approver is not the requester
SELECT t.transfer_id, t.requested_by_user_id, t.approved_by_user_id
FROM stock_transfers t
WHERE t.approved_by_user_id = t.requested_by_user_id;

-- G7. Approver role/branch check (approver should be admin or the source branch manager)
SELECT t.transfer_id, t.status, ap.full_name AS approver, ap.role, ap.branch_id AS approver_branch,
       t.source_branch_id,
       CASE WHEN ap.role = 'ADMIN' OR (ap.role = 'BRANCH_MANAGER' AND ap.branch_id = t.source_branch_id)
                THEN 'OK' ELSE 'CHECK' END AS approval_check
FROM stock_transfers t
         JOIN users ap ON ap.user_id = t.approved_by_user_id;

-- G8. Approver is not the source-branch manager (flags cross-branch approvals)
SELECT t.transfer_id, t.source_branch_id, t.dest_branch_id, ap.full_name AS approver,
       ap.branch_id AS approver_branch
FROM stock_transfers t
         JOIN users ap ON ap.user_id = t.approved_by_user_id
WHERE ap.branch_id <> t.source_branch_id;

-- G9. Requester's branch vs destination branch
SELECT t.transfer_id, rq.full_name AS requested_by, rq.role,
       rq.branch_id AS requester_branch, t.dest_branch_id,
       rq.branch_id <=> t.dest_branch_id AS requester_in_dest_branch
FROM stock_transfers t
    JOIN users rq ON rq.user_id = t.requested_by_user_id;

-- G10. Transfers with items but no logged stock movement (completed/in transit)
SELECT t.transfer_id, t.status
FROM stock_transfers t
WHERE t.status IN ('IN_TRANSIT','COMPLETED')
  AND NOT EXISTS (SELECT 1 FROM stock_transactions x WHERE x.transfer_id = t.transfer_id);

-- G11. Transfers with no items
SELECT t.transfer_id, t.status
FROM stock_transfers t
         LEFT JOIN stock_transfer_items ti ON ti.transfer_id = t.transfer_id
WHERE ti.transfer_item_id IS NULL;

-- =====================================================
-- H. DASHBOARD / SUMMARY
-- =====================================================

-- H1. Branch transfer summary
SELECT b.branch_name,
       COALESCE(SUM(t.source_branch_id = b.branch_id AND t.status = 'COMPLETED'), 0) AS sent_completed,
       COALESCE(SUM(t.dest_branch_id   = b.branch_id AND t.status = 'COMPLETED'), 0) AS received_completed,
       COALESCE(SUM(t.source_branch_id = b.branch_id AND t.status = 'PENDING'), 0)   AS pending_to_approve,
       COALESCE(SUM(t.dest_branch_id   = b.branch_id AND t.status = 'PENDING'), 0)   AS my_pending_requests
FROM branches b
         LEFT JOIN stock_transfers t ON b.branch_id IN (t.source_branch_id, t.dest_branch_id)
GROUP BY b.branch_id, b.branch_name
ORDER BY b.branch_id;

-- H2. Status pipeline per branch pair
SELECT s.branch_name AS source, d.branch_name AS destination,
       SUM(t.status = 'PENDING')    AS pending,
       SUM(t.status = 'APPROVED')   AS approved,
       SUM(t.status = 'IN_TRANSIT') AS in_transit,
       SUM(t.status = 'COMPLETED')  AS completed,
       SUM(t.status = 'REJECTED')   AS rejected,
       SUM(t.status = 'CANCELLED')  AS cancelled
FROM stock_transfers t
         JOIN branches s ON s.branch_id = t.source_branch_id
         JOIN branches d ON d.branch_id = t.dest_branch_id
GROUP BY s.branch_name, d.branch_name;

-- H3. Latest transfer per branch
SELECT b.branch_name, MAX(t.created_at) AS latest_transfer
FROM branches b
         LEFT JOIN stock_transfers t ON b.branch_id IN (t.source_branch_id, t.dest_branch_id)
GROUP BY b.branch_id, b.branch_name;

-- H4. Branches with no transfer activity
SELECT b.branch_id, b.branch_name
FROM branches b
WHERE NOT EXISTS (SELECT 1 FROM stock_transfers t
                  WHERE b.branch_id IN (t.source_branch_id, t.dest_branch_id));

-- =====================================================
-- I. DATA CHANGES (modify data: run only when needed)
-- =====================================================

-- I1. Create a transfer request
START TRANSACTION;
INSERT INTO stock_transfers (source_branch_id, dest_branch_id, requested_by_user_id, remarks)
VALUES (1, 2, 10, 'Need more chicken for weekend');
SET @new_tid = LAST_INSERT_ID();
INSERT INTO stock_transfer_items (transfer_id, item_id, quantity_requested)
VALUES (@new_tid, 101, 10);
COMMIT;

-- I2. Approve a pending transfer
UPDATE stock_transfers
SET status = 'APPROVED', approved_by_user_id = 6
WHERE transfer_id = 508 AND status = 'PENDING';

-- I3. Reject a pending transfer
UPDATE stock_transfers
SET status = 'REJECTED', approved_by_user_id = 6, remarks = 'Insufficient stock'
WHERE transfer_id = 509 AND status = 'PENDING';

-- I4. Cancel a transfer (only before it ships)
UPDATE stock_transfers
SET status = 'CANCELLED'
WHERE transfer_id = 510 AND status IN ('PENDING','APPROVED');

-- I5. Mark an approved transfer as in transit (ship out from source)
START TRANSACTION;
SET @t = 507, @src = 2, @item = 103, @qty = 10, @batch = 314, @user = 10;
SET @ti = (SELECT transfer_item_id FROM stock_transfer_items
           WHERE transfer_id = @t AND item_id = @item);
UPDATE inventory_batches SET current_quantity = current_quantity - @qty WHERE batch_id = @batch;
INSERT INTO stock_transfer_item_batches (transfer_item_id, batch_id, quantity)
VALUES (@ti, @batch, @qty);
INSERT INTO stock_transactions (branch_id, item_id, batch_id, user_id, transaction_type, quantity_delta, remarks, transfer_id)
VALUES (@src, @item, @batch, @user, 'TRANSFER_OUT', -@qty, CONCAT('Transfer ', @t), @t);
UPDATE stock_transfers SET status = 'IN_TRANSIT' WHERE transfer_id = @t AND status = 'APPROVED';
COMMIT;

-- I6. Receive an in-transit transfer at the destination (complete it).
-- Any quantity not received is returned to the source batches recorded in
-- stock_transfer_item_batches via a TRANSFER_IN at the source branch.
START TRANSACTION;
SET @t = 506, @dst = 2, @item = 107, @qty = 3, @user = 10;
SET @ti = (SELECT transfer_item_id FROM stock_transfer_items
           WHERE transfer_id = @t AND item_id = @item);
SET @src_batch = (SELECT batch_id FROM stock_transfer_item_batches
                  WHERE transfer_item_id = @ti ORDER BY quantity DESC LIMIT 1);
INSERT INTO branch_inventory (branch_id, item_id)
SELECT @dst, @item
WHERE NOT EXISTS (SELECT 1 FROM branch_inventory WHERE branch_id = @dst AND item_id = @item);
SET @dbi = (SELECT branch_inventory_id FROM branch_inventory WHERE branch_id = @dst AND item_id = @item);
UPDATE stock_transfer_items SET quantity_transferred = @qty
WHERE transfer_id = @t AND item_id = @item;
INSERT INTO inventory_batches (branch_inventory_id, batch_number, current_quantity, cost_per_unit, expiration_date)
SELECT @dbi, CONCAT('TR-', @t, '-', @item), @qty, cost_per_unit, expiration_date
FROM inventory_batches WHERE batch_id = @src_batch;
SET @new_batch = LAST_INSERT_ID();
INSERT INTO stock_transactions (branch_id, item_id, batch_id, user_id, transaction_type, quantity_delta, remarks, transfer_id)
VALUES (@dst, @item, @new_batch, @user, 'TRANSFER_IN', @qty, CONCAT('Transfer ', @t), @t);
UPDATE stock_transfers SET status = 'COMPLETED', completed_at = NOW()
WHERE transfer_id = @t AND status = 'IN_TRANSIT';
COMMIT;

-- I7. Edit the requested quantity of a pending transfer
UPDATE stock_transfer_items ti
    JOIN stock_transfers t ON t.transfer_id = ti.transfer_id
    SET ti.quantity_requested = 12
WHERE ti.transfer_id = 508 AND ti.item_id = 101 AND t.status = 'PENDING';

-- I8. Add an item to a pending transfer
INSERT INTO stock_transfer_items (transfer_id, item_id, quantity_requested)
SELECT 508, 102, 5
FROM stock_transfers WHERE transfer_id = 508 AND status = 'PENDING';

-- I9. Remove an item from a pending transfer
DELETE ti FROM stock_transfer_items ti
JOIN stock_transfers t ON t.transfer_id = ti.transfer_id
WHERE ti.transfer_id = 508 AND ti.item_id = 102 AND t.status = 'PENDING';
