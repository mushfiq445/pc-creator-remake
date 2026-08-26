import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../models/customer_ledger.dart';
import '../providers/app_state.dart';
import '../services/firestore_service.dart';

class QuickEntrySheet extends StatefulWidget {
  final CustomerLedger? initialLedger;

  const QuickEntrySheet({super.key, this.initialLedger});

  @override
  State<QuickEntrySheet> createState() => _QuickEntrySheetState();
}

class _QuickEntrySheetState extends State<QuickEntrySheet> {
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();
  final _phoneController = TextEditingController();
  final _nameController = TextEditingController();

  bool _isPayment = true;
  bool _isLoading = false;
  DateTime? _dueDate;

  CustomerLedger? _selectedLedger;

  @override
  void initState() {
    super.initState();
    if (widget.initialLedger != null) {
      _selectedLedger = widget.initialLedger;
      _phoneController.text = widget.initialLedger!.phone;
      _nameController.text = widget.initialLedger!.customerName;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
        left: 24,
        right: 24,
        top: 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Quick Transaction',
                style: Theme.of(context)
                    .textTheme
                    .titleLarge
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Type selector
          Row(
            children: [
              Expanded(
                child: ChoiceChip(
                  label: const Text('Payment Received'),
                  selected: _isPayment,
                  onSelected: (val) => setState(() => _isPayment = true),
                  selectedColor: Colors.green.shade100,
                  labelStyle: TextStyle(
                      color: _isPayment ? Colors.green.shade900 : Colors.black),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ChoiceChip(
                  label: const Text('Credit Given'),
                  selected: !_isPayment,
                  onSelected: (val) => setState(() => _isPayment = false),
                  selectedColor: Theme.of(context)
                      .colorScheme
                      .secondary
                      .withValues(alpha: 0.2),
                  labelStyle: TextStyle(
                      color: !_isPayment
                          ? Theme.of(context).colorScheme.secondary
                          : Colors.black),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          if (widget.initialLedger != null)
            TextField(
              controller: TextEditingController(
                  text: '${_selectedLedger!.customerName} - ${_selectedLedger!.phone}'),
              decoration: const InputDecoration(
                labelText: 'Customer',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.person),
              ),
              readOnly: true,
            )
          else
            Autocomplete<CustomerLedger>(
              optionsBuilder: (TextEditingValue textEditingValue) {
                if (textEditingValue.text.isEmpty) {
                  return const Iterable<CustomerLedger>.empty();
                }
                final appState = Provider.of<AppState>(context, listen: false);
                return appState.ledgers.where((l) =>
                    l.customerName
                        .toLowerCase()
                        .contains(textEditingValue.text.toLowerCase()) ||
                    l.phone.contains(textEditingValue.text));
              },
              displayStringForOption: (CustomerLedger option) =>
                  '${option.customerName} - ${option.phone}',
              onSelected: (CustomerLedger selection) {
                setState(() {
                  _selectedLedger = selection;
                  _phoneController.text = selection.phone;
                  _nameController.text = selection.customerName;
                });
              },
              fieldViewBuilder:
                  (context, controller, focusNode, onEditingComplete) {
                return TextField(
                  controller: controller,
                  focusNode: focusNode,
                  decoration: const InputDecoration(
                    labelText: 'Search Customer (Phone or Name)',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.search),
                  ),
                );
              },
            ),

          if (_selectedLedger == null && widget.initialLedger == null) ...[
            const SizedBox(height: 16),
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'New Customer Name',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _phoneController,
              decoration: const InputDecoration(
                labelText: 'New Customer Phone',
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.phone,
            ),
          ],
          const SizedBox(height: 16),

          // Amount Field (এখানে বকেয়া দেখানোর লজিক অ্যাড করা হয়েছে)
          TextField(
            controller: _amountController,
            decoration: InputDecoration(
              labelText: 'Amount',
              prefixText: '৳ ',
              border: const OutlineInputBorder(),
              // কাস্টমার সিলেক্ট করা থাকলে এবং Payment Received মোডে থাকলে বকেয়া দেখাবে
              helperText: (_isPayment && _selectedLedger != null)
                  ? 'বর্তমান বকেয়া: ৳${_selectedLedger!.balanceRemaining.toStringAsFixed(0)}'
                  : null,
              helperStyle: TextStyle(
                color: Theme.of(context).colorScheme.secondary,
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
            ),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),

          const SizedBox(height: 16),
          TextField(
            controller: _noteController,
            decoration: const InputDecoration(
              labelText: 'Note (Optional)',
              border: OutlineInputBorder(),
            ),
          ),
          if (!_isPayment) ...[
            const SizedBox(height: 16),
            InkWell(
              onTap: () async {
                final selected = await showDatePicker(
                  context: context,
                  initialDate: DateTime.now().add(const Duration(days: 7)),
                  firstDate: DateTime.now(),
                  lastDate: DateTime.now().add(const Duration(days: 365)),
                );
                if (selected != null) {
                  setState(() => _dueDate = selected);
                }
              },
              child: InputDecorator(
                decoration: const InputDecoration(
                  labelText: 'Due Date (Optional)',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.calendar_today),
                ),
                child: Text(
                  _dueDate != null
                      ? DateFormat('MMM dd, yyyy').format(_dueDate!)
                      : 'Select Date',
                ),
              ),
            ),
          ],
          const SizedBox(height: 24),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
              backgroundColor: _isPayment
                  ? Colors.green
                  : Theme.of(context).colorScheme.secondary,
              foregroundColor: Colors.white,
            ),
            onPressed: _isLoading ? null : _submit,
            child: _isLoading
                ? const CircularProgressIndicator(color: Colors.white)
                : Text('Save ${_isPayment ? 'Payment' : 'Due'}'),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Future<void> _submit() async {
    final amountText = _amountController.text.trim();
    final amount = double.tryParse(amountText);

    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please enter a valid amount')));
      return;
    }

    final phone = _phoneController.text.trim();
    final name = _nameController.text.trim();
    if (phone.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Please select or enter a customer phone')));
      return;
    }

    if (_isPayment) {
      final currentBalance = _selectedLedger?.balanceRemaining ?? 0.0;
      if (amount > currentBalance) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(
                  'ভুল! পরিশোধের পরিমাণ বকেয়া (৳${currentBalance.toStringAsFixed(0)}) টাকার চেয়ে বেশি হতে পারবে না।')),
        );
        return;
      }
    }

    setState(() => _isLoading = true);

    try {
      final firestore = FirestoreService();
      String ledgerId;

      if (_selectedLedger != null) {
        ledgerId = _selectedLedger!.id;
      } else {
        final existing = await firestore.findExistingLedger(phone: phone);
        if (existing != null) {
          ledgerId = existing.id;
        } else {
          ledgerId = await firestore.createLedgerProfile(
            customerName: name.isEmpty ? 'New Customer' : name,
            phone: phone,
            initialDue: 0,
          );
        }
      }

      if (_isPayment) {
        await firestore.recordPaymentToLedger(
          ledgerId: ledgerId,
          amount: amount,
          note: _noteController.text.trim(),
        );
      } else {
        String finalNote = _noteController.text.trim();
        if (_dueDate != null) {
          final dueStr = DateFormat('MMM dd, yyyy').format(_dueDate!);
          finalNote +=
              finalNote.isEmpty ? 'Due on: $dueStr' : ' (Due on: $dueStr)';
        }
        await firestore.addDueToLedger(
          ledgerId: ledgerId,
          amount: amount,
          note: finalNote,
        );
      }

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(
                '${_isPayment ? 'Payment' : 'Due'} recorded successfully')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }
}
