/// Non-unique indexes keep historical exceptions readable for reconciliation.
/// Only new links or changes of identity are rejected.
final bookingGuards = [
  'CREATE INDEX IF NOT EXISTS idx_bill_source_order ON bills(source_advance_order_id)',
  for (final event in ['INSERT', 'UPDATE OF source_advance_order_id'])
    '''
    CREATE TRIGGER IF NOT EXISTS guard_bill_order_${event == 'INSERT' ? 'insert' : 'update'}
    BEFORE $event ON bills
    WHEN NEW.source_advance_order_id IS NOT NULL
      ${event == 'INSERT' ? '' : 'AND OLD.source_advance_order_id IS NOT NEW.source_advance_order_id'}
      AND EXISTS (SELECT 1 FROM bills WHERE source_advance_order_id = NEW.source_advance_order_id)
    BEGIN SELECT RAISE(ABORT, 'Booking already linked to an invoice'); END
    '''
];

final transferGuards = [
  'CREATE INDEX IF NOT EXISTS idx_transfer_post ON stock_movements(source_type, source_number, source_id, movement_type)',
  for (final event in [
    'INSERT',
    'UPDATE OF source_type, source_number, source_id, movement_type'
  ])
    '''
    CREATE TRIGGER IF NOT EXISTS guard_transfer_${event == 'INSERT' ? 'insert' : 'update'}
    BEFORE $event ON stock_movements
    WHEN NEW.source_type = 'STOCK_TRANSFER'
      AND NEW.movement_type IN ('TRANSFER_IN','TRANSFER_CANCEL','TRANSFER_OUT')
      AND EXISTS (
        SELECT 1 FROM stock_movements m
        WHERE m.source_type = NEW.source_type AND m.source_number = NEW.source_number
          AND m.source_id = NEW.source_id
          ${event == 'INSERT' ? '' : 'AND m.id <> OLD.id'}
          AND (m.movement_type = NEW.movement_type OR
            (NEW.movement_type IN ('TRANSFER_IN','TRANSFER_CANCEL')
              AND m.movement_type IN ('TRANSFER_IN','TRANSFER_CANCEL')))
      )
    BEGIN SELECT RAISE(ABORT, 'Transfer movement already recorded'); END
    '''
];
