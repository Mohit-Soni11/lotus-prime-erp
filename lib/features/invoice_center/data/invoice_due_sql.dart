import 'package:lotus_erp/core/domain/rupee_precision.dart';

const invoiceDueExpression = '''
    CASE
      WHEN UPPER(TRIM(COALESCE(b.payment_status, ''))) IN
        ('PAID', 'SETTLED', 'COMPLETE', 'COMPLETED') THEN 0.0
      WHEN b.due_amount > ${RupeePrecision.tolerance}
        OR UPPER(TRIM(COALESCE(b.payment_status, ''))) IN
          ('PARTIAL', 'DUE', 'UNPAID')
        THEN MAX(COALESCE(b.due_amount, 0.0), 0.0)
      ELSE MAX(COALESCE(b.final_amount, 0.0) -
               COALESCE(b.paid_amount, 0.0), 0.0)
    END
  ''';

const invoiceDueSummarySql = '''
      SELECT COUNT(*) AS due_count,
             COALESCE(SUM(current_due), 0.0) AS due_amount
      FROM (SELECT $invoiceDueExpression AS current_due
            FROM bills b
            WHERE UPPER(TRIM(b.status)) IN
              ('ACTIVE', 'PARTIALLY_RETURNED', 'RETURNED'))
      WHERE current_due > ${RupeePrecision.tolerance}
''';
