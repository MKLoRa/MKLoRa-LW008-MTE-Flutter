import 'package:flutter/foundation.dart';

import '../models/product_type.dart';

/// Holds the user-selected product type for the current app session.
final appProductTypeController = ProductTypeController();

class ProductTypeController extends ChangeNotifier {
  int? _selectedCode;

  int? get selectedCode => _selectedCode;

  bool get hasSelection => _selectedCode != null;

  ProductType get selected => ProductType.fromCode(_selectedCode ?? ProductType.mte.code);

  bool get isLw011Mt => _selectedCode == ProductType.mt.code;

  void select(int code) {
    if (_selectedCode == code) {
      return;
    }
    _selectedCode = code;
    notifyListeners();
  }

  void clearSelection() {
    if (_selectedCode == null) {
      return;
    }
    _selectedCode = null;
    notifyListeners();
  }
}
