import 'dart:io';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:csv/csv.dart';
import 'package:uuid/uuid.dart';
import '../services/database_helper.dart';
import '../models/product.dart';
import '../models/party.dart';
import '../utils/bd_time.dart';

class ImportDataScreen extends StatefulWidget {
  const ImportDataScreen({super.key});

  @override
  State<ImportDataScreen> createState() => _ImportDataScreenState();
}

class _ImportDataScreenState extends State<ImportDataScreen> {
  int _currentStep = 0;
  String _selectedDataType = 'Products';
  final List<String> _dataTypes = ['Products', 'Parties'];

  File? _selectedFile;
  List<List<dynamic>> _csvData = [];
  bool _isImporting = false;
  int _importedCount = 0;

  Future<void> _pickFile() async {
    try {
      List<PlatformFile> result = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['csv'],
      );

      if (result.isNotEmpty && result.first.path != null) {
        setState(() {
          _selectedFile = File(result.first.path!);
          _currentStep = 1; // Move to review step
        });
        _parseCsv();
      }
    } catch (e) {
      _showError('Error picking file: $e');
    }
  }

  Future<void> _parseCsv() async {
    if (_selectedFile == null) return;

    try {
      final content = await _selectedFile!.readAsString();
      final fields = Csv().decode(content);

      setState(() {
        _csvData = fields;
      });
    } catch (e) {
      _showError('Error parsing CSV: $e');
    }
  }

  Future<void> _importData() async {
    if (_csvData.isEmpty || _csvData.length <= 1) {
      _showError('CSV file is empty or only contains headers.');
      return;
    }

    setState(() {
      _isImporting = true;
      _importedCount = 0;
    });

    try {
      // Assuming first row is header
      final dataRows = _csvData.sublist(1);
      final now = BdTime.now().toIso8601String();

      for (var row in dataRows) {
        if (row.isEmpty) continue;

        if (_selectedDataType == 'Products') {
          // Expected columns: Name, Code, Price, Stock
          if (row.length >= 4) {
            final name = row[0].toString();
            final code = row[1].toString();
            final price = double.tryParse(row[2].toString()) ?? 0.0;
            final stock = int.tryParse(row[3].toString()) ?? 0;

            final product = Product(
              id: const Uuid().v4(),
              code: code,
              name: name,
              description: '',
              price: price,
              stockQuantity: stock,
              imageBase64: '',
              createdAt: now,
            );
            await DatabaseHelper.instance.insertProduct(product);
            _importedCount++;
          }
        } else if (_selectedDataType == 'Parties') {
          // Expected columns: Name, Phone, Type, Balance, Address
          if (row.length >= 5) {
            final name = row[0].toString();
            final phone = row[1].toString();
            final type = row[2].toString(); // e.g., 'Customer' or 'Supplier'
            final balance = double.tryParse(row[3].toString()) ?? 0.0;
            final address = row[4].toString();

            final party = Party(
              id: const Uuid().v4(),
              name: name,
              phone: phone,
              type: type.toLowerCase() == 'supplier' ? 'Supplier' : 'Customer',
              balance: balance,
              address: address,
              createdAt: now,
            );
            await DatabaseHelper.instance.insertParty(party);
            _importedCount++;
          }
        }
      }

      setState(() {
        _currentStep = 2; // Move to completion step
        _isImporting = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
           SnackBar(content: Text('সফলভাবে $_importedCount টি রেকর্ড ইম্পোর্ট করা হয়েছে')),
        );
      }

    } catch (e) {
      setState(() => _isImporting = false);
      _showError('Error importing data: $e');
    }
  }

  void _showError(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message, style: const TextStyle(color: Colors.white)), backgroundColor: Colors.red));
    }
  }

  void _reset() {
      setState(() {
        _currentStep = 0;
        _selectedFile = null;
        _csvData = [];
        _isImporting = false;
        _importedCount = 0;
      });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('ডেটা ইম্পোর্ট'),
      ),
      body: Stepper(
        currentStep: _currentStep,
        onStepCancel: () {
          if (_currentStep > 0) {
            setState(() => _currentStep -= 1);
          } else {
             Navigator.pop(context);
          }
        },
        onStepContinue: () {
          if (_currentStep == 0) {
            _pickFile();
          } else if (_currentStep == 1) {
            _importData();
          } else if (_currentStep == 2) {
             _reset();
          }
        },
        controlsBuilder: (context, details) {
           if (_isImporting) {
               return const Padding(
                   padding: EdgeInsets.only(top: 16.0),
                   child: CircularProgressIndicator(),
               );
           }

           return Padding(
             padding: const EdgeInsets.only(top: 16.0),
             child: Row(
               children: [
                 if (_currentStep < 2)
                   ElevatedButton(
                     onPressed: details.onStepContinue,
                     style: ElevatedButton.styleFrom(
                         backgroundColor: const Color(0xFF50C878),
                         foregroundColor: Colors.white
                     ),
                     child: Text(_currentStep == 0 ? 'ফাইল নির্বাচন করুন' : 'ইম্পোর্ট শুরু করুন'),
                   ),
                 if (_currentStep == 2)
                   ElevatedButton(
                     onPressed: details.onStepContinue,
                     style: ElevatedButton.styleFrom(
                         backgroundColor: const Color(0xFF50C878),
                         foregroundColor: Colors.white
                     ),
                     child: const Text('নতুন ইম্পোর্ট করুন'),
                   ),
                 const SizedBox(width: 8),
                 if (_currentStep < 2)
                   TextButton(
                     onPressed: details.onStepCancel,
                     child: const Text('বাতিল', style: TextStyle(color: Colors.grey)),
                   ),
               ],
             ),
           );
        },
        steps: [
          Step(
            title: const Text('ফাইল নির্বাচন'),
            content: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('কোন ধরনের ডেটা ইম্পোর্ট করবেন তা নির্বাচন করুন এবং একটি .csv ফাইল আপলোড করুন।'),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: _selectedDataType,
                  decoration: const InputDecoration(
                    labelText: 'ডেটার ধরন',
                    border: OutlineInputBorder(),
                  ),
                  items: _dataTypes.map((String type) {
                    return DropdownMenuItem<String>(
                      value: type,
                      child: Text(type == 'Products' ? 'ইনভেন্টরি (Products)' : 'পার্টি (Parties)'),
                    );
                  }).toList(),
                  onChanged: (String? newValue) {
                    setState(() {
                      _selectedDataType = newValue!;
                    });
                  },
                ),
                const SizedBox(height: 16),
                const Text('স্যাম্পল CSV ফরম্যাট:'),
                const SizedBox(height: 8),
                Container(
                    padding: const EdgeInsets.all(8),
                    color: Colors.grey.shade100,
                    child: Text(
                        _selectedDataType == 'Products'
                            ? 'Name, Code, Price, Stock\nRing, R-001, 1500, 10\nNecklace, N-002, 2500, 5'
                            : 'Name, Phone, Type, Balance, Address\nJohn Doe, 01711..., Customer, 0, Dhaka\nJane Smith, 01822..., Supplier, 500, Sylhet',
                        style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
                    ),
                ),
              ],
            ),
            isActive: _currentStep >= 0,
            state: _currentStep > 0 ? StepState.complete : StepState.indexed,
          ),
          Step(
            title: const Text('ডেটা রিভিউ'),
            content: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (_selectedFile != null)
                  Text('নির্বাচিত ফাইল: ${_selectedFile!.path.split('/').last}', style: const TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Text('মোট রেকর্ড পাওয়া গেছে: ${_csvData.isEmpty ? 0 : _csvData.length - 1}'),
                const SizedBox(height: 16),
                if (_csvData.isNotEmpty)
                  Container(
                    height: 200,
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey.shade300),
                    ),
                    child: ListView.builder(
                      itemCount: _csvData.length > 6 ? 6 : _csvData.length, // Show up to 5 rows + header
                      itemBuilder: (context, index) {
                        return Container(
                          color: index == 0 ? Colors.grey.shade200 : null,
                          padding: const EdgeInsets.all(8.0),
                          child: Text(_csvData[index].join(', '), style: TextStyle(fontWeight: index == 0 ? FontWeight.bold : FontWeight.normal)),
                        );
                      },
                    ),
                  ),
                  if (_csvData.length > 6)
                     const Padding(
                       padding: EdgeInsets.all(8.0),
                       child: Text('... আরো রেকর্ড আছে'),
                     ),
              ],
            ),
            isActive: _currentStep >= 1,
             state: _currentStep > 1 ? StepState.complete : StepState.indexed,
          ),
          Step(
            title: const Text('সম্পূর্ণ'),
            content: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                    const Icon(Icons.check_circle, color: Colors.green, size: 48),
                    const SizedBox(height: 16),
                    Text('সফলভাবে $_importedCount টি রেকর্ড ইম্পোর্ট করা হয়েছে!', style: const TextStyle(fontSize: 16)),
                ],
            ),
            isActive: _currentStep >= 2,
          ),
        ],
      ),
    );
  }
}
