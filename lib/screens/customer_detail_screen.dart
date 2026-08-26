import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/customer_ledger.dart';
import '../services/firestore_service.dart';
import '../services/pdf_service.dart';
import 'receipt_preview_screen.dart';
import '../widgets/quick_entry_sheet.dart'; // যুক্ত করা হলো

class CustomerDetailScreen extends StatelessWidget {
  final CustomerLedger ledger;

  const CustomerDetailScreen({super.key, required this.ledger});

  @override
  Widget build(BuildContext context) {
    final currency = NumberFormat.currency(symbol: '৳', decimalDigits: 0);
    final firestore = FirestoreService();

    // Scaffold কে StreamBuilder এর ভেতর নিয়ে আসা হলো যেন Floating Action Button রিয়েল-টাইম ডেটা পায়
    return StreamBuilder<List<CustomerLedger>>(
      stream: firestore.streamCustomerLedgers(),
      builder: (context, snapshot) {
        // Listen to changes for THIS specific ledger
        CustomerLedger currentLedger = ledger;
        if (snapshot.hasData) {
          try {
            currentLedger =
                snapshot.data!.firstWhere((l) => l.id == ledger.id);
          } catch (e) {
            // Not found (maybe deleted)
          }
        }

        final balance = currentLedger.balanceRemaining;
        final isDue = balance > 0;
        final txns = currentLedger.transactionsOldestFirst.reversed
            .toList(); // Newest first for display

        return Scaffold(
          appBar: AppBar(
            title: Text(currentLedger.customerName),
            actions: [
              IconButton(
                icon: const Icon(Icons.picture_as_pdf),
                onPressed: () async {
                  final doc =
                      await PdfService().generatePaymentStatementPdf(currentLedger);
                  if (context.mounted) {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ReceiptPreviewScreen(
                          pdfDoc: doc,
                          receiptNo:
                              'Statement_${currentLedger.phone}_${DateTime.now().millisecondsSinceEpoch}',
                        ),
                      ),
                    );
                  }
                },
              ),
            ],
          ),
          body: Column(
            children: [
              // Summary Header
              Container(
                padding: const EdgeInsets.all(24),
                color: Theme.of(context)
                    .colorScheme
                    .primary
                    .withValues(alpha: 0.5),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          currentLedger.phone,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 8),
                        ElevatedButton.icon(
                          onPressed: () async {
                            final uri = Uri(
                              scheme: 'sms',
                              path: currentLedger.phone,
                              queryParameters: {
                                'body':
                                    'Hello ${currentLedger.customerName}, this is a reminder for your due of ${currency.format(currentLedger.balanceRemaining)} at NAZAH.'
                              },
                            );
                            if (await canLaunchUrl(uri)) {
                              await launchUrl(uri);
                            }
                          },
                          icon: const Icon(Icons.sms),
                          label: const Text('Send Reminder'),
                        ),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        const Text('Balance'),
                        Text(
                          currency.format(balance),
                          style: Theme.of(context)
                              .textTheme
                              .headlineSmall
                              ?.copyWith(
                                color: isDue
                                    ? Theme.of(context).colorScheme.secondary
                                    : Colors.green,
                                fontWeight: FontWeight.bold,
                              ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              // Transaction List
              Expanded(
                child: ListView.builder(
                  itemCount: txns.length,
                  itemBuilder: (context, index) {
                    final txn = txns[index];
                    return ListTile(
                      leading: CircleAvatar(
                        backgroundColor: txn.isPayment
                            ? Colors.green.shade100
                            : Colors.red.shade100,
                        child: Icon(
                          txn.isPayment
                              ? Icons.arrow_downward
                              : Icons.arrow_upward,
                          color: txn.isPayment ? Colors.green : Colors.red,
                        ),
                      ),
                      title: Text(
                          txn.isPayment ? 'Payment Received' : 'Due Added'),
                      subtitle: Text(
                          '${DateFormat('MMM dd, yyyy').format(txn.date)}\n${txn.note}'),
                      isThreeLine: txn.note.isNotEmpty,
                      trailing: Text(
                        currency.format(txn.amount),
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: txn.isPayment ? Colors.green : Colors.red,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
          // এই ফ্লোটিং বাটনটি কাস্টমার পেজ থেকেই সরাসরি লেনদেন যুক্ত করতে সাহায্য করবে
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () {
              showModalBottomSheet(
                context: context,
                isScrollControlled: true,
                builder: (_) => QuickEntrySheet(initialLedger: currentLedger),
              );
            },
            icon: const Icon(Icons.add_card),
            label: const Text('Add Transaction'),
            backgroundColor: Theme.of(context).colorScheme.primary,
            foregroundColor: Colors.white,
          ),
        );
      },
    );
  }
}
