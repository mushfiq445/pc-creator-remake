import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../services/database_helper.dart';
import '../models/app_transaction.dart';
import '../models/party.dart';

class QuickEntryScreen extends StatefulWidget {
  const QuickEntryScreen({super.key});

  @override
  State<QuickEntryScreen> createState() => _QuickEntryScreenState();
}

class _QuickEntryScreenState extends State<QuickEntryScreen> {
  String _selectedType = 'sale'; // sale, purchase, payment_in, payment_out, expense, other_income
  String _displayAmount = '0';
  String _note = '';
  String? _selectedPartyId;

  // Transaction Types Data
  final List<Map<String, String>> _transactionTypes = [
    {'type': 'sale', 'label': 'বিক্রি'},
    {'type': 'purchase', 'label': 'ক্রয়'},
    {'type': 'payment_in', 'label': 'পেমেন্ট ইন'},
    {'type': 'payment_out', 'label': 'পেমেন্ট আউট'},
    {'type': 'expense', 'label': 'খরচ'},
    {'type': 'other_income', 'label': 'অন্যান্য আয়'},
  ];

  // Calculator Logic
  double _operand1 = 0;
  String _operator = '';
  bool _isNewOperand = true;

  void _onCalculatorPress(String text) {
    setState(() {
      if (text == 'AC') {
        _displayAmount = '0';
        _operand1 = 0;
        _operator = '';
        _isNewOperand = true;
      } else if (text == '=') {
        if (_operator.isNotEmpty) {
          _calculateResult();
          _operator = '';
          _isNewOperand = true;
        }
      } else if (['+', '-', '×', '÷', '%'].contains(text)) {
        if (_operator.isNotEmpty && !_isNewOperand) {
          _calculateResult();
        }
        _operand1 = double.tryParse(_displayAmount) ?? 0;
        _operator = text;
        _isNewOperand = true;
      } else {
        if (_isNewOperand) {
          _displayAmount = text == '.' ? '0.' : text;
          _isNewOperand = false;
        } else {
          if (text == '.' && _displayAmount.contains('.')) return;
          _displayAmount += text;
        }
        if (_displayAmount.length > 1 && _displayAmount.startsWith('0') && !_displayAmount.startsWith('0.')) {
            _displayAmount = _displayAmount.substring(1);
        }
      }
    });
  }

  void _calculateResult() {
    double operand2 = double.tryParse(_displayAmount) ?? 0;
    double result = 0;

    switch (_operator) {
      case '+':
        result = _operand1 + operand2;
        break;
      case '-':
        result = _operand1 - operand2;
        break;
      case '×':
        result = _operand1 * operand2;
        break;
      case '÷':
        result = operand2 != 0 ? _operand1 / operand2 : 0;
        break;
      case '%':
        result = _operand1 * (operand2 / 100);
        break;
    }

    // Format to remove trailing zeros
    String resultString = result.toStringAsFixed(2);
    if(resultString.endsWith('.00')) {
      resultString = resultString.substring(0, resultString.length - 3);
    }

    _displayAmount = resultString;
  }

  Future<void> _recordTransaction() async {
    final amount = double.tryParse(_displayAmount) ?? 0;
    if (amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('অ্যামাউন্ট শূন্যের বেশি হতে হবে')),
      );
      return;
    }

    if (['sale', 'purchase', 'payment_in', 'payment_out'].contains(_selectedType) && _selectedPartyId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('অনুগ্রহ করে পার্টি নির্বাচন করুন')),
      );
      return;
    }

    final transaction = AppTransaction(
      id: const Uuid().v4(),
      partyId: _selectedPartyId ?? 'none',
      type: _selectedType,
      amount: amount,
      note: _note,
      date: DateTime.now().toIso8601String(),
      createdAt: DateTime.now().toIso8601String(),
    );

    try {
      await DatabaseHelper.instance.insertTransaction(transaction);

      // Update Party Balance if applicable
      if (_selectedPartyId != null) {
        // Fetch current party
        final parties = await DatabaseHelper.instance.getAllParties();
        final party = parties.firstWhere((p) => p.id == _selectedPartyId);

        double newBalance = party.balance;
        if (_selectedType == 'sale' || _selectedType == 'payment_out') {
           newBalance += amount; // Increases receivable / decreases payable (simplified)
        } else if (_selectedType == 'purchase' || _selectedType == 'payment_in') {
           newBalance -= amount; // Decreases receivable / increases payable
        }

        final updatedParty = Party(
          id: party.id,
          name: party.name,
          phone: party.phone,
          type: party.type,
          balance: newBalance,
          address: party.address,
          createdAt: party.createdAt,
        );

        await DatabaseHelper.instance.updateParty(updatedParty);
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('ট্রানজেকশন সফলভাবে রেকর্ড করা হয়েছে!')),
      );

      // Reset
      setState(() {
        _onCalculatorPress('AC');
        _note = '';
        _selectedPartyId = null;
      });

    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('এরর: $e')),
      );
    }
  }

  // Temporary function to mock party selection
  Future<void> _selectParty() async {
    // In a real app, this would open a modal/screen to select a party
    // For now, let's create a dummy party if none exists and select it
    final dbHelper = DatabaseHelper.instance;
    final parties = await dbHelper.getAllParties();

    if (parties.isEmpty) {
        final dummyParty = Party(
            id: const Uuid().v4(),
            name: 'রহিম ট্রেডার্স (Dummy)',
            phone: '01711223344',
            type: 'customer',
            balance: 0,
            address: 'Dhaka',
            createdAt: DateTime.now().toIso8601String(),
        );
        await dbHelper.insertParty(dummyParty);
        setState(() {
            _selectedPartyId = dummyParty.id;
        });
    } else {
        setState(() {
            _selectedPartyId = parties.first.id;
        });
    }

    ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('পার্টি নির্বাচিত হয়েছে (Demo)')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('দ্রুত এন্ট্রি'),
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Transaction Type Selector
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: _transactionTypes.map((typeObj) {
                        final isSelected = _selectedType == typeObj['type'];
                        return Padding(
                          padding: const EdgeInsets.only(right: 8.0),
                          child: ChoiceChip(
                            label: Text(
                              typeObj['label']!,
                              style: TextStyle(
                                color: isSelected ? Colors.white : Colors.black87,
                                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                              ),
                            ),
                            selected: isSelected,
                            selectedColor: const Color(0xFF50C878),
                            backgroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                              side: BorderSide(
                                color: isSelected ? const Color(0xFF50C878) : Colors.grey.shade300,
                              ),
                            ),
                            onSelected: (bool selected) {
                              if (selected) {
                                setState(() {
                                  _selectedType = typeObj['type']!;
                                });
                              }
                            },
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Display Amount
                  Container(
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.05),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Text(
                      '৳ $_displayAmount',
                      style: const TextStyle(
                        fontSize: 48,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF333333),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Party Selection
                  if (['sale', 'purchase', 'payment_in', 'payment_out'].contains(_selectedType))
                    InkWell(
                      onTap: _selectParty,
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.grey.shade200),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.person_outline, color: Color(0xFF50C878)),
                            const SizedBox(width: 12),
                            Text(
                              _selectedPartyId != null ? 'পার্টি নির্বাচিত' : 'পার্টি নির্বাচন করুন',
                              style: TextStyle(
                                fontSize: 16,
                                color: _selectedPartyId != null ? Colors.black87 : Colors.grey.shade600,
                              ),
                            ),
                            const Spacer(),
                            const Icon(Icons.chevron_right, color: Colors.grey),
                          ],
                        ),
                      ),
                    )
                  else if (['expense', 'other_income'].contains(_selectedType))
                    InkWell(
                      onTap: () {
                        // TODO: Implement Category Selection
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('ক্যাটাগরি নির্বাচন করুন (Coming soon)')),
                        );
                      },
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.grey.shade200),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.category_outlined, color: Color(0xFF50C878)),
                            const SizedBox(width: 12),
                            Text(
                              'ক্যাটাগরি নির্বাচন করুন',
                              style: TextStyle(
                                fontSize: 16,
                                color: Colors.grey.shade600,
                              ),
                            ),
                            const Spacer(),
                            const Icon(Icons.chevron_right, color: Colors.grey),
                          ],
                        ),
                      ),
                    ),

                  const SizedBox(height: 12),

                  // Note Field
                  TextField(
                    decoration: InputDecoration(
                      hintText: 'নোট যোগ করুন (ঐচ্ছিক)',
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: Colors.grey.shade200),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: Colors.grey.shade200),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Color(0xFF50C878)),
                      ),
                      prefixIcon: const Icon(Icons.note_alt_outlined, color: Colors.grey),
                    ),
                    onChanged: (val) {
                      _note = val;
                    },
                  ),
                ],
              ),
            ),
          ),

          // Calculator UI
          Container(
            color: Colors.white,
            padding: const EdgeInsets.only(bottom: 24, top: 16, left: 16, right: 16),
            child: Column(
              children: [
                _buildCalcRow(['AC', '÷', '×', 'backspace']),
                const SizedBox(height: 12),
                _buildCalcRow(['7', '8', '9', '-']),
                const SizedBox(height: 12),
                _buildCalcRow(['4', '5', '6', '+']),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: Column(
                        children: [
                          _buildCalcRow(['1', '2', '3']),
                          const SizedBox(height: 12),
                          _buildCalcRow(['%', '0', '.']),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 1,
                      child: SizedBox(
                        height: 140, // Match height of two rows + spacing
                        child: _buildCalcBtn('=', isOperator: true),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton(
                    onPressed: _recordTransaction,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF50C878),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 0,
                    ),
                    child: const Text(
                      'রেকর্ড করুন',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          )
        ],
      ),
    );
  }

  Widget _buildCalcRow(List<String> buttons) {
    return Row(
      children: buttons.map((btn) {
        bool isLast = buttons.last == btn;
        bool isOperator = ['÷', '×', '-', '+', '=', 'AC', 'backspace', '%'].contains(btn);

        Widget buttonWidget;
        if (btn == 'backspace') {
          buttonWidget = _buildIconBtn(Icons.backspace_outlined);
        } else {
           buttonWidget = _buildCalcBtn(btn, isOperator: isOperator);
        }

        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(right: isLast ? 0 : 12.0),
            child: AspectRatio(
              aspectRatio: 1.2,
              child: buttonWidget,
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildCalcBtn(String text, {bool isOperator = false}) {
    final isAc = text == 'AC';
    final isEquals = text == '=';

    Color textColor = Colors.black87;
    Color bgColor = const Color(0xFFF5F5F5);

    if (isAc) {
      textColor = Colors.red;
    } else if (isOperator && !isEquals) {
      textColor = const Color(0xFF50C878);
    } else if (isEquals) {
      textColor = Colors.white;
      bgColor = const Color(0xFF50C878);
    }

    return Material(
      color: bgColor,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _onCalculatorPress(text),
        child: Center(
          child: Text(
            text,
            style: TextStyle(
              fontSize: 24,
              fontWeight: isOperator ? FontWeight.bold : FontWeight.normal,
              color: textColor,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildIconBtn(IconData icon) {
    return Material(
      color: const Color(0xFFF5F5F5),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
            if (_displayAmount.length > 1) {
                setState(() {
                    _displayAmount = _displayAmount.substring(0, _displayAmount.length - 1);
                });
            } else {
                setState(() {
                    _displayAmount = '0';
                    _isNewOperand = true;
                });
            }
        },
        child: Center(
          child: Icon(
            icon,
            color: const Color(0xFF50C878),
          ),
        ),
      ),
    );
  }
}
