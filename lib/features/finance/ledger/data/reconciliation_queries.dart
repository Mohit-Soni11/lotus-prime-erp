// Only posted entries count. Digital shadow entries in the cash book are
// excluded in the same way as the Day Book.
const _receipts = '''
WITH receipts AS (
 SELECT reference_id ref, reference_type kind, category, 'CASH' mode,
   CAST(ROUND(amount*100) AS INTEGER) paise
 FROM cash_transactions WHERE is_voided=0 AND type='INCOME' AND payment_mode='CASH'
 UNION ALL
 SELECT reference_id, reference_type, category, payment_mode,
   CAST(ROUND(amount*100) AS INTEGER)
 FROM bank_transactions WHERE is_voided=0 AND type='CREDIT'
)
''';

const invoiceChecks = '''
$_receipts,
posted AS (
 SELECT CASE
   WHEN category='DUE_COLLECTION' AND instr(ref,'#DUE#')>0
     THEN substr(ref,1,instr(ref,'#DUE#')-1)
   WHEN substr(ref,-length(mode)-1)='#'||mode THEN substr(ref,1,length(ref)-length(mode)-1)
   ELSE ref END bill_no, mode, category, paise
 FROM receipts WHERE kind='BILL' AND category IN ('SALE','SALE_PAYMENT','DUE_COLLECTION')
), totals AS (
 SELECT bill_no,
   SUM(CASE WHEN category<>'DUE_COLLECTION' AND mode='CASH' THEN paise ELSE 0 END) cash,
   SUM(CASE WHEN category<>'DUE_COLLECTION' AND mode='UPI' THEN paise ELSE 0 END) upi,
   SUM(CASE WHEN category<>'DUE_COLLECTION' AND mode='CARD' THEN paise ELSE 0 END) card,
   SUM(paise) paid
 FROM posted GROUP BY bill_no
)
SELECT 'Invoice payment mismatch' issue,b.bill_no ref FROM bills b
LEFT JOIN totals t ON t.bill_no=b.bill_no WHERE b.status='ACTIVE' AND (
 ROUND(b.cash_paid*100)<>COALESCE(t.cash,0) OR ROUND(b.upi_paid*100)<>COALESCE(t.upi,0)
 OR ROUND(b.card_paid*100)<>COALESCE(t.card,0)
 OR ROUND(b.paid_amount*100)<>COALESCE(t.paid,0)+ROUND(b.advance_paid*100))
UNION ALL
SELECT 'Receipt without invoice',t.bill_no FROM totals t
LEFT JOIN bills b ON b.bill_no=t.bill_no WHERE b.id IS NULL
UNION ALL
SELECT 'Balance or payment status mismatch',bill_no FROM bills
WHERE status='ACTIVE' AND (
 ROUND(due_amount*100)<>MAX(0,ROUND(final_amount*100)-ROUND(paid_amount*100))
 OR (ROUND(due_amount*100)>0 AND payment_status IN ('PAID','COMPLETE','SETTLED','COMPLETED'))
 OR (ROUND(due_amount*100)=0 AND payment_status IN ('PARTIAL','DUE','UNPAID')))
''';

const bookingChecks = '''
$_receipts,
tenders AS (
 SELECT ref,SUM(paise) paid,
 SUM(CASE WHEN mode='CASH' THEN paise ELSE 0 END) cash,
 SUM(CASE WHEN mode='UPI' THEN paise ELSE 0 END) upi,
 SUM(CASE WHEN mode='CARD' THEN paise ELSE 0 END) card
 FROM receipts WHERE kind='ORDER' GROUP BY ref
), applied AS (
 SELECT source_advance_order_id oid,COUNT(*) uses,SUM(ROUND(advance_paid*100)) credit
 FROM bills WHERE source_advance_order_id IS NOT NULL AND status NOT IN ('CANCELLED','VOIDED')
 GROUP BY source_advance_order_id
), available AS (
 SELECT order_id,SUM(ROUND(amount_paid*100)) credit FROM order_advances GROUP BY order_id
)
SELECT 'Booking reused or credit mismatch' issue,COALESCE(o.order_no,CAST(a.oid AS TEXT)) ref FROM applied a
LEFT JOIN sales_orders o ON o.id=a.oid LEFT JOIN available v ON v.order_id=a.oid
WHERE a.uses>1 OR o.id IS NULL OR a.credit<>COALESCE(v.credit,0) OR o.status<>'DELIVERED'
UNION ALL
SELECT CASE WHEN s.receipt_id IS NULL AND COALESCE(t.paid,0)<ROUND(a.amount_paid*100)
 THEN 'Legacy advance - check metal credit' ELSE 'Advance receipt mismatch' END,
 o.order_no||' / '||a.id
FROM order_advances a JOIN sales_orders o ON o.id=a.order_id
LEFT JOIN tenders t ON t.ref=o.order_no||'#ADV#'||a.id
LEFT JOIN booking_receipt_splits s ON s.receipt_id=a.id
WHERE ROUND(a.amount_paid*100)<>COALESCE(t.paid,0)+COALESCE(s.metal_paise,0)
 OR s.cash_paise<>COALESCE(t.cash,0) OR s.upi_paise<>COALESCE(t.upi,0)
 OR s.card_paise<>COALESCE(t.card,0)
UNION ALL
SELECT 'Metal credit and purchase differ',s.booking_no
FROM (SELECT booking_no,SUM(metal_paise) metal FROM booking_receipt_splits GROUP BY booking_no) s
LEFT JOIN purchase_vouchers p ON p.payment_meta='BOOKING_ADVANCE_METAL|'||s.booking_no
GROUP BY s.booking_no HAVING s.metal<>COALESCE(SUM(ROUND(p.grand_total*100)),0)
''';

const transferChecks = '''
WITH moves AS (
 SELECT source_number number,source_id unit,
 SUM(movement_type='TRANSFER_OUT') sent,SUM(movement_type='TRANSFER_IN') received,
 SUM(movement_type='TRANSFER_CANCEL') cancelled,
 SUM(quantity_delta) quantity, SUM(ROUND(net_weight_delta*1000)) net_mg,
 SUM(ROUND(gross_weight_delta*1000)) gross_mg, SUM(ROUND(fine_weight_delta*1000)) fine_mg
 FROM stock_movements WHERE source_type='STOCK_TRANSFER' GROUP BY source_number,source_id
), lines AS (
 SELECT t.transfer_no number,t.status,l.stock_unit_id unit,l.net_weight,l.gross_weight,l.fine_weight
 FROM stock_transfers t JOIN stock_transfer_lines l ON l.transfer_id=t.id
)
SELECT 'Stock transfer mismatch' issue,l.number||' / '||l.unit ref
FROM lines l LEFT JOIN moves m ON m.number=l.number AND m.unit=CAST(l.unit AS TEXT)
WHERE m.sent IS NULL OR m.sent<>1 OR m.received<>(l.status='received')
 OR m.cancelled<>(l.status='cancelled') OR m.quantity<>-(l.status='in_transit')
 OR m.net_mg<>-ROUND(l.net_weight*1000)*(l.status='in_transit')
 OR m.gross_mg<>-ROUND(l.gross_weight*1000)*(l.status='in_transit')
 OR m.fine_mg<>-ROUND(l.fine_weight*1000)*(l.status='in_transit')
UNION ALL
SELECT 'Unlinked transfer movement',m.number||' / '||m.unit FROM moves m
LEFT JOIN lines l ON l.number=m.number AND CAST(l.unit AS TEXT)=m.unit WHERE l.unit IS NULL
UNION ALL
SELECT 'Transfer line count mismatch',t.transfer_no FROM stock_transfers t
LEFT JOIN stock_transfer_lines l ON l.transfer_id=t.id GROUP BY t.id HAVING COUNT(l.id)<>t.total_units
''';

const ledgerChecks = '''
SELECT 'Bank entry needs account' issue,t.txn_id ref FROM bank_transactions t
LEFT JOIN bank_accounts a ON a.id=t.account_id WHERE t.is_voided=0 AND a.id IS NULL
UNION ALL
SELECT 'Invalid bank amount',txn_id FROM bank_transactions
WHERE is_voided=0 AND (amount<0 OR ABS(amount*100-ROUND(amount*100))>0.00001)
UNION ALL
SELECT 'Invalid cash amount',txn_id FROM cash_transactions
WHERE is_voided=0 AND (amount<0 OR ABS(amount*100-ROUND(amount*100))>0.00001)
UNION ALL
SELECT 'Duplicate available HUID',UPPER(TRIM(huid)) FROM stock_item_units
WHERE TRIM(huid)<>'' AND LOWER(status)='available' GROUP BY UPPER(TRIM(huid)) HAVING COUNT(*)>1
''';
