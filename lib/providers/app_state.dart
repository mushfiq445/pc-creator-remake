import 'package:flutter/foundation.dart';
import '../models/customer_ledger.dart';
import '../models/product.dart';
import '../services/firestore_service.dart';

class AppState extends ChangeNotifier {
  final FirestoreService _firestoreService = FirestoreService();

  List<CustomerLedger> _ledgers = [];
  List<Product> _products = [];
  bool _productsLoaded = false;
  bool _ledgersLoaded = false;

  List<CustomerLedger> get ledgers => _ledgers;
  List<Product> get products => _products;
  bool get isLoading => !(_productsLoaded && _ledgersLoaded);

  AppState() {
    _initStreams();
  }

  void _initStreams() {
    _firestoreService.streamProducts().listen((productsList) {
      _products = productsList;
      _productsLoaded = true;
      notifyListeners();
    });

    _firestoreService.streamCustomerLedgers().listen((ledgersList) {
      _ledgers = ledgersList;
      _ledgersLoaded = true;
      notifyListeners();
    });
  }
}
