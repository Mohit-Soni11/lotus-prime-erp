/// Additive indexes for existing installations. Historical imports may only
/// have a subset of the tables until their module is initialized.
const directoryIndexes = <String, (String, String)>{
  'idx_customer_created': ('customers', 'created_at'),
  'idx_supplier_directory': ('suppliers', 'status,business_name,id'),
  'idx_supplier_type_directory': (
    'suppliers',
    'status,supplier_type,business_name,id'
  ),
  'idx_order_customer_activity': ('sales_orders', 'customer_id,created_at'),
  'idx_order_delivery_alert': ('sales_orders', 'status,delivery_date'),
  'idx_invoice_promise_alert': ('bills', 'status,promise_date'),
  'idx_loan_maturity_alert': ('girvi_loans', 'status,maturity_date,start_date'),
  'idx_bill_items_stock_unit': ('bill_items', 'linked_stock_unit_id'),
};
