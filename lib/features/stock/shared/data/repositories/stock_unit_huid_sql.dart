/// Joins purchase tags (ph) to the physical unit (u), including sold siblings.
/// Prefer an explicit assignment over purchase order. A single-unit pair can
/// own multiple tags, and older imports may only have a piece number.
const stockUnitHuidMatchSql = '''
  ph.stock_item_id = u.stock_item_id
  AND (u.purchase_voucher_item_id IS NULL
       OR ph.purchase_voucher_item_id = u.purchase_voucher_item_id)
  AND (
    TRIM(ph.huid) = TRIM(u.huid) COLLATE NOCASE
    OR (
      (ph.piece_no = u.piece_no OR NOT EXISTS (
        SELECT 1 FROM stock_item_units sibling
        WHERE sibling.stock_item_id = u.stock_item_id AND sibling.id <> u.id
      ))
      AND NOT EXISTS (
        SELECT 1 FROM stock_item_units assigned
        WHERE TRIM(assigned.huid) = TRIM(ph.huid) COLLATE NOCASE
          AND assigned.stock_item_id = u.stock_item_id AND assigned.id <> u.id
      )
    )
  )
''';

const stockUnitHuidListSql = '''
  (SELECT GROUP_CONCAT(tag, ', ') FROM (
    SELECT TRIM(ph.huid) AS tag FROM purchase_item_huids ph
    WHERE $stockUnitHuidMatchSql AND TRIM(ph.huid) <> ''
    ORDER BY ph.piece_no, ph.id
  ))
''';
