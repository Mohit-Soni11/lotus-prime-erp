import 'melting_theme.dart';
import 'metal_dispatch_documents.dart';
import '../../../domain/entities/metal_dispatch.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../domain/entities/melting_batch.dart';

const _navy = Color(0xff122033);
const _gold = Color(0xff925800);
const _green = Color(0xff006749);

String _grams(int? mg) =>
    mg == null ? 'Unknown' : '${(mg / 1000).toStringAsFixed(3)} g';
String _date(DateTime time) => DateFormat('dd MMM yyyy, h:mm a').format(time);

class MeltingBatchesPanel extends StatelessWidget {
  const MeltingBatchesPanel(
      {super.key, required this.batches, this.workflow, this.onSaved});
  final List<MeltingBatch> batches;
  final MeltingWorkflow? workflow;
  final Future<void> Function()? onSaved;

  @override
  Widget build(BuildContext context) {
    final open = batches.where((b) => b.stage != MeltingStage.closed).toList();
    final lots = batches.where((b) => b.lotNumber != null).toList();
    if (batches.isEmpty) return const SizedBox.shrink();
    return Theme(
        data: MeltingTheme.light(context),
        child: Card(
          margin: const EdgeInsets.only(bottom: 14),
          color: Colors.white,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: const BorderSide(color: Color(0xffe5ded2))),
          child: Column(children: [
            if (open.isNotEmpty)
              ExpansionTile(
                key: const ValueKey('active-melts'),
                initiallyExpanded: true,
                leading: const Icon(Icons.local_fire_department_outlined,
                    color: _gold),
                title: Text('Melting in progress (${open.length})',
                    style: const TextStyle(
                        color: _navy, fontWeight: FontWeight.w800)),
                children: [for (final b in open) _row(context, b)],
              ),
            if (lots.isNotEmpty)
              ExpansionTile(
                key: const ValueKey('raw-metal'),
                leading: const Icon(Icons.inventory_2_outlined, color: _green),
                title: Text(
                    'Raw Metal Stock (${lots.length} ${lots.length == 1 ? 'lot' : 'lots'})',
                    style: const TextStyle(
                        color: _navy, fontWeight: FontWeight.w800)),
                subtitle: Wrap(spacing: 24, children: [
                  for (final metal in lots.map((b) => b.metal).toSet())
                    Text(
                        '$metal   ${_grams(lots.where((b) => b.metal == metal).fold<int>(0, (s, b) => s + b.receivedMg!))}   ·   Fine ${_grams(lots.where((b) => b.metal == metal).fold<int>(0, (s, b) => s + b.recoveredFineMg!))}',
                        style: const TextStyle(
                            color: _green, fontWeight: FontWeight.w700))
                ]),
                children: [for (final b in lots) _row(context, b)],
              )
          ]),
        ));
  }

  Widget _row(BuildContext context, MeltingBatch b) {
    final closed = b.stage == MeltingStage.closed;
    final sent = b.stage == MeltingStage.sent;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: Color(0xffebe6df)))),
      child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: 18,
          runSpacing: 10,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            DefaultTextStyle.merge(
                style: MeltingTheme.body,
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SelectableText(
                          '${b.lotNumber ?? b.number}   ·   ${b.metal}   ·   ${b.stage.label}',
                          style: TextStyle(
                              color: closed ? _green : _gold,
                              fontWeight: FontWeight.w900)),
                      const SizedBox(height: 4),
                      Text(
                          'Sent ${_date(b.dispatched)}   ·   Net ${_grams(b.inputMg)}   ·   ${b.references}',
                          style: const TextStyle(
                              color: _navy, fontWeight: FontWeight.w600)),
                      if (!sent) ...[
                        Text(
                            'Received ${_date(b.receivedAt!)}   ·   ${_grams(b.receivedMg)} at ${b.purityMilliPercent! / 1000}%   ·   Fine ${_grams(b.recoveredFineMg)}'),
                        Text(_variance(b.weightLossMg!, b.fineLossMg)),
                        if (b.receiptNote?.isNotEmpty == true)
                          Text('Receipt · ${b.receiptNote}'),
                        if (closed)
                          Text(
                              'Posted ${_date(b.closedAt!)}  ${b.verificationNote ?? ''}'),
                      ]
                    ])),
            if (b.hasArchivedDocuments && workflow is MetalDispatchStore)
              OutlinedButton.icon(
                  style: MeltingTheme.secondaryButton,
                  icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
                  onPressed: () => showDispatchDocuments(
                      context, workflow as MetalDispatchStore, b.number),
                  label: const Text('Documents')),
            if (!closed && workflow != null)
              FilledButton.icon(
                style: MeltingTheme.primary,
                icon: Icon(
                    sent
                        ? Icons.move_to_inbox_outlined
                        : Icons.fact_check_outlined,
                    size: 18),
                label: Text(sent ? 'Receive Metal' : 'Verify & Post'),
                onPressed: () async {
                  final saved = await showDialog<bool>(
                      context: context,
                      barrierDismissible: false,
                      builder: (ctx) => Theme(
                          data: MeltingTheme.light(ctx),
                          child:
                              _ReceiptDialog(batch: b, workflow: workflow!)));
                  if (saved == true && context.mounted) await onSaved?.call();
                },
              ),
          ]),
    );
  }
}

String _variance(int weightLoss, int? fineLoss) {
  final fine = fineLoss == null
      ? 'Fine loss unknown (original purity missing)'
      : fineLoss < 0
          ? 'Fine gain ${_grams(-fineLoss)}'
          : 'Fine loss ${_grams(fineLoss)}';
  return 'Weight loss ${_grams(weightLoss)}   ·   $fine';
}

class _ReceiptDialog extends StatefulWidget {
  const _ReceiptDialog({required this.batch, required this.workflow});
  final MeltingBatch batch;
  final MeltingWorkflow workflow;
  @override
  State<_ReceiptDialog> createState() => _ReceiptDialogState();
}

class _ReceiptDialogState extends State<_ReceiptDialog> {
  String weight = '', purity = '', note = '';
  String? error;
  bool busy = false, checked = false;
  bool correction = false;
  bool get verify => !correction && widget.batch.stage == MeltingStage.received;
  int? _parse(String text) {
    final v = text.trim();
    if (!RegExp(r'^\d{1,8}(\.\d{1,3})?$').hasMatch(v)) return null;
    return (double.parse(v) * 1000).round();
  }

  int? get mg => verify ? widget.batch.receivedMg : _parse(weight);
  int? get assay => verify ? widget.batch.purityMilliPercent : _parse(purity);

  @override
  Widget build(BuildContext context) {
    final b = widget.batch;
    final valid = mg != null &&
        mg! > 0 &&
        mg! <= b.inputMg &&
        assay != null &&
        assay! > 0 &&
        assay! <= 100000;
    final fine = valid ? MeltingBatch.fineMg(mg!, assay!) : null;
    final loss = fine == null || b.expectedFineMg == null
        ? null
        : b.expectedFineMg! - fine;
    final needsNote = verify && (loss == null || loss < 0);
    final compact = MediaQuery.sizeOf(context).height < 740;
    return PopScope(
        canPop: !busy,
        child: AlertDialog(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          insetPadding:
              const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
          scrollable: true,
          titlePadding: EdgeInsets.fromLTRB(24, compact ? 14 : 24, 24, 0),
          contentPadding:
              EdgeInsets.fromLTRB(24, compact ? 8 : 16, 24, compact ? 12 : 24),
          title: Text(
              verify
                  ? 'Verify purity & loss'
                  : correction
                      ? 'Correct receipt'
                      : 'Receive Metal',
              style: MeltingTheme.heading),
          content: SizedBox(
              width: 500,
              child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                        verify
                            ? 'Check these readings against the Mint report before posting stock.'
                            : correction
                                ? 'Enter the corrected readings and the reason for the change.'
                                : 'Use the returned weight and tested purity from the Mint report.',
                        style: MeltingTheme.body),
                    const SizedBox(height: 14),
                    MeltingFacts({
                      'Batch': '${b.metal}   ·   ${b.number}',
                      'Dispatch date': MeltingTheme.day.format(b.dispatched),
                      'Sent net weight': _grams(b.inputMg),
                      'Expected fine': _grams(b.expectedFineMg),
                      if (correction)
                        'Previous reading':
                            '${_grams(b.receivedMg)} at ${b.purityMilliPercent! / 1000}%',
                      if (verify) 'Received weight': _grams(mg),
                      if (verify) 'Tested purity': '${assay! / 1000}%',
                      if (verify && b.receiptNote?.isNotEmpty == true)
                        'Receipt note': b.receiptNote!,
                    }),
                    if (!verify) ...[
                      const SizedBox(height: 22),
                      Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                                child: TextField(
                                    key: const ValueKey('mint-weight'),
                                    enabled: !busy,
                                    autofocus: true,
                                    keyboardType:
                                        const TextInputType.numberWithOptions(
                                            decimal: true),
                                    style: MeltingTheme.body,
                                    decoration: const InputDecoration(
                                        labelText: 'Received weight (g)',
                                        hintText: '0.000',
                                        border: OutlineInputBorder()),
                                    onChanged: (v) => setState(() {
                                          weight = v;
                                          checked = false;
                                          error = null;
                                        }))),
                            const SizedBox(width: 14),
                            Expanded(
                                child: TextField(
                                    key: const ValueKey('mint-purity'),
                                    enabled: !busy,
                                    keyboardType:
                                        const TextInputType.numberWithOptions(
                                            decimal: true),
                                    style: MeltingTheme.body,
                                    decoration: const InputDecoration(
                                        labelText: 'Tested purity (%)',
                                        hintText: '0.000',
                                        border: OutlineInputBorder()),
                                    onChanged: (v) => setState(() {
                                          purity = v;
                                          checked = false;
                                          error = null;
                                        }))),
                          ]),
                      const SizedBox(height: 8),
                      const Text(
                          'Use grams and percentage, up to three decimal places.',
                          style: MeltingTheme.caption),
                    ],
                    if (fine != null)
                      Container(
                          margin: const EdgeInsets.only(top: 14),
                          padding: EdgeInsets.all(compact ? 8 : 14),
                          decoration: BoxDecoration(
                              color: MeltingTheme.selected,
                              borderRadius: BorderRadius.circular(10)),
                          child: Text(
                              'Recovered fine ${_grams(fine)}\n${_variance(b.inputMg - mg!, loss)}',
                              style: MeltingTheme.body
                                  .copyWith(fontWeight: FontWeight.w800))),
                    const SizedBox(height: 20),
                    TextField(
                        key: ValueKey(correction),
                        enabled: !busy,
                        maxLength: 200,
                        style: MeltingTheme.body,
                        decoration: InputDecoration(
                            labelText: verify
                                ? (needsNote
                                    ? 'Verification note (required)'
                                    : 'Verification note')
                                : correction
                                    ? 'Correction reason (required)'
                                    : 'Refiner / receipt reference',
                            border: const OutlineInputBorder()),
                        onChanged: (v) => setState(() {
                              note = v;
                              checked = false;
                              error = null;
                            })),
                    if (needsNote)
                      Text(
                          loss == null
                              ? 'Explain how you verified the recovery because original purity is missing.'
                              : 'Explain the fine metal gain before posting.',
                          style: MeltingTheme.caption),
                    CheckboxListTile(
                        contentPadding:
                            const EdgeInsets.symmetric(horizontal: 8),
                        tileColor: MeltingTheme.surface,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10)),
                        controlAffinity: ListTileControlAffinity.leading,
                        activeColor: MeltingTheme.green,
                        checkColor: Colors.white,
                        value: checked,
                        onChanged: busy
                            ? null
                            : (v) => setState(() => checked = v ?? false),
                        title: Text(
                            verify
                                ? 'I verified the purity and loss. Post one raw metal lot and close this batch.'
                                : 'I checked the weight and purity against the Mint report.',
                            style: MeltingTheme.body)),
                    if (error != null)
                      Padding(
                          padding: const EdgeInsets.only(top: 10),
                          child: Text(error!,
                              style: MeltingTheme.body
                                  .copyWith(color: MeltingTheme.error))),
                  ])),
          actionsPadding: const EdgeInsets.fromLTRB(24, 0, 24, 22),
          actions: [
            if (verify)
              TextButton(
                  onPressed: busy
                      ? null
                      : () => setState(() {
                            correction = true;
                            note = '';
                            checked = false;
                            error = null;
                          }),
                  child: const Text('Correct Receipt')),
            OutlinedButton(
                onPressed: busy ? null : () => Navigator.pop(context),
                child: const Text('Cancel')),
            FilledButton(
                onPressed: busy || !checked ? null : _save,
                child: Text(busy
                    ? 'Saving…'
                    : verify
                        ? 'Post Stock & Close'
                        : correction
                            ? 'Save Correction'
                            : 'Save Receipt')),
          ],
        ));
  }

  Future<void> _save() async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      if (verify) {
        await widget.workflow.verifyAndPost(widget.batch, note: note);
      } else {
        if (mg == null || assay == null) {
          throw StateError('Enter numbers with up to three decimal places.');
        }
        await widget.workflow.recordReceipt(widget.batch.number,
            correction: correction ? widget.batch : null,
            receivedMg: mg!,
            purityMilliPercent: assay!,
            note: note);
      }
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() {
          busy = false;
          error = e is StateError
              ? e.message
              : 'Could not save. Refresh the batch and retry.';
        });
      }
    }
  }
}
