import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/transaction.dart';
import '../database/database_helper.dart';

enum ReportPeriod { monthly, quarterly }

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  ReportPeriod _selectedPeriod = ReportPeriod.monthly;
  DateTime _selectedDate = DateTime.now();
  List<KakeboTransaction> _transactions = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadReport();
  }

  Future<void> _loadReport() async {
    setState(() => _isLoading = true);

    final DateTimeRange range = _getDateRange();
    final transactions = await DatabaseHelper.instance.getTransactionsByDateRange(
      range.start,
      range.end,
    );

    setState(() {
      _transactions = transactions;
      _isLoading = false;
    });
  }

  DateTimeRange _getDateRange() {
    if (_selectedPeriod == ReportPeriod.monthly) {
      final start = DateTime(_selectedDate.year, _selectedDate.month, 1);
      final end = DateTime(_selectedDate.year, _selectedDate.month + 1, 0, 23, 59, 59);
      return DateTimeRange(start: start, end: end);
    } else {
      // Quarterly
      final quarter = ((_selectedDate.month - 1) ~/ 3) + 1;
      final startMonth = (quarter - 1) * 3 + 1;
      final start = DateTime(_selectedDate.year, startMonth, 1);
      final end = DateTime(_selectedDate.year, startMonth + 3, 0, 23, 59, 59);
      return DateTimeRange(start: start, end: end);
    }
  }

  Map<String, double> _getExpensesByCategory() {
    final Map<String, double> expenses = {};
    for (var transaction in _transactions) {
      if (transaction.isExpense) {
        expenses[transaction.category] =
            (expenses[transaction.category] ?? 0) + transaction.amount;
      }
    }
    return expenses;
  }

  Map<String, double> _getIncomeByCategory() {
    final Map<String, double> income = {};
    for (var transaction in _transactions) {
      if (!transaction.isExpense) {
        income[transaction.category] =
            (income[transaction.category] ?? 0) + transaction.amount;
      }
    }
    return income;
  }

  double _getTotalExpenses() {
    return _transactions
        .where((t) => t.isExpense)
        .fold<double>(0.0, (sum, t) => sum + t.amount);
  }

  double _getTotalIncome() {
    return _transactions
        .where((t) => !t.isExpense)
        .fold<double>(0.0, (sum, t) => sum + t.amount);
  }

  String _getPeriodLabel() {
    if (_selectedPeriod == ReportPeriod.monthly) {
      return DateFormat('MMMM yyyy', 'fr_FR').format(_selectedDate);
    } else {
      final quarter = ((_selectedDate.month - 1) ~/ 3) + 1;
      return 'T$quarter ${_selectedDate.year}';
    }
  }

  void _previousPeriod() {
    setState(() {
      if (_selectedPeriod == ReportPeriod.monthly) {
        _selectedDate = DateTime(_selectedDate.year, _selectedDate.month - 1);
      } else {
        _selectedDate = DateTime(_selectedDate.year, _selectedDate.month - 3);
      }
    });
    _loadReport();
  }

  void _nextPeriod() {
    setState(() {
      if (_selectedPeriod == ReportPeriod.monthly) {
        _selectedDate = DateTime(_selectedDate.year, _selectedDate.month + 1);
      } else {
        _selectedDate = DateTime(_selectedDate.year, _selectedDate.month + 3);
      }
    });
    _loadReport();
  }

  @override
  Widget build(BuildContext context) {
    final expensesByCategory = _getExpensesByCategory();
    final incomeByCategory = _getIncomeByCategory();
    final totalExpenses = _getTotalExpenses();
    final totalIncome = _getTotalIncome();
    final balance = totalIncome - totalExpenses;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Rapports'),
      ),
      body: Column(
        children: [
          // Period selector
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: SegmentedButton<ReportPeriod>(
              segments: const [
                ButtonSegment<ReportPeriod>(
                  value: ReportPeriod.monthly,
                  label: Text('Mensuel'),
                  icon: Icon(Icons.calendar_view_month),
                ),
                ButtonSegment<ReportPeriod>(
                  value: ReportPeriod.quarterly,
                  label: Text('Trimestriel'),
                  icon: Icon(Icons.calendar_view_week),
                ),
              ],
              selected: {_selectedPeriod},
              onSelectionChanged: (Set<ReportPeriod> newSelection) {
                setState(() {
                  _selectedPeriod = newSelection.first;
                });
                _loadReport();
              },
            ),
          ),

          // Period navigation
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  icon: const Icon(Icons.chevron_left),
                  onPressed: _previousPeriod,
                ),
                Text(
                  _getPeriodLabel(),
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                IconButton(
                  icon: const Icon(Icons.chevron_right),
                  onPressed: _nextPeriod,
                ),
              ],
            ),
          ),

          const Divider(),

          // Report content
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _transactions.isEmpty
                    ? const Center(
                        child: Text(
                          'Aucune transaction pour cette période',
                          style: TextStyle(fontSize: 16, color: Colors.grey),
                        ),
                      )
                    : SingleChildScrollView(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Summary cards
                            Row(
                              children: [
                                Expanded(
                                  child: Card(
                                    color: Colors.red.shade50,
                                    child: Padding(
                                      padding: const EdgeInsets.all(16),
                                      child: Column(
                                        children: [
                                          const Text('Dépenses',
                                              style: TextStyle(fontWeight: FontWeight.bold)),
                                          const SizedBox(height: 8),
                                          Text(
                                            '${totalExpenses.toStringAsFixed(2)} €',
                                            style: const TextStyle(
                                              fontSize: 20,
                                              color: Colors.red,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Card(
                                    color: Colors.green.shade50,
                                    child: Padding(
                                      padding: const EdgeInsets.all(16),
                                      child: Column(
                                        children: [
                                          const Text('Recettes',
                                              style: TextStyle(fontWeight: FontWeight.bold)),
                                          const SizedBox(height: 8),
                                          Text(
                                            '${totalIncome.toStringAsFixed(2)} €',
                                            style: const TextStyle(
                                              fontSize: 20,
                                              color: Colors.green,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Card(
                              color: balance >= 0 ? Colors.blue.shade50 : Colors.orange.shade50,
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    const Text('Solde',
                                        style: TextStyle(
                                            fontWeight: FontWeight.bold, fontSize: 16)),
                                    Text(
                                      '${balance.toStringAsFixed(2)} €',
                                      style: TextStyle(
                                        fontSize: 20,
                                        color: balance >= 0 ? Colors.blue : Colors.orange,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),

                            const SizedBox(height: 24),

                            // Expenses by category
                            if (expensesByCategory.isNotEmpty) ...[
                              const Text(
                                'Dépenses par catégorie',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 8),
                              ...expensesByCategory.entries.map((entry) {
                                final percentage = (entry.value / totalExpenses * 100);
                                return Card(
                                  child: Padding(
                                    padding: const EdgeInsets.all(12),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                          children: [
                                            Text(entry.key,
                                                style: const TextStyle(
                                                    fontWeight: FontWeight.w500)),
                                            Text(
                                              '${entry.value.toStringAsFixed(2)} €',
                                              style: const TextStyle(
                                                  fontWeight: FontWeight.bold),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 4),
                                        LinearProgressIndicator(
                                          value: percentage / 100,
                                          backgroundColor: Colors.grey.shade200,
                                          valueColor: AlwaysStoppedAnimation<Color>(
                                              Colors.red.shade300),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          '${percentage.toStringAsFixed(1)}% des dépenses',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: Colors.grey.shade600,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              }).toList(),
                            ],

                            const SizedBox(height: 24),

                            // Income by category
                            if (incomeByCategory.isNotEmpty) ...[
                              const Text(
                                'Recettes par catégorie',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 8),
                              ...incomeByCategory.entries.map((entry) {
                                final percentage = (entry.value / totalIncome * 100);
                                return Card(
                                  child: Padding(
                                    padding: const EdgeInsets.all(12),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                          children: [
                                            Text(entry.key,
                                                style: const TextStyle(
                                                    fontWeight: FontWeight.w500)),
                                            Text(
                                              '${entry.value.toStringAsFixed(2)} €',
                                              style: const TextStyle(
                                                  fontWeight: FontWeight.bold),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 4),
                                        LinearProgressIndicator(
                                          value: percentage / 100,
                                          backgroundColor: Colors.grey.shade200,
                                          valueColor: AlwaysStoppedAnimation<Color>(
                                              Colors.green.shade300),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          '${percentage.toStringAsFixed(1)}% des recettes',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: Colors.grey.shade600,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              }).toList(),
                            ],
                          ],
                        ),
                      ),
          ),
        ],
      ),
    );
  }
}
