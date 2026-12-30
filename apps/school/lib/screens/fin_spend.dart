import 'package:material_ui/material_ui.dart' hide Icons;
import 'finance_data.dart';
class FinExpenditure extends StatelessWidget { const FinExpenditure({super.key, required this.n, this.start}); final FinanceNumbers n; final String? start; @override Widget build(BuildContext context) => const SizedBox(); }
class FinBudgets extends StatelessWidget { const FinBudgets({super.key, this.start}); final String? start; @override Widget build(BuildContext context) => const SizedBox(); }
