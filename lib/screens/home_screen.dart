import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/transaction.dart';
import '../database/database_helper.dart';
import 'transaction_form_screen.dart';
import 'categories_screen.dart';
import 'reports_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<KakeboTransaction> _transactions = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadTransactions();
  }

  Future<void> _loadTransactions() async {
    setState(() => _isLoading = true);
    final transactions = await DatabaseHelper.instance.readAllTransactions();
    setState(() {
      _transactions = transactions;
      _isLoading = false;
    });
  }

  // Group transactions by month
  Map<String, List<KakeboTransaction>> _groupTransactionsByMonth() {
    final Map<String, List<KakeboTransaction>> grouped = {};

    for (var transaction in _transactions) {
      final monthKey = DateFormat('MMMM yyyy', 'fr_FR').format(transaction.date);
      if (!grouped.containsKey(monthKey)) {
        grouped[monthKey] = [];
      }
      grouped[monthKey]!.add(transaction);
    }

    return grouped;
  }

  Future<void> _deleteTransaction(int id) async {
    await DatabaseHelper.instance.deleteTransaction(id);
    _loadTransactions();
  }

  void _showDeleteConfirmation(KakeboTransaction transaction) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Supprimer la transaction'),
        content: const Text('Êtes-vous sûr de vouloir supprimer cette transaction ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _deleteTransaction(transaction.id!);
            },
            child: const Text('Supprimer', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  Widget _buildGroupedTransactionsList() {
    final groupedTransactions = _groupTransactionsByMonth();
    final months = groupedTransactions.keys.toList();

    return ListView.builder(
      itemCount: months.length,
      itemBuilder: (context, monthIndex) {
        final month = months[monthIndex];
        final monthTransactions = groupedTransactions[month]!;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Month header
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              margin: EdgeInsets.only(top: monthIndex == 0 ? 8 : 16, bottom: 4),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                month,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).colorScheme.onPrimaryContainer,
                ),
              ),
            ),
            // Transactions for this month
            ...monthTransactions.map((transaction) => Card(
              margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: transaction.isExpense
                      ? Colors.red.shade100
                      : Colors.green.shade100,
                  child: Icon(
                    transaction.isExpense
                        ? Icons.remove
                        : Icons.add,
                    color: transaction.isExpense
                        ? Colors.red
                        : Colors.green,
                  ),
                ),
                title: Text(
                  '${transaction.isExpense ? '-' : '+'} ${transaction.amount.toStringAsFixed(2)} €',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: transaction.isExpense
                        ? Colors.red
                        : Colors.green,
                  ),
                ),
                subtitle: Text(
                  '${transaction.category}\n${DateFormat('dd/MM/yyyy').format(transaction.date)}${transaction.description != null && transaction.description!.isNotEmpty ? '\n${transaction.description}' : ''}',
                ),
                isThreeLine: true,
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.edit, size: 20),
                      onPressed: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => TransactionFormScreen(
                              transaction: transaction,
                            ),
                          ),
                        );
                        _loadTransactions();
                      },
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete, size: 20, color: Colors.red),
                      onPressed: () => _showDeleteConfirmation(transaction),
                    ),
                  ],
                ),
              ),
            )),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Kakebo'),
        actions: [
          IconButton(
            icon: const Icon(Icons.category),
            tooltip: 'Catégories',
            onPressed: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const CategoriesScreen()),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.assessment),
            tooltip: 'Rapports',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const ReportsScreen()),
              );
            },
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _transactions.isEmpty
              ? const Center(
                  child: Text(
                    'Aucune transaction.\nAppuyez sur + pour en ajouter une.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 16, color: Colors.grey),
                  ),
                )
              : _buildGroupedTransactionsList(),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const TransactionFormScreen()),
          );
          _loadTransactions();
        },
        child: const Icon(Icons.add),
      ),
    );
  }
}
