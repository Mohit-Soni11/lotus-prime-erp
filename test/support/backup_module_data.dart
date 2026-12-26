// Two committed states in the real schemas. All paths belong to the test PC.
import 'dart:io';

import 'package:drift/native.dart';
import 'package:lotus_erp/core/documents/issued_invoice_archive.dart';
import 'package:lotus_erp/database/db/app_database.dart';
import 'package:lotus_erp/features/business_day/data/business_day_repository.dart';
import 'package:lotus_erp/features/customer/category/data/customer_due_evidence_store.dart';
import 'package:lotus_erp/features/notifications/data/notification_state_repository.dart';
import 'package:lotus_erp/features/purchase/customer_metal_purchase/data/customer_metal_purchase_ledger_drift_repository.dart';
import 'package:lotus_erp/repositories/sales_orders/pos/sales_bill_edit_audit.dart';
import 'package:lotus_erp/database/local_database/shop_database_schema.dart';
import 'package:lotus_erp/features/settings/backup_restore/data/backup_locations.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart' as ffi;
import 'package:sqlite3/sqlite3.dart';

class BackupTestPc {
  BackupTestPc(this.home);
  final Directory home;
  late final data = Directory(p.join(home.path, 'Data'));
  late final locations = BackupLocations.forDirectories(
      documents: data,
      support: data,
      shop: data,
      root: Directory(p.join(home.path, 'Backups')));
  String path(String resource) =>
      locations.resources.singleWhere((r) => r.id == resource).path;
  Future<void> initialize({bool openModules = false}) async {
    await data.create(recursive: true);
    final db = AppDatabase.forTesting(NativeDatabase(File(path('business'))));
    try {
      await db.customSelect('SELECT 1').get();
      if (openModules) {
        await db.ensureStockTransferSchema();
        await db.ensureMarketRefillReportSchema();
        await db.ensureLowStockAlertSchema();
        await db.ensureGstFilingWorkflowSchema();
        await SalesBillEditAudit(db).ensureSchema();
        await CustomerDueEvidenceStore(db).ensureSchema();
        await NotificationStateRepository(db).apply('owner', []);
        await DriftCustomerMetalPurchaseLedgerRepository(db).fetchLedger();
        final day = DateTime(2026, 2, 1);
        await BusinessDayRepository(db).activeDay(day);
        await BusinessDayRepository(db).requestClosing(day);
      }
    } finally {
      await db.close();
    }
    ffi.sqfliteFfiInit();
    final shop = await ffi.databaseFactoryFfi.openDatabase(path('shop'),
        options: ffi.OpenDatabaseOptions(
            version: ShopDatabaseSchema.currentVersion,
            onCreate: ShopDatabaseSchema.create));
    await shop.close();
  }

  T use<T>(String resource, T Function(Database) fn) {
    final db = sqlite3.open(path(resource), mode: OpenMode.readWrite);
    try {
      db.execute('PRAGMA foreign_keys=ON');
      return fn(db);
    } finally {
      db.dispose();
    }
  }

  // Every application table must have an example. Fail if a new module is added
  // without including its data in the restore exercise.
  Map<String, List<List<Object?>>> snapshot() {
    final result = <String, List<List<Object?>>>{};
    for (final id in ['business', 'shop']) {
      use(id, (db) {
        if (db.select('PRAGMA integrity_check').single.values.single != 'ok' ||
            db.select('PRAGMA foreign_key_check').isNotEmpty) {
          throw StateError('Integrity check failed for $id');
        }
        for (final table in db.select(
            "SELECT name FROM sqlite_master WHERE type='table' AND name NOT GLOB 'sqlite_*'")) {
          final name = table['name'] as String;
          final rows = db.select('SELECT * FROM "$name" ORDER BY rowid');
          if (rows.isEmpty) throw StateError('Missing fixture for $name');
          result['$id.$name'] = [
            for (final row in rows)
              [
                for (final v in row.values)
                  if (v is String) v.replaceAll(data.path, '<DATA>') else v
              ]
          ];
        }
      });
    }
    return result;
  }

  String attachment(String resource, String name, String contents) {
    final file = File(p.join(path(resource), name));
    file.parent.createSync(recursive: true);
    file.writeAsStringSync(contents);
    return file.path;
  }

  void issued(IssuedInvoiceKind kind, int id, String number) {
    attachment(
        'issued_invoices',
        IssuedInvoiceArchive.relativePdfPath(kind, id, number),
        '%PDF-1.4\n$number\n%%EOF');
  }

  void seed() {
    issued(IssuedInvoiceKind.sales, 1, 'INV-1');
    issued(IssuedInvoiceKind.booking, 1, 'B-1');
    final photo = attachment('customer_media', 'customer.jpg', 'photo-v1');
    final item = attachment('girvi_item_photos', 'ring.jpg', 'pledged ring');
    final kyc = attachment('girvi_kyc_photos', 'id.jpg', 'kyc');
    final bill = attachment('supplier_bills', 'receipt.pdf', '%PDF-receipt');
    final logo = attachment('shop_identity', 'logo.png', 'test logo');
    final gst = attachment('shop_documents', 'gst.pdf', '%PDF-cert');
    attachment('girvi_documents', 'notice.pdf', '%PDF-notice');
    attachment('profile', 'owner.jpg', 'owner');
    attachment('captured_media', 'stock.jpg', 'stock');

    use('shop', (db) {
      db.execute("""
        INSERT INTO local_owner_account(id,uid,username,name,mobile,email,firebase_uid,recovery_google_subject,registration_company_name,created_at,updated_at)
          VALUES(1,'sample','owner@example.com','Owner','9000000001','owner@example.com','owner','subject','Test Shop','2026-01-01','2026-01-01');
        INSERT INTO shop_profile(tenant_id,display_name) VALUES('demo','Test Shop');
        INSERT INTO shop_address(tenant_id,city) VALUES('demo','Delhi');
        INSERT INTO shop_branding(tenant_id,website) VALUES('demo','example.com');
        INSERT INTO shop_bank_accounts(id,tenant_id,title) VALUES('bank','demo','Main');
        INSERT INTO shop_profile_finance_account_links VALUES('demo','bank',1);
      """);
      db.execute("UPDATE shop_profile SET logo_path=?", [logo]);
      db.execute(
          "INSERT INTO shop_tax_gst(tenant_id,gst_cert_path) VALUES('demo',?)",
          [gst]);
    });
    use('business', (db) {
      db.execute("""
      BEGIN;
      INSERT INTO customers(id,name,mobile) VALUES(1,'Ramesh','9000000002');
      INSERT INTO suppliers(id,business_name,mobile) VALUES(1,'Gold Trade','9000000003');
      INSERT INTO shop_profiles(shop_name,opening_cash_balance) VALUES('Test Shop',100000);
      INSERT INTO sales_orders(id,order_no,customer_id,item_name) VALUES(1,'B-1',1,'Ring');
      INSERT INTO order_advances(id,order_id,amount_paid) VALUES(1,1,2000);
      INSERT INTO booking_receipt_splits VALUES(1,'B-1',200000,0,0,0);
      INSERT INTO bills(id,bill_no,customer_id,customer_name,final_amount,paid_amount,cash_paid,due_amount,payment_status)
        VALUES(1,'INV-1',1,'Ramesh',10000,5000,5000,5000,'PARTIAL');
      INSERT INTO bill_items(id,bill_id,line_no,item_name,item_total) VALUES(1,1,1,'Bangle',11000);
      INSERT INTO bill_old_gold_items(bill_id,item_description,line_amount) VALUES(1,'Old gold',1000);
      UPDATE bills SET old_gold_deduction=1000,total_amount=11000;
      INSERT INTO bill_issue_snapshots(bill_id,final_amount,taxable_amount,cgst_amount,sgst_amount,igst_amount,issued_due,issued_at)
        VALUES(1,10000,10000,0,0,0,5000,1767225600);
      INSERT INTO bill_metal_payment_allocations(bill_id,metal,net_payable,cash_paid) VALUES(1,'Gold',10000,5000);
      INSERT INTO loans(loan_no,customer_id,item_desc,loan_amount) VALUES('L-1',1,'Legacy',900);
      INSERT INTO notifications(type,title,desc) VALUES('DUE','Collection','INV-1');
      INSERT INTO daily_rates(rate_date,gold24k,silver_rate_kg) VALUES(1767225600,10000,100000);
      INSERT INTO cash_transactions(id,txn_id,txn_date,type,category,amount) VALUES
        (1,'C1',1767225600,'IN','SALE',5000),(2,'C2',1767225600,'IN','ADVANCE',2000),
        (3,'C3',1767225600,'OUT','GIRVI',20000),(4,'C4',1767225600,'OUT','PURCHASE',80000);
      INSERT INTO bank_accounts(id,account_name,bank_name,account_number) VALUES(1,'Main','Test Bank','1234');
      INSERT INTO bank_transactions(txn_id,account_id,txn_date,type,category,amount) VALUES('T1',1,1767225600,'IN','DEPOSIT',4000);
      INSERT INTO stock_funding_entries(cash_transaction_id,metal_type,supplier_name,created_at) VALUES(4,'Gold','Gold Trade',1767225600);
      INSERT INTO girvi_loans(id,ticket_no,customer_id,item_description,loan_amount,interest_rate) VALUES(1,'G-1',1,'Ring',20000,1);
      INSERT INTO girvi_loan_items(id,girvi_id,serial_no,item_name,metal_type,purity) VALUES(1,1,1,'Ring','Gold','22K');
      INSERT INTO girvi_disbursements(girvi_id,sequence_no,mode,display_label,amount) VALUES(1,1,'CASH','Cash',20000);
      INSERT INTO girvi_notice_actions(id,girvi_id,action_type) VALUES(1,1,'NOTICE');
      INSERT INTO girvi_customer_responses(girvi_id,notice_action_id,response_kind,contact_channel,response_text) VALUES(1,1,'PROMISE','PHONE','Tomorrow');
      INSERT INTO girvi_notice_documents(girvi_id,notice_action_id,notice_stage,language,notice_text,document_hash) VALUES(1,1,1,'en','Reminder','notice');
      INSERT INTO girvi_interest_period_snapshots(girvi_id,period_sequence,period_from,period_to,interest_type,period_interest,created_at,updated_at)
        VALUES(1,1,1767225600,1769904000,'SIMPLE',200,1769904000,1769904000);
      INSERT INTO sales_billing_settings(metal) VALUES('Gold');
      INSERT INTO purchase_billing_settings(metal) VALUES('Silver');
      INSERT INTO girvi_billing_settings(girvi_prefix) VALUES('G');
      INSERT INTO shop_print_information_settings(tenant_id) VALUES('demo');
      INSERT INTO booking_advance_billing_settings(document_prefix) VALUES('B');
      INSERT INTO metal_rate_profiles(metal_key,profile_json) VALUES('gold','{"rate":10000}');
      INSERT INTO metal_rate_revisions(metal_key,revision,profile_json,source,effective_at) VALUES('gold',1,'{"rate":10000}','MANUAL',1767225600);
      INSERT INTO tax_gst_configs(legal_name) VALUES('Test Shop');
      INSERT INTO gold_stock_receipts(id,receipt_number,source,supplier_id,supplier_name,total_gross_weight_milligrams,total_fine_weight_milligrams,total_cost_paise,received_at)
        VALUES(1,'GR-1','SUPPLIER',1,'Gold Trade',10000,8000,8000000,1767225600);
      INSERT INTO gold_stock_receipt_lines(receipt_id,line_number,line_identifier,category,item_name,quantity,gross_weight_milligrams,stone_weight_milligrams,net_weight_milligrams,fine_weight_milligrams,purity_parts_per_thousand,rate_per_gram_paise,making_charge_paise,making_charge_method,metal_value_paise,making_value_paise,total_cost_paise)
        VALUES(1,1,'line-1','Gold','Ring',10,10000,0,10000,8000,800,1000000,0,'FLAT',8000000,0,8000000);
      INSERT INTO gold_receipt_settlements(receipt_id,sequence_number,settlement_method,amount_paise,settled_at) VALUES(1,1,'CASH',8000000,1767225600);
      INSERT INTO gold_receipt_audit_events(receipt_id,event_type,occurred_at) VALUES(1,'POSTED',1767225600);
      INSERT INTO purchase_vouchers(id,voucher_no,sequence_no,source_type,supplier_id,party_name,grand_total,total_paid,created_at) VALUES(1,'PV-1',1,'SUPPLIER',1,'Gold Trade',80000,80000,1767225600);
      INSERT INTO purchase_voucher_items(id,purchase_voucher_id,line_no,metal_type,item_description,quantity,created_at) VALUES(1,1,1,'Gold','Ring',10,1767225600);
      INSERT INTO stock_items(id,sku,item_name,category,sub_category,metal_type,quantity,supplier_id) VALUES(1,'SKU-1','Ring','Gold','Ring','Gold',10,1);
      INSERT INTO stock_movements(stock_item_id,movement_type,source_type,source_id,sku_snapshot,metal_type_snapshot,item_name_snapshot,quantity_delta,occurred_at)
        VALUES(1,'IN','PURCHASE',1,'SKU-1','Gold','Ring',10,1767225600);
      """);
      for (var i = 1; i <= 10; i++) {
        final huid = 'AB${i.toString().padLeft(4, '0')}';
        db.execute(
            "INSERT INTO purchase_item_huids(purchase_voucher_id,purchase_voucher_item_id,stock_item_id,line_no,piece_no,huid,created_at) VALUES(1,1,1,1,?,?,1767225600)",
            [i, huid]);
        db.execute(
            "INSERT INTO stock_item_units(id,stock_item_id,purchase_voucher_id,purchase_voucher_item_id,unit_code,piece_no,metal_type,item_name,huid,created_at) VALUES(?,1,1,1,?,?,'Gold','Ring',?,1767225600)",
            [i, 'TAG-$i', i, huid]);
      }
      db.execute(
          "UPDATE stock_item_units SET gross_weight=1,net_weight=1,purity_percent=80,actual_fine_weight=0.8,unit_cost=8000");
      db.execute("UPDATE customers SET profile_image_path=?", [photo]);
      db.execute("UPDATE girvi_loans SET id_proof_image_path=?", [kyc]);
      db.execute("INSERT INTO girvi_item_photos(item_id,file_path) VALUES(1,?)",
          [item]);
      db.execute(
          "INSERT INTO gold_receipt_attachments(receipt_id,storage_path,original_file_name,content_type) VALUES(1,?,'receipt.pdf','application/pdf')",
          [bill]);
      db.execute('COMMIT');
    });
  }

  void settleAndSell() {
    issued(IssuedInvoiceKind.sales, 2, 'INV-2');
    issued(IssuedInvoiceKind.returnVoucher, 1, 'RET-1');
    attachment('customer_media', 'customer.jpg', 'photo-v2');
    use('shop', (db) => db.execute("UPDATE shop_address SET city='Jaipur'"));
    use('business', (db) => db.execute("""
      BEGIN;
      UPDATE bills SET due_amount=0,paid_amount=10000,upi_paid=5000,payment_status='PAID' WHERE id=1;
      INSERT INTO bank_transactions(txn_id,account_id,txn_date,type,category,amount) VALUES('T2',1,1769904000,'IN','DUE',5000);
      UPDATE notifications SET is_read=1;
      UPDATE sales_orders SET status='DELIVERED';
      INSERT INTO bills(id,bill_no,customer_id,customer_name,final_amount,paid_amount,cash_paid,advance_paid,payment_status,source_advance_order_id,status)
        VALUES(2,'INV-2',1,'Ramesh',30000,30000,28000,2000,'PAID',1,'PARTIALLY_RETURNED');
      INSERT INTO bill_items(bill_id,line_no,item_name,quantity,item_total,linked_stock_item_id,linked_stock_unit_id)
        SELECT 2,id,'Ring',1,10000,1,id FROM stock_item_units WHERE id<=3;
      UPDATE stock_item_units SET status='Sold',sold_at=1769904000 WHERE id<=3;
      INSERT INTO stock_unit_status_events(stock_unit_id,stock_item_id,unit_code,previous_status,new_status,reason,source_type,created_at)
        SELECT id,1,unit_code,'Available','Sold','Invoice','SALE',1769904000 FROM stock_item_units WHERE id<=3;
      INSERT INTO return_vouchers(id,voucher_no,operation_type,source_type,source_id,source_number,customer_id,settlement_mode,return_value,refund_payable_amount,created_at)
        VALUES(1,'RET-1','RETURN','SALE',2,'INV-2',1,'REFUND',10000,10000,1769905000);
      INSERT INTO return_voucher_lines(return_voucher_id,source_type,source_id,source_number,source_line_no,stock_item_id,stock_unit_id,stock_disposition,metal_type,item_description,quantity,created_at)
        VALUES(1,'SALE',2,'INV-2',3,1,3,'RESTOCK','Gold','Ring',1,1769905000);
      INSERT INTO customer_refund_payables(customer_id,entry_type,source_type,source_reference,amount) VALUES(1,'PAYABLE','RETURN','RET-1',10000);
      UPDATE stock_item_units SET status='Available',sold_at=NULL WHERE id=3;
      INSERT INTO stock_unit_status_events(stock_unit_id,stock_item_id,unit_code,previous_status,new_status,reason,source_type,created_at)
        VALUES(3,1,'TAG-3','Sold','Available','Return','RETURN',1769905000);
      UPDATE stock_items SET quantity=8;
      INSERT INTO stock_movements(stock_item_id,movement_type,source_type,source_id,sku_snapshot,metal_type_snapshot,item_name_snapshot,quantity_delta,occurred_at)
        VALUES(1,'OUT','SALE',2,'SKU-1','Gold','Ring',-3,1769904000),(1,'IN','RETURN',1,'SKU-1','Gold','Ring',1,1769905000);
      INSERT INTO girvi_payments(girvi_id,amount,payment_type,principal_component,interest_component,balance_after) VALUES(1,20200,'RELEASE',20000,200,0);
      UPDATE girvi_loans SET status='RELEASED',release_principal=20000,release_interest=200,release_total_amount=20200;
      INSERT INTO cash_transactions(txn_id,txn_date,type,category,amount) VALUES( 'C5',1769904000,'IN','GIRVI',20200),('C6',1769904000,'IN','SALE',28000);
      INSERT INTO day_book_balance_verifications(day_key,verified_at,expected_cash,actual_cash,cash_variance,expected_bank,actual_bank,bank_variance)
        VALUES('2026-02-01',1769990400,55200,55200,0,9000,9000,0);
      INSERT INTO day_book_metal_verifications(day_key,source_hash,snapshot_json,verified_at,verified_by) VALUES('2026-02-01','metal','{}',1769990400,'Owner');
      INSERT INTO customer_due_settlement_evidence(bill_id,customer_id,settled_at) VALUES(1,1,1769904000000);
      INSERT INTO sales_bill_content_edits VALUES(1,1,1769904000000);
      INSERT INTO notification_acknowledgements VALUES('owner','due-1','paid',1,0,1769904000);
      INSERT INTO gst_filing_workflow_statuses(period_month,financial_year,quarter_key,quarter_label,task_key,created_at,updated_at)
        VALUES('2026-02','2025-26','Q4','Jan-Mar','GSTR1','2026-02-01','2026-02-01');
      INSERT INTO customer_metal_purchase_returns(source,source_entry_id,reference_no,metal_type,customer_name,returned_at,created_at)
        VALUES('PURCHASE',1,'PV-1','Gold','Ramesh',1769904000,1769904000);
      INSERT INTO customer_metal_melting_batches(id,batch_no,metal_type,item_count,created_at) VALUES(1,'M1','Gold',1,1769904000);
      INSERT INTO customer_metal_melting_batch_lines(batch_id,batch_no,source,source_entry_id,reference_no,customer_name,metal_type,transferred_at)
        VALUES(1,'M1','SALE',1,'INV-1','Ramesh','Gold',1769904000);
      INSERT INTO low_stock_alert_rules(metal_type,threshold_units,created_at) VALUES('Gold',5,1769904000);
      INSERT INTO stock_transfers(id,transfer_no,from_location,to_location,transfer_type,status,total_units,created_at)
        VALUES(1,'ST-1','Counter','Locker','INTERNAL','COMPLETED',1,1769904000);
      INSERT INTO stock_transfer_lines(transfer_id,stock_unit_id,stock_item_id,unit_code,item_name,metal_type,from_status,to_status,created_at)
        VALUES(1,4,1,'TAG-4','Ring','Gold','Available','Available',1769904000);
      UPDATE stock_item_units SET current_location='Locker' WHERE id=4;
      INSERT INTO market_refill_report_state(id,cleared_until) VALUES(1,1769904000);
      INSERT INTO market_refill_line_progress(row_key,updated_at) VALUES('ring',1769904000);
      INSERT INTO market_refill_checkout_history(id,checkout_no,checked_out_at,cleared_until) VALUES(1,'REFILL-1',1769904000,1769904000);
      INSERT INTO market_refill_checkout_lines(checkout_id,row_key,metal,item_type,unit_label,sold_quantity) VALUES(1,'ring','Gold','Ring','pcs',2);
      INSERT INTO finance_session_closures(day_key,business_date,session_number,closing_cash,closing_bank,denomination_json,snapshot_json,source_hash,closed_at,closed_by)
        VALUES('20260201','2026-02-01',1,55200,9000,'{}','{}','day-summary',1769990400000,'Owner');
      INSERT INTO finance_day_closures VALUES('2026-02-01',1769904000,1769990400,55200,1769990400,'Owner');
      INSERT INTO finance_day_closure_snapshots VALUES('2026-02-01','{}','day-summary',1769990400,'Owner');
      COMMIT;
    """));
  }
}
