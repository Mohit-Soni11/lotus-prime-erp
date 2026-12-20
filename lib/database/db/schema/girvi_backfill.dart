part of '../app_database.dart';

extension _GirviBackfill on AppDatabase {
  Future<void> _ensureGirviPaymentReceiptIndex() async {
    try {
      await customStatement('''
        UPDATE "girvi_payments"
        SET "receipt_no" = "receipt_no" || '-DUP-' || "id"
        WHERE "receipt_no" IS NOT NULL
          AND "id" NOT IN (
            SELECT MIN("id")
            FROM "girvi_payments"
            WHERE "receipt_no" IS NOT NULL
            GROUP BY "receipt_no"
          )
      ''');
      await customStatement('''
        CREATE UNIQUE INDEX IF NOT EXISTS "idx_girvi_pay_receipt_no_unique"
        ON "girvi_payments" ("receipt_no")
        WHERE "receipt_no" IS NOT NULL
      ''');
    } catch (error) {
      AppLogger.warning(
        'Girvi payment receipt uniqueness safeguard skipped: $error',
      );
    }
  }

  Future<void> _backfillGirviStructuredDetails() async {
    await customStatement('''
      INSERT INTO "girvi_loan_items" (
        "girvi_id",
        "serial_no",
        "item_name",
        "metal_type",
        "purity",
        "purity_factor",
        "pieces",
        "huid_number",
        "gross_weight",
        "less_weight",
        "net_weight",
        "is_legacy"
      )
      SELECT
        loan."id",
        1,
        loan."item_description",
        loan."metal_type",
        loan."metal_purity",
        CASE loan."metal_purity"
          WHEN '24K' THEN 0.999
          WHEN '22K' THEN 0.916
          WHEN '18K' THEN 0.750
          WHEN '14K' THEN 0.585
          WHEN '999' THEN 0.999
          WHEN '925' THEN 0.925
          WHEN '800' THEN 0.800
          ELSE 0.0
        END,
        loan."item_count",
        loan."huid_number",
        loan."gross_weight",
        loan."stone_weight",
        loan."net_weight",
        1
      FROM "girvi_loans" AS loan
      WHERE NOT EXISTS (
        SELECT 1
        FROM "girvi_loan_items" AS item
        WHERE item."girvi_id" = loan."id"
      )
    ''');

    await customStatement('''
      INSERT INTO "girvi_item_photos" (
        "item_id",
        "file_path",
        "sort_order",
        "is_legacy"
      )
      SELECT
        item."id",
        loan."item_photo_path",
        1,
        1
      FROM "girvi_loans" AS loan
      INNER JOIN "girvi_loan_items" AS item
        ON item."girvi_id" = loan."id" AND item."serial_no" = 1
      WHERE loan."item_photo_path" IS NOT NULL
        AND TRIM(loan."item_photo_path") <> ''
        AND NOT EXISTS (
          SELECT 1
          FROM "girvi_item_photos" AS photo
          WHERE photo."item_id" = item."id"
        )
    ''');

    await customStatement('''
      INSERT INTO "girvi_disbursements" (
        "girvi_id",
        "sequence_no",
        "mode",
        "display_label",
        "amount",
        "details",
        "is_legacy"
      )
      SELECT
        loan."id",
        1,
        'LEGACY',
        loan."disbursement_mode",
        loan."loan_amount",
        loan."disbursement_mode",
        1
      FROM "girvi_loans" AS loan
      WHERE NOT EXISTS (
        SELECT 1
        FROM "girvi_disbursements" AS entry
        WHERE entry."girvi_id" = loan."id"
      )
    ''');
  }
}
