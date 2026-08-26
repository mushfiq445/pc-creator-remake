import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:printing/printing.dart';
import '../models/customer_ledger.dart';
import '../services/firestore_service.dart';
import '../services/pdf_service.dart';
import '../utils/bd_time.dart';

enum _LedgerFilter { all, due, settled }

/// "Payment History / বাকি খাতা" - a due & payment ledger tracker for
/// customers who buy on credit. Independent of the order/receipt system:
/// a ledger profile here is keyed by name+phone, not tied to any specific
/// order, since dues are often informal running accounts rather than
/// per-order balances.
class PaymentHistoryScreen extends StatefulWidget {
  const PaymentHistoryScreen({super.key});

  @override
  State<PaymentHistoryScreen> createState() => _PaymentHistoryScreenState();
}

class _PaymentHistoryScreenState extends State<PaymentHistoryScreen> {
  final _firestore = FirestoreService();
  final _currency = NumberFormat.currency(symbol: '৳', decimalDigits: 2);
  final _searchCtrl = TextEditingController();

  String _query = '';
  _LedgerFilter _filter = _LedgerFilter.all;

  // Created once so typing in the search box or switching filter chips
  // (both call setState, which reruns build()) doesn't resubscribe the
  // Firestore listener on every keystroke.
  late final Stream<List<CustomerLedger>> _ledgersStream =
      _firestore.streamCustomerLedgers();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<CustomerLedger> _applyFilters(List<CustomerLedger> all) {
    var list = all;
    if (_query.trim().isNotEmpty) {
      final q = _query.trim().toLowerCase();
      list = list
          .where((l) =>
              l.customerName.toLowerCase().contains(q) ||
              l.phone.toLowerCase().contains(q) ||
              l.identifierCode.toLowerCase().contains(q))
          .toList();
    }
    switch (_filter) {
      case _LedgerFilter.due:
        return list.where((l) => !l.isSettled).toList();
      case _LedgerFilter.settled:
        return list.where((l) => l.isSettled).toList();
      case _LedgerFilter.all:
        return list;
    }
  }

  Future<void> _openAddLedgerSheet() async {
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final idCodeCtrl = TextEditingController();
    final dueCtrl = TextEditingController();
    final paidCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();
    bool saving = false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (sheetContext, setSheetState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 20,
                bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 20,
              ),
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        margin: const EdgeInsets.only(bottom: 16),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade300,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                    const Text('নতুন চেক-ইন / New Check-in',
                        style: TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 16)),
                    const SizedBox(height: 2),
                    Text(
                      'একই ফোন নম্বর বা শনাক্তকারী দিয়ে আগে হিসাব থাকলে, নতুন প্রোফাইল না বানিয়ে সেই হিসাবেই যোগ হবে।',
                      style:
                          TextStyle(fontSize: 12, color: Colors.grey.shade600),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: nameCtrl,
                      decoration: const InputDecoration(
                        labelText: 'গ্রাহকের নাম',
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) =>
                          (v == null || v.trim().isEmpty) ? 'নাম লিখুন' : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: phoneCtrl,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                        labelText: 'ফোন নম্বর (ঐচ্ছিক, তবে সুপারিশকৃত)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: idCodeCtrl,
                      decoration: const InputDecoration(
                        labelText: 'শনাক্তকারী কোড (ঐচ্ছিক)',
                        helperText:
                            'ফোন নম্বর না থাকলে - যেমন ফেসবুক আইডি/নাম বা ডাকনাম',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: dueCtrl,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            decoration: const InputDecoration(
                              labelText: 'বাকি (৳)',
                              border: OutlineInputBorder(),
                            ),
                            validator: (v) {
                              if (v == null || v.trim().isEmpty) return null;
                              return double.tryParse(v.trim()) == null
                                  ? 'সঠিক সংখ্যা দিন'
                                  : null;
                            },
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextFormField(
                            controller: paidCtrl,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            decoration: const InputDecoration(
                              labelText: 'পরিশোধ (৳)',
                              border: OutlineInputBorder(),
                            ),
                            validator: (v) {
                              if (v == null || v.trim().isEmpty) return null;
                              return double.tryParse(v.trim()) == null
                                  ? 'সঠিক সংখ্যা দিন'
                                  : null;
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton.icon(
                        onPressed: saving
                            ? null
                            : () async {
                                if (!formKey.currentState!.validate()) return;
                                final phone = phoneCtrl.text.trim();
                                final idCode = idCodeCtrl.text.trim();
                                if (phone.isEmpty && idCode.isEmpty) {
                                  ScaffoldMessenger.of(sheetContext)
                                      .showSnackBar(
                                    const SnackBar(
                                        content: Text(
                                            'ফোন নম্বর অথবা শনাক্তকারী কোড অন্তত একটি দিন - না হলে ভবিষ্যতে একই গ্রাহককে চিনে যোগ করা যাবে না।')),
                                  );
                                  return;
                                }

                                setSheetState(() => saving = true);
                                final due =
                                    double.tryParse(dueCtrl.text.trim()) ?? 0.0;
                                final paid =
                                    double.tryParse(paidCtrl.text.trim()) ??
                                        0.0;

                                try {
                                  final existing =
                                      await _firestore.findExistingLedger(
                                    phone: phone,
                                    identifierCode: idCode,
                                  );

                                  if (existing != null) {
                                    // Same customer, checking in again - add
                                    // to their existing profile instead of
                                    // spawning a duplicate one.
                                    if (due > 0) {
                                      await _firestore.addDueToLedger(
                                        ledgerId: existing.id,
                                        amount: due,
                                        note: 'নতুন চেক-ইন থেকে যোগ',
                                      );
                                    }
                                    if (paid > 0) {
                                      await _firestore.recordPaymentToLedger(
                                        ledgerId: existing.id,
                                        amount: paid,
                                        note: 'নতুন চেক-ইন থেকে যোগ',
                                      );
                                    }
                                    if (mounted) {
                                      Navigator.pop(sheetContext);
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(SnackBar(
                                        content: Text(
                                            '${existing.customerName.isEmpty ? 'এই গ্রাহকের' : existing.customerName + ' এর'} আগের হিসাবেই যোগ করা হয়েছে - নতুন প্রোফাইল হয়নি।'),
                                        duration: const Duration(seconds: 3),
                                      ));
                                    }
                                  } else {
                                    await _firestore.createLedgerProfile(
                                      customerName: nameCtrl.text.trim(),
                                      phone: phone,
                                      identifierCode: idCode,
                                      initialDue: due,
                                      initialPaid: paid,
                                    );
                                    if (sheetContext.mounted)
                                      Navigator.pop(sheetContext);
                                  }
                                } catch (e) {
                                  setSheetState(() => saving = false);
                                  if (sheetContext.mounted) {
                                    ScaffoldMessenger.of(sheetContext)
                                        .showSnackBar(SnackBar(
                                            content: Text('ত্রুটি: $e')));
                                  }
                                }
                              },
                        style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.brown.shade800),
                        icon: saving
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                    color: Colors.white, strokeWidth: 2),
                              )
                            : const Icon(Icons.check, color: Colors.white),
                        label: Text(
                            saving ? 'সংরক্ষণ হচ্ছে...' : 'সংরক্ষণ করুন',
                            style: const TextStyle(color: Colors.white)),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('বাকি খাতা / Payment History')),
      body: StreamBuilder<List<CustomerLedger>>(
        stream: _ledgersStream,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('ত্রুটি: ${snapshot.error}'));
          }

          final all = snapshot.data ?? [];
          final totalCollected = all.fold(0.0, (sum, l) => sum + l.totalPaid);
          final totalOutstanding = all.fold(
              0.0,
              (sum, l) =>
                  sum + (l.balanceRemaining > 0 ? l.balanceRemaining : 0.0));
          final filtered = _applyFilters(all);

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: _KpiCard(
                        label: 'মোট আদায় ৳ Paid ✔️',
                        targetValue: totalCollected,
                        currency: _currency,
                        color: Colors.green.shade50,
                        iconColor: Colors.green.shade700,
                        icon: Icons.check_circle_outline,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _KpiCard(
                        label: 'মোট বাকি ৳ Due ❌',
                        targetValue: totalOutstanding,
                        currency: _currency,
                        color: Colors.red.shade50,
                        iconColor: Colors.red.shade700,
                        icon: Icons.error_outline,
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: TextField(
                  controller: _searchCtrl,
                  decoration: InputDecoration(
                    hintText: 'নাম বা ফোন নম্বর দিয়ে খুঁজুন...',
                    prefixIcon: const Icon(Icons.search),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10)),
                    suffixIcon: _query.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              _searchCtrl.clear();
                              setState(() => _query = '');
                            },
                          )
                        : null,
                  ),
                  onChanged: (v) => setState(() => _query = v),
                ),
              ),
              const SizedBox(height: 10),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    _filterChip('সব', _LedgerFilter.all),
                    const SizedBox(width: 8),
                    _filterChip('বাকি আছে', _LedgerFilter.due),
                    const SizedBox(width: 8),
                    _filterChip('পরিশোধিত', _LedgerFilter.settled),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: filtered.isEmpty
                    ? Center(
                        child: Text(
                          all.isEmpty
                              ? 'এখনো কোনো হিসাব যোগ করা হয়নি।'
                              : 'কোনো ফলাফল পাওয়া যায়নি।',
                          style: TextStyle(color: Colors.grey.shade600),
                        ),
                      )
                    : AnimatedSwitcher(
                        duration: const Duration(milliseconds: 250),
                        child: ListView.builder(
                          key: ValueKey('${_filter}_$_query'),
                          padding: const EdgeInsets.fromLTRB(12, 0, 12, 90),
                          itemCount: filtered.length,
                          itemBuilder: (context, index) {
                            final ledger = filtered[index];
                            return _AnimatedEntry(
                              index: index,
                              child: _LedgerCard(
                                ledger: ledger,
                                currency: _currency,
                                onTap: () => _openLedgerDetail(ledger.id),
                              ),
                            );
                          },
                        ),
                      ),
              ),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openAddLedgerSheet,
        icon: const Icon(Icons.person_add_alt_1),
        label: const Text('নতুন হিসাব'),
      ),
    );
  }

  Widget _filterChip(String label, _LedgerFilter value) {
    final selected = _filter == value;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => setState(() => _filter = value),
      selectedColor: Colors.brown.shade200,
    );
  }

  void _openLedgerDetail(String ledgerId) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _LedgerDetailSheet(ledgerId: ledgerId),
    );
  }
}

/// Animated KPI summary card - counts up from zero to [targetValue] the
/// first time it appears, giving the dashboard-style "smooth animated
/// summary" feel requested for the top of the screen.
class _KpiCard extends StatelessWidget {
  final String label;
  final double targetValue;
  final NumberFormat currency;
  final Color color;
  final Color iconColor;
  final IconData icon;

  const _KpiCard({
    required this.label,
    required this.targetValue,
    required this.currency,
    required this.color,
    required this.iconColor,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration:
          BoxDecoration(color: color, borderRadius: BorderRadius.circular(14)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: iconColor),
          const SizedBox(height: 8),
          Text(label, style: TextStyle(fontSize: 11, color: iconColor)),
          const SizedBox(height: 4),
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: targetValue),
            duration: const Duration(milliseconds: 700),
            curve: Curves.easeOutCubic,
            builder: (context, value, _) => Text(
              currency.format(value),
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

/// Wraps a list item in a small staggered fade + slide-up entrance
/// animation so the profile list feels alive without needing a full
/// AnimatedList diffing setup against a live Firestore stream.
class _AnimatedEntry extends StatelessWidget {
  final int index;
  final Widget child;

  const _AnimatedEntry({required this.index, required this.child});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 300 + (index.clamp(0, 8) * 40)),
      curve: Curves.easeOut,
      builder: (context, value, child) => Opacity(
        opacity: value,
        child: Transform.translate(
            offset: Offset(0, (1 - value) * 16), child: child),
      ),
      child: child,
    );
  }
}

class _LedgerCard extends StatelessWidget {
  final CustomerLedger ledger;
  final NumberFormat currency;
  final VoidCallback onTap;

  const _LedgerCard(
      {required this.ledger, required this.currency, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final settled = ledger.isSettled;
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
      child: ListTile(
        onTap: onTap,
        leading: CircleAvatar(
          backgroundColor:
              settled ? Colors.green.shade100 : Colors.red.shade100,
          child: Icon(Icons.person,
              color: settled ? Colors.green.shade800 : Colors.red.shade800),
        ),
        title: Text(
          ledger.customerName.isEmpty ? 'অজানা গ্রাহক' : ledger.customerName,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          '${ledger.phone.isEmpty ? ledger.identifierCode : ledger.phone}\nপরিশোধ: ${currency.format(ledger.totalPaid)}  ·  বাকি: ${currency.format(ledger.totalDue)}',
        ),
        isThreeLine: true,
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: settled ? Colors.green.shade50 : Colors.red.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                    color:
                        settled ? Colors.green.shade200 : Colors.red.shade200),
              ),
              child: Text(
                settled
                    ? 'পরিশোধিত ✔️'
                    : 'বাকি: ${currency.format(ledger.balanceRemaining)} ❌',
                style: TextStyle(
                  fontSize: 11,
                  color: settled ? Colors.green.shade800 : Colors.red.shade800,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(height: 4),
            const Icon(Icons.chevron_right, size: 18),
          ],
        ),
      ),
    );
  }
}

/// Detailed transaction sheet for one ledger. Re-streams all ledgers and
/// picks out the matching one (same "re-stream and filter" pattern used
/// by CustomerGroupDetailScreen) so add-due/pay/delete actions performed
/// here - or from another device - reflect live without any manual
/// refresh wiring.
class _LedgerDetailSheet extends StatefulWidget {
  final String ledgerId;
  const _LedgerDetailSheet({required this.ledgerId});

  @override
  State<_LedgerDetailSheet> createState() => _LedgerDetailSheetState();
}

class _LedgerDetailSheetState extends State<_LedgerDetailSheet> {
  final _firestore = FirestoreService();
  final _pdfService = PdfService();
  final _currency = NumberFormat.currency(symbol: '৳', decimalDigits: 2);
  bool _generatingPdf = false;

  // Created once (not inline in build()) so toggling _generatingPdf or
  // any other local setState doesn't tear down and resubscribe the
  // Firestore listener - that would briefly flash the sheet back to a
  // loading state and lose scroll position every time.
  late final Stream<List<CustomerLedger>> _ledgersStream =
      _firestore.streamCustomerLedgers();

  Future<void> _showAmountDialog({
    required String title,
    required Future<void> Function(double amount, String note) onSubmit,
  }) async {
    final amountCtrl = TextEditingController();
    final noteCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();
    bool saving = false;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: Text(title),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: amountCtrl,
                  autofocus: true,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                      labelText: 'পরিমাণ (৳)', border: OutlineInputBorder()),
                  validator: (v) {
                    final parsed = double.tryParse((v ?? '').trim());
                    if (parsed == null || parsed <= 0) return 'সঠিক পরিমাণ দিন';
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: noteCtrl,
                  decoration: const InputDecoration(
                      labelText: 'নোট (ঐচ্ছিক)', border: OutlineInputBorder()),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: saving ? null : () => Navigator.pop(dialogContext),
              child: const Text('বাতিল'),
            ),
            ElevatedButton(
              onPressed: saving
                  ? null
                  : () async {
                      if (!formKey.currentState!.validate()) return;
                      setDialogState(() => saving = true);
                      try {
                        await onSubmit(double.parse(amountCtrl.text.trim()),
                            noteCtrl.text.trim());
                        if (dialogContext.mounted) Navigator.pop(dialogContext);
                      } catch (e) {
                        setDialogState(() => saving = false);
                        if (dialogContext.mounted) {
                          ScaffoldMessenger.of(dialogContext).showSnackBar(
                              SnackBar(content: Text('ত্রুটি: $e')));
                        }
                      }
                    },
              child: saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('সংরক্ষণ করুন'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _addDue(CustomerLedger ledger) => _showAmountDialog(
        title: '+ বাকি যোগ করুন',
        onSubmit: (amount, note) => _firestore.addDueToLedger(
            ledgerId: ledger.id, amount: amount, note: note),
      );

  Future<void> _addPayment(CustomerLedger ledger) => _showAmountDialog(
        title: '+ পরিশোধ যোগ করুন',
        onSubmit: (amount, note) => _firestore.recordPaymentToLedger(
            ledgerId: ledger.id, amount: amount, note: note),
      );

  Future<void> _downloadStatement(CustomerLedger ledger) async {
    setState(() => _generatingPdf = true);
    try {
      final doc = await _pdfService.generatePaymentStatementPdf(ledger);
      final bytes = await doc.save();
      final safeName = ledger.customerName.trim().isEmpty
          ? 'customer'
          : ledger.customerName.trim().replaceAll(RegExp(r'\s+'), '_');
      await Printing.sharePdf(
          bytes: bytes, filename: 'Nazah_Statement_$safeName.pdf');
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('PDF তৈরিতে ত্রুটি: $e')));
      }
    } finally {
      if (mounted) setState(() => _generatingPdf = false);
    }
  }

  Future<void> _confirmDelete(CustomerLedger ledger) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('হিসাব মুছে ফেলবেন?'),
        content: Text(
            '${ledger.customerName} এর পুরো লেনদেনের ইতিহাসসহ হিসাবটি স্থায়ীভাবে মুছে যাবে। এটি ফেরত আনা যাবে না।'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('না')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('হ্যাঁ, মুছে ফেলুন',
                style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await _firestore.deleteLedgerProfile(ledger.id);
      if (mounted) Navigator.pop(context); // close the sheet, ledger is gone
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('ত্রুটি: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.85,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (context, scrollController) {
        return StreamBuilder<List<CustomerLedger>>(
          stream: _ledgersStream,
          builder: (context, snapshot) {
            final ledgers = snapshot.data ?? [];
            CustomerLedger? ledger;
            for (final l in ledgers) {
              if (l.id == widget.ledgerId) {
                ledger = l;
                break;
              }
            }

            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (ledger == null) {
              return const Center(child: Text('হিসাবটি আর নেই।'));
            }
            final l = ledger;

            final txnsNewestFirst = [...l.transactions]
              ..sort((a, b) => b.date.compareTo(a.date));

            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                children: [
                  const SizedBox(height: 12),
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                                l.customerName.isEmpty
                                    ? 'অজানা গ্রাহক'
                                    : l.customerName,
                                style: const TextStyle(
                                    fontSize: 18, fontWeight: FontWeight.bold)),
                            if (l.phone.isNotEmpty)
                              Text(l.phone,
                                  style:
                                      TextStyle(color: Colors.grey.shade700)),
                            if (l.identifierCode.isNotEmpty)
                              Text('শনাক্তকারী: ${l.identifierCode}',
                                  style: TextStyle(
                                      color: Colors.grey.shade600,
                                      fontSize: 12)),
                          ],
                        ),
                      ),
                      IconButton(
                        icon:
                            const Icon(Icons.delete_outline, color: Colors.red),
                        tooltip: 'হিসাব মুছুন',
                        onPressed: () => _confirmDelete(l),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: l.isSettled
                          ? Colors.green.shade50
                          : Colors.brown.shade50,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                            child: _summaryTile(
                                'মোট বাকি', _currency.format(l.totalDue))),
                        Expanded(
                            child: _summaryTile(
                                'মোট পরিশোধ', _currency.format(l.totalPaid))),
                        Expanded(
                          child: _summaryTile(
                            'বকেয়া',
                            _currency.format(l.balanceRemaining),
                            color: l.isSettled
                                ? Colors.green.shade800
                                : Colors.red.shade800,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _addDue(l),
                          icon: const Icon(Icons.add, size: 18),
                          label: const Text('বাকি যোগ'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () => _addPayment(l),
                          style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.brown.shade800),
                          icon: const Icon(Icons.add,
                              size: 18, color: Colors.white),
                          label: const Text('পরিশোধ',
                              style: TextStyle(color: Colors.white)),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: TextButton.icon(
                      onPressed:
                          _generatingPdf ? null : () => _downloadStatement(l),
                      icon: _generatingPdf
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2))
                          : const Icon(Icons.picture_as_pdf_outlined, size: 18),
                      label: Text(_generatingPdf
                          ? 'তৈরি হচ্ছে...'
                          : 'Download Statement (PDF)'),
                    ),
                  ),
                  const Divider(height: 24),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text('লেনদেনের ইতিহাস',
                        style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.brown.shade800)),
                  ),
                  const SizedBox(height: 4),
                  Expanded(
                    child: txnsNewestFirst.isEmpty
                        ? const Center(child: Text('এখনো কোনো লেনদেন নেই।'))
                        : ListView.builder(
                            controller: scrollController,
                            itemCount: txnsNewestFirst.length,
                            itemBuilder: (context, index) {
                              final t = txnsNewestFirst[index];
                              final isDue = t.isDueAdded;
                              return ListTile(
                                dense: true,
                                leading: CircleAvatar(
                                  radius: 16,
                                  backgroundColor: isDue
                                      ? Colors.red.shade50
                                      : Colors.green.shade50,
                                  child: Icon(
                                    isDue
                                        ? Icons.arrow_upward
                                        : Icons.arrow_downward,
                                    size: 16,
                                    color: isDue
                                        ? Colors.red.shade700
                                        : Colors.green.shade700,
                                  ),
                                ),
                                title: Text(isDue
                                    ? 'বাকি যোগ হয়েছে'
                                    : 'পরিশোধ গৃহীত হয়েছে'),
                                subtitle: Text(
                                  BdTime.format(t.date) +
                                      (t.note.isNotEmpty ? '\n${t.note}' : ''),
                                ),
                                isThreeLine: t.note.isNotEmpty,
                                trailing: Text(
                                  '${isDue ? '+' : '-'}${_currency.format(t.amount)}',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: isDue
                                        ? Colors.red.shade700
                                        : Colors.green.shade700,
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _summaryTile(String label, String value, {Color? color}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: TextStyle(fontSize: 11, color: Colors.grey.shade700)),
        const SizedBox(height: 2),
        Text(value,
            style: TextStyle(fontWeight: FontWeight.bold, color: color)),
      ],
    );
  }
}
