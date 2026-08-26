import 'package:flutter/material.dart';
import 'dart:math';

class UtilityCalculatorsScreen extends StatelessWidget {
  const UtilityCalculatorsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('ইউটিলিটি ক্যালকুলেটর'),
          bottom: const TabBar(
            indicatorColor: Colors.white,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            tabs: [
              Tab(text: 'EMI ক্যালকুলেটর'),
              Tab(text: 'ট্যাক্স ক্যালকুলেটর'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            EmiCalculatorTab(),
            TaxCalculatorTab(),
          ],
        ),
      ),
    );
  }
}

class EmiCalculatorTab extends StatefulWidget {
  const EmiCalculatorTab({super.key});

  @override
  State<EmiCalculatorTab> createState() => _EmiCalculatorTabState();
}

class _EmiCalculatorTabState extends State<EmiCalculatorTab> {
  final _amountController = TextEditingController();
  final _rateController = TextEditingController();
  final _monthsController = TextEditingController();

  double _monthlyEmi = 0;
  double _totalInterest = 0;
  double _totalPayment = 0;

  void _calculateEmi() {
    double principal = double.tryParse(_amountController.text) ?? 0;
    double rate = double.tryParse(_rateController.text) ?? 0;
    int months = int.tryParse(_monthsController.text) ?? 0;

    if (principal > 0 && rate > 0 && months > 0) {
      double r = rate / (12 * 100);
      double emi = (principal * r * pow(1 + r, months)) / (pow(1 + r, months) - 1);

      setState(() {
        _monthlyEmi = emi;
        _totalPayment = emi * months;
        _totalInterest = _totalPayment - principal;
      });
    } else {
        setState(() {
          _monthlyEmi = 0;
          _totalInterest = 0;
          _totalPayment = 0;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildTextField('লোনের পরিমাণ (৳)', _amountController),
          const SizedBox(height: 12),
          _buildTextField('সুদের হার (%)', _rateController),
          const SizedBox(height: 12),
          _buildTextField('সময়কাল (মাস)', _monthsController),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: _calculateEmi,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF50C878),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text('হিসাব করুন', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          ),
          const SizedBox(height: 24),
          if (_monthlyEmi > 0)
            Card(
              color: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    _buildResultRow('মাসিক EMI:', _monthlyEmi),
                    const Divider(),
                    _buildResultRow('মোট সুদ:', _totalInterest),
                    const Divider(),
                    _buildResultRow('মোট পরিশোধ:', _totalPayment),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildTextField(String label, TextEditingController controller) {
    return TextField(
      controller: controller,
      keyboardType: TextInputType.number,
      decoration: InputDecoration(
        labelText: label,
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF50C878))),
      ),
    );
  }

  Widget _buildResultRow(String label, double amount) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 16, color: Colors.black87)),
          Text('৳${amount.toStringAsFixed(2)}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF50C878))),
        ],
      ),
    );
  }
}

class TaxCalculatorTab extends StatefulWidget {
  const TaxCalculatorTab({super.key});

  @override
  State<TaxCalculatorTab> createState() => _TaxCalculatorTabState();
}

class _TaxCalculatorTabState extends State<TaxCalculatorTab> {
  final _amountController = TextEditingController();
  final _taxRateController = TextEditingController();

  double _taxAmount = 0;
  double _totalAmount = 0;

  void _calculateTax() {
    double amount = double.tryParse(_amountController.text) ?? 0;
    double rate = double.tryParse(_taxRateController.text) ?? 0;

    if (amount > 0 && rate > 0) {
      double tax = amount * (rate / 100);
      setState(() {
        _taxAmount = tax;
        _totalAmount = amount + tax;
      });
    } else {
      setState(() {
        _taxAmount = 0;
        _totalAmount = 0;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _amountController,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: 'মূল্য (৳)',
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF50C878))),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _taxRateController,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: 'ভ্যাট/ট্যাক্স হার (%)',
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF50C878))),
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: _calculateTax,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF50C878),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text('হিসাব করুন', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          ),
          const SizedBox(height: 24),
          if (_totalAmount > 0)
            Card(
              color: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    _buildResultRow('ভ্যাট/ট্যাক্স:', _taxAmount),
                    const Divider(),
                    _buildResultRow('সর্বমোট মূল্য:', _totalAmount),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildResultRow(String label, double amount) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 16, color: Colors.black87)),
          Text('৳${amount.toStringAsFixed(2)}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF50C878))),
        ],
      ),
    );
  }
}
