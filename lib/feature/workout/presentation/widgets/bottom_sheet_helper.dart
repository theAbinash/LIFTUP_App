import 'package:flutter/material.dart';
import 'package:liftup/feature/workout/domain/entities/bottom_sheet_menu.dart';
import 'package:liftup/feature/workout/presentation/widgets/custom_bottomsheet.dart';

Future<void> showCustomBottomSheet(
  BuildContext context,
  String title,
  List<BottomSheetMenu> items,
) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => CustomBottomsheet(title: title, items: items),
  );
}
