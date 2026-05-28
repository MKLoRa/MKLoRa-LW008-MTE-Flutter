import 'package:flutter/material.dart';

import '../../models/product_type.dart';
import '../../viewmodels/ble_scan_view_model.dart';

Future<int?> showProductTypePickerDialog(BuildContext context) {
  return showDialog<int>(
    context: context,
    barrierDismissible: false,
    builder: (context) {
      return AlertDialog(
        title: const Text('Select Device Type'),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.separated(
            shrinkWrap: true,
            itemCount: ProductType.values.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final type = ProductType.values[index];
              return ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Image.asset(
                  type.logoAsset,
                  width: 40,
                  height: 40,
                  fit: BoxFit.contain,
                ),
                title: Text(type.name),
                subtitle: Text('0x${type.code.toRadixString(16).padLeft(2, '0').toUpperCase()}'),
                onTap: () => Navigator.of(context).pop(type.code),
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(ProductType.mte.code),
            child: Text(
              'Default (${ProductType.mte.name})',
              style: const TextStyle(color: BleScanViewModel.titleBarColor),
            ),
          ),
        ],
      );
    },
  );
}
