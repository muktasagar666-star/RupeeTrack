import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fl_chart/fl_chart.dart';
import 'dart:convert';

void main() {
  runApp(RupeeTrackApp());
}

class RupeeTrackApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'RupeeTrack Pro',
      theme: ThemeData(primarySwatch: Colors.green),
      home: HomePage(),
      debugShowCheckedModeBanner: false,
    );
  }
}

class Expense {
  final String title;
  final double amount;
  final String category;
  final DateTime date;
  
  Expense({required this.title, required this.amount, required this.category, required this.date});
  
  Map<String, dynamic> toJson() => {
    'title': title, 'amount': amount, 'category': category, 'date': date.toIso8601String()
  };
  
  factory Expense.fromJson(Map<String, dynamic> json) => Expense(
    title: json['title'], amount: json['amount'], category: json['category'], date: DateTime.parse(json['date'])
  );
}

class HomePage extends StatefulWidget {
  @override
  _HomePageState createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  List<Expense> _expenses = [];
  final _titleController = TextEditingController();
  final _amountController = TextEditingController();
  String _selectedCategory = 'Food';
  final List<String> _categories = ['Food', 'Transport', 'Shopping', 'Bills', 'Other'];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadExpenses();
  }

  _loadExpenses() async {
    final prefs = await SharedPreferences.getInstance();
    final String? expensesString = prefs.getString('expenses');
    if (expensesString!= null) {
      final List decoded = jsonDecode(expensesString);
      setState(() {
        _expenses = decoded.map((e) => Expense.fromJson(e)).toList();
      });
    }
  }

  _saveExpenses() async {
    final prefs = await SharedPreferences.getInstance();
    final String encoded = jsonEncode(_expenses.map((e) => e.toJson()).toList());
    await prefs.setString('expenses', encoded);
  }

  _addExpense() {
    if (_titleController.text.isEmpty || _amountController.text.isEmpty) return;
    final expense = Expense(
      title: _titleController.text,
      amount: double.parse(_amountController.text),
      category: _selectedCategory,
      date: DateTime.now(),
    );
    setState(() {
      _expenses.insert(0, expense);
    });
    _saveExpenses();
    _titleController.clear();
    _amountController.clear();
    Navigator.pop(context);
  }

  double get _totalSpent => _expenses.fold(0, (sum, e) => sum + e.amount);

  Map<String, double> get _categoryData {
    Map<String, double> data = {};
    for (var e in _expenses) {
      data[e.category] = (data[e.category]?? 0) + e.amount;
    }
    return data;
  }

  List<Expense> get _thisMonthExpenses {
    final now = DateTime.now();
    return _expenses.where((e) => e.date.month == now.month && e.date.year == now.year).toList();
  }

  double get _thisMonthTotal => _thisMonthExpenses.fold(0, (sum, e) => sum + e.amount);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('RupeeTrack Pro'),
        bottom: TabBar(
          controller: _tabController,
          tabs: [
            Tab(icon: Icon(Icons.home), text: 'Home'),
            Tab(icon: Icon(Icons.pie_chart), text: 'Graph'),
            Tab(icon: Icon(Icons.calendar_month), text: 'Monthly'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildHomeTab(),
          _buildGraphTab(),
          _buildMonthlyTab(),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddDialog(),
        child: Icon(Icons.add),
      ),
    );
  }

  Widget _buildHomeTab() {
    return Column(
      children: [
        Card(
          margin: EdgeInsets.all(16),
          child: Padding(
            padding: EdgeInsets.all(16),
            child: Column(
              children: [
                Text('Total Spent', style: TextStyle(fontSize: 16)),
                Text('₹${_totalSpent.toStringAsFixed(2)}', 
                     style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Colors.green)),
              ],
            ),
          ),
        ),
        Expanded(
          child: _expenses.isEmpty
            ? Center(child: Text('No expenses yet. Add karo!'))
              : ListView.builder(
                  itemCount: _expenses.length,
                  itemBuilder: (ctx, i) => ListTile(
                    leading: CircleAvatar(child: Text(_expenses[i].category[0])),
                    title: Text(_expenses[i].title),
                    subtitle: Text('${_expenses[i].category} • ${_expenses[i].date.day}/${_expenses[i].date.month}'),
                    trailing: Text('₹${_expenses[i].amount.toStringAsFixed(2)}', 
                                  style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ),
        ),
      ],
    );
  }

  Widget _buildGraphTab() {
    if (_categoryData.isEmpty) return Center(child: Text('Add expenses to see graph'));
    return Padding(
      padding: EdgeInsets.all(16),
      child: PieChart(
        PieChartData(
          sections: _categoryData.entries.map((e) {
            final color = Colors.primaries[_categoryData.keys.toList().indexOf(e.key) % Colors.primaries.length];
            return PieChartSectionData(
              value: e.value,
              title: '${e.key}\n₹${e.value.toStringAsFixed(0)}',
              color: color,
              radius: 100,
              titleStyle: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildMonthlyTab() {
    return Column(
      children: [
        Card(
          margin: EdgeInsets.all(16),
          child: Padding(
            padding: EdgeInsets.all(16),
            child: Column(
              children: [
                Text('This Month', style: TextStyle(fontSize: 16)),
                Text('₹${_thisMonthTotal.toStringAsFixed(2)}', 
                     style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Colors.orange)),
              ],
            ),
          ),
        ),
        Expanded(
          child: _thisMonthExpenses.isEmpty
            ? Center(child: Text('No expenses this month'))
              : ListView.builder(
                  itemCount: _thisMonthExpenses.length,
                  itemBuilder: (ctx, i) => ListTile(
                    title: Text(_thisMonthExpenses[i].title),
                    subtitle: Text(_thisMonthExpenses[i].category),
                    trailing: Text('₹${_thisMonthExpenses[i].amount.toStringAsFixed(2)}'),
                  ),
                ),
        ),
      ],
    );
  }

  _showAddDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Add Expense'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: _titleController, decoration: InputDecoration(labelText: 'Title')),
            TextField(controller: _amountController, decoration: InputDecoration(labelText: 'Amount'), keyboardType: TextInputType.number),
            DropdownButton<String>(
              value: _selectedCategory,
              isExpanded: true,
              items: _categories.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
              onChanged: (val) => setState(() => _selectedCategory = val!),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text('Cancel')),
          ElevatedButton(onPressed: _addExpense, child: Text('Add')),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    _titleController.dispose();
    _amountController.dispose();
    super.dispose();
  }
}
