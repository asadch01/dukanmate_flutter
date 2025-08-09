// main.dart
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:intl/intl.dart';

void main() {
  runApp(const DukaanMateApp());
}

class DukaanMateApp extends StatelessWidget {
  const DukaanMateApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'DukaanMate',
      theme: ThemeData(
          primarySwatch: Colors.green,
          visualDensity: VisualDensity.adaptivePlatformDensity,
          fontFamily: 'Inter',
          appBarTheme: const AppBarTheme(
            backgroundColor: Colors.green,
            foregroundColor: Colors.white,
            elevation: 4,
            titleTextStyle: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white),
          ),
          elevatedButtonTheme: ElevatedButtonThemeData(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              textStyle: const TextStyle(fontSize: 18),
            ),
          ),
          cardTheme: CardTheme(
            elevation: 4,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
          ),
          inputDecorationTheme: InputDecorationTheme(
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Colors.green),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Colors.green, width: 2),
            ),
            labelStyle: const TextStyle(color: Colors.green),
            hintStyle: TextStyle(color: Colors.grey[400]),
          ),
          floatingActionButtonTheme: FloatingActionButtonThemeData(
            backgroundColor: Colors.green,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          )
      ),
      initialRoute: '/',
      routes: {
        '/': (context) => const DashboardPage(),
        '/customers': (context) => const CustomersPage(),
        '/addCustomer': (context) => const AddCustomerPage(),
        '/inventory': (context) => const InventoryPage(),
      },
    );
  }
}

// Data Models
class Item {
  final String type; // "purchase" or "payment"
  final String? item; // Nullable for payment entries
  final double amount;
  final String date;

  Item({required this.type, this.item, required this.amount, required this.date});

  // Convert an Item object to a Map
  Map<String, dynamic> toJson() => {
    'type': type,
    'item': item,
    'amount': amount,
    'date': date,
  };

  // Create an Item object from a Map
  factory Item.fromJson(Map<String, dynamic> json) {
    return Item(
      type: json['type'] as String,
      item: json['item'] as String?,
      amount: json['amount'] is int ? (json['amount'] as int).toDouble() : json['amount'] as double,
      date: json['date'] as String,
    );
  }
}

class Customer {
  String id; // Unique ID for each customer
  String name;
  double balance;
  List<Item> items;

  Customer({required this.id, required this.name, this.balance = 0.0, List<Item>? items})
      : items = items ?? [];

  // Convert a Customer object to a Map
  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'balance': balance,
    'items': items.map((item) => item.toJson()).toList(),
  };

  // Create a Customer object from a Map
  factory Customer.fromJson(Map<String, dynamic> json) {
    var itemsList = json['items'] as List;
    List<Item> parsedItems = itemsList.map((i) => Item.fromJson(i)).toList();
    return Customer(
      id: json['id'] as String,
      name: json['name'] as String,
      balance: json['balance'] is int ? (json['balance'] as int).toDouble() : json['balance'] as double,
      items: parsedItems,
    );
  }
}

// Storage Manager
class StorageManager {
  static const String _customersKey = 'customers';

  // Save list of customers to SharedPreferences
  static Future<void> saveCustomers(List<Customer> customers) async {
    final prefs = await SharedPreferences.getInstance();
    List<String> customerStrings = customers.map((c) => jsonEncode(c.toJson())).toList();
    await prefs.setStringList(_customersKey, customerStrings);
  }

  // Load list of customers from SharedPreferences
  static Future<List<Customer>> loadCustomers() async {
    final prefs = await SharedPreferences.getInstance();
    List<String>? customerStrings = prefs.getStringList(_customersKey);
    if (customerStrings == null) {
      return [];
    }
    return customerStrings.map((s) => Customer.fromJson(jsonDecode(s))).toList();
  }
}

// Dashboard Page
class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  double _totalUdhaar = 0.0;
  double _totalRecovered = 0.0;

  @override
  void initState() {
    super.initState();
    _loadDashboardData();
  }

  Future<void> _loadDashboardData() async {
    List<Customer> customers = await StorageManager.loadCustomers();
    double udhaar = 0.0;
    double recovered = 0.0;

    for (var customer in customers) {
      udhaar += customer.balance;
      for (var item in customer.items) {
        if (item.type == 'payment') {
          recovered += item.amount;
        }
      }
    }

    setState(() {
      _totalUdhaar = udhaar;
      _totalRecovered = recovered;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('DukaanMate Dashboard'),
        centerTitle: true,
      ),
      body: RefreshIndicator(
        onRefresh: _loadDashboardData,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildMetricCard(
                  'Total Udhaar',
                  'PKR ${_totalUdhaar.toStringAsFixed(2)}',
                  Colors.orangeAccent,
                  Icons.account_balance_wallet,
                ),
                _buildMetricCard(
                  'Total Recovered',
                  'PKR ${_totalRecovered.toStringAsFixed(2)}',
                  Colors.lightGreen,
                  Icons.check_circle_outline,
                ),
                const SizedBox(height: 20),
                _buildDashboardButton(
                  context,
                  'View Customers',
                  Icons.people,
                      () {
                    Navigator.pushNamed(context, '/customers').then((_) => _loadDashboardData());
                  },
                ),
                _buildDashboardButton(
                  context,
                  'Add New Customer',
                  Icons.person_add,
                      () {
                    Navigator.pushNamed(context, '/addCustomer').then((_) => _loadDashboardData());
                  },
                ),
                _buildDashboardButton(
                  context,
                  'View Inventory (Static)',
                  Icons.inventory,
                      () {
                    Navigator.pushNamed(context, '/inventory');
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMetricCard(String title, String value, Color color, IconData icon) {
    return Card(
      color: color.withOpacity(0.9),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          children: [
            Icon(icon, size: 48, color: Colors.white),
            const SizedBox(height: 10),
            Text(
              title,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white),
            ),
            const SizedBox(height: 5),
            Text(
              value,
              style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.white),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDashboardButton(BuildContext context, String title, IconData icon, VoidCallback onPressed) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: ElevatedButton.icon(
        icon: Icon(icon, size: 28),
        label: Text(title),
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 15),
          elevation: 5,
        ),
      ),
    );
  }
}

// Customers Page
class CustomersPage extends StatefulWidget {
  const CustomersPage({super.key});

  @override
  State<CustomersPage> createState() => _CustomersPageState();
}

class _CustomersPageState extends State<CustomersPage> {
  List<Customer> _customers = [];

  @override
  void initState() {
    super.initState();
    _loadCustomers();
  }

  Future<void> _loadCustomers() async {
    List<Customer> loadedCustomers = await StorageManager.loadCustomers();
    // Sort customers alphabetically by name
    loadedCustomers.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    setState(() {
      _customers = loadedCustomers;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Customers'),
        centerTitle: true,
      ),
      body: RefreshIndicator(
        onRefresh: _loadCustomers,
        child: _customers.isEmpty
            ? const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.person_off, size: 80, color: Colors.grey),
              SizedBox(height: 20),
              Text(
                'No customers added yet!',
                style: TextStyle(fontSize: 20, color: Colors.grey),
              ),
              SizedBox(height: 10),
              Text(
                'Tap the "+" button to add a new customer.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, color: Colors.grey),
              ),
            ],
          ),
        )
            : ListView.builder(
          padding: const EdgeInsets.all(8.0),
          itemCount: _customers.length,
          itemBuilder: (context, index) {
            final customer = _customers[index];
            return Card(
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: Colors.green.shade100,
                  child: Text(
                    customer.name[0].toUpperCase(),
                    style: TextStyle(color: Colors.green.shade800, fontWeight: FontWeight.bold),
                  ),
                ),
                title: Text(
                  customer.name,
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                ),
                subtitle: Text(
                  'Current Udhaar: PKR ${customer.balance.toStringAsFixed(2)}',
                  style: TextStyle(color: customer.balance > 0 ? Colors.red.shade700 : Colors.green.shade700),
                ),
                trailing: const Icon(Icons.arrow_forward_ios, color: Colors.grey),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => CustomerDetailPage(customer: customer),
                    ),
                  ).then((_) => _loadCustomers()); // Refresh when returning
                },
              ),
            );
          },
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.pushNamed(context, '/addCustomer').then((_) => _loadCustomers()); // Refresh when returning
        },
        child: const Icon(Icons.person_add),
      ),
    );
  }
}

// Add Customer Page
class AddCustomerPage extends StatefulWidget {
  const AddCustomerPage({super.key});

  @override
  State<AddCustomerPage> createState() => _AddCustomerPageState();
}

class _AddCustomerPageState extends State<AddCustomerPage> {
  final _nameController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  Future<void> _addCustomer() async {
    if (_formKey.currentState!.validate()) {
      List<Customer> customers = await StorageManager.loadCustomers();
      String newId = DateTime.now().millisecondsSinceEpoch.toString(); // Simple unique ID
      customers.add(Customer(id: newId, name: _nameController.text));
      await StorageManager.saveCustomers(customers);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${_nameController.text} added successfully!'),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            margin: const EdgeInsets.all(10),
          ),
        );
        Navigator.pop(context);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Add New Customer'),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Customer Name',
                  hintText: 'Enter customer\'s full name',
                  prefixIcon: Icon(Icons.person),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter a customer name';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: _addCustomer,
                icon: const Icon(Icons.save),
                label: const Text('Save Customer'),
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size.fromHeight(50), // Make button full width
                  elevation: 5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Customer Detail Page
class CustomerDetailPage extends StatefulWidget {
  final Customer customer;

  const CustomerDetailPage({super.key, required this.customer});

  @override
  State<CustomerDetailPage> createState() => _CustomerDetailPageState();
}

class _CustomerDetailPageState extends State<CustomerDetailPage> {
  late Customer _currentCustomer;

  @override
  void initState() {
    super.initState();
    _currentCustomer = widget.customer;
  }

  Future<void> _refreshCustomerData() async {
    List<Customer> customers = await StorageManager.loadCustomers();
    // Find the updated customer data
    Customer? updatedCustomer = customers.firstWhereOrNull((c) => c.id == _currentCustomer.id);
    if (updatedCustomer != null) {
      setState(() {
        _currentCustomer = updatedCustomer;
      });
    }
  }

  // Helper to find a customer in a list, returns null if not found
  Customer? firstWhereOrNull(List<Customer> customers, bool Function(Customer) test) {
    for (var customer in customers) {
      if (test(customer)) {
        return customer;
      }
    }
    return null;
  }

  Future<void> _showDeleteAllConfirmationDialog(BuildContext context) async {
    return showDialog<void>(
      context: context,
      barrierDismissible: false, // User must tap a button to dismiss
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
          title: const Text('Delete All Records?', style: TextStyle(color: Colors.red)),
          content: SingleChildScrollView(
            child: ListBody(
              children: const <Widget>[
                Text('Are you sure you want to delete ALL records for this customer?'),
                SizedBox(height: 10),
                Text('This action cannot be undone.', style: TextStyle(fontWeight: FontWeight.bold)),
              ],
            ),
          ),
          actions: <Widget>[
            TextButton(
              child: const Text('Cancel', style: TextStyle(color: Colors.green)),
              onPressed: () {
                Navigator.of(dialogContext).pop(); // Dismiss dialog
              },
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              onPressed: () async {
                Navigator.of(dialogContext).pop(); // Dismiss dialog
                await _deleteAllRecords();
              },
              child: const Text('Delete All', style: TextStyle(color: Colors.white)),
            ),
          ],
        );
      },
    );
  }

  Future<void> _deleteAllRecords() async {
    List<Customer> customers = await StorageManager.loadCustomers();
    int customerIndex = customers.indexWhere((c) => c.id == _currentCustomer.id);

    if (customerIndex != -1) {
      // Create a copy of the customer with an empty items list and balance reset
      Customer updatedCustomer = Customer(
        id: _currentCustomer.id,
        name: _currentCustomer.name,
        balance: 0.0,
        items: [],
      );
      customers[customerIndex] = updatedCustomer;
      await StorageManager.saveCustomers(customers);
      await _refreshCustomerData(); // Refresh the UI
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('All records for ${_currentCustomer.name} deleted.'),
            backgroundColor: Colors.orange,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            margin: const EdgeInsets.all(10),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_currentCustomer.name),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_forever),
            onPressed: () => _showDeleteAllConfirmationDialog(context),
            tooltip: 'Delete All Records',
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refreshCustomerData,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Card(
                color: Colors.green.shade50,
                child: Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        _currentCustomer.name,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: Colors.green,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Current Udhaar: PKR ${_currentCustomer.balance.toStringAsFixed(2)}',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: _currentCustomer.balance > 0 ? Colors.red.shade700 : Colors.green.shade700,
                        ),
                      ),
                      const SizedBox(height: 20),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              icon: const Icon(Icons.add),
                              label: const Text('Add Udhaar'),
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => AddUdhaarPage(customer: _currentCustomer),
                                  ),
                                ).then((_) => _refreshCustomerData());
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.lightBlue,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(vertical: 12),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: ElevatedButton.icon(
                              icon: const Icon(Icons.payments),
                              label: const Text('Record Payment'),
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => RecordPaymentPage(customer: _currentCustomer),
                                  ),
                                ).then((_) => _refreshCustomerData());
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.purple,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(vertical: 12),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Transaction History:',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.green),
                ),
              ),
            ),
            Expanded(
              child: _currentCustomer.items.isEmpty
                  ? const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.history_toggle_off, size: 60, color: Colors.grey),
                    SizedBox(height: 10),
                    Text(
                      'No transactions yet.',
                      style: TextStyle(fontSize: 18, color: Colors.grey),
                    ),
                  ],
                ),
              )
                  : ListView.builder(
                itemCount: _currentCustomer.items.length,
                itemBuilder: (context, index) {
                  final item = _currentCustomer.items.reversed.toList()[index]; // Show latest first
                  return Card(
                    elevation: 2,
                    margin: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
                    color: item.type == 'payment' ? Colors.green.shade50 : Colors.red.shade50,
                    child: ListTile(
                      leading: Icon(
                        item.type == 'purchase' ? Icons.shopping_cart : Icons.payments,
                        color: item.type == 'purchase' ? Colors.red.shade700 : Colors.green.shade700,
                      ),
                      title: Text(
                        item.type == 'purchase' ? item.item! : 'Payment Received',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: item.type == 'purchase' ? Colors.black87 : Colors.green.shade900,
                        ),
                      ),
                      subtitle: Text(item.date),
                      trailing: Text(
                        'PKR ${item.amount.toStringAsFixed(2)}',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: item.type == 'purchase' ? Colors.red.shade700 : Colors.green.shade700,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Add Udhaar Page
class AddUdhaarPage extends StatefulWidget {
  final Customer customer;

  const AddUdhaarPage({super.key, required this.customer});

  @override
  State<AddUdhaarPage> createState() => _AddUdhaarPageState();
}

class _AddUdhaarPageState extends State<AddUdhaarPage> {
  final _itemController = TextEditingController();
  final _amountController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  Future<void> _addUdhaar() async {
    if (_formKey.currentState!.validate()) {
      List<Customer> customers = await StorageManager.loadCustomers();
      int customerIndex = customers.indexWhere((c) => c.id == widget.customer.id);

      if (customerIndex != -1) {
        double amount = double.parse(_amountController.text);
        String currentDate = DateFormat('yyyy-MM-dd').format(DateTime.now());
        Item newItem = Item(type: 'purchase', item: _itemController.text, amount: amount, date: currentDate);

        customers[customerIndex].items.add(newItem);
        customers[customerIndex].balance += amount;
        await StorageManager.saveCustomers(customers);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Udhaar for ${_itemController.text} added for ${widget.customer.name}!'),
              backgroundColor: Colors.green,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              margin: const EdgeInsets.all(10),
            ),
          );
          Navigator.pop(context);
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Add Udhaar for ${widget.customer.name}'),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              TextFormField(
                controller: _itemController,
                decoration: const InputDecoration(
                  labelText: 'Item Name',
                  hintText: 'e.g., Sugar, Flour, Groceries',
                  prefixIcon: Icon(Icons.shopping_bag),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter an item name';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 20),
              TextFormField(
                controller: _amountController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Amount (PKR)',
                  hintText: 'e.g., 500, 1250',
                  prefixIcon: Icon(Icons.attach_money),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter an amount';
                  }
                  if (double.tryParse(value) == null) {
                    return 'Please enter a valid number';
                  }
                  if (double.parse(value) <= 0) {
                    return 'Amount must be positive';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: _addUdhaar,
                icon: const Icon(Icons.add_shopping_cart),
                label: const Text('Add Udhaar'),
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size.fromHeight(50),
                  elevation: 5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Record Payment Page
class RecordPaymentPage extends StatefulWidget {
  final Customer customer;

  const RecordPaymentPage({super.key, required this.customer});

  @override
  State<RecordPaymentPage> createState() => _RecordPaymentPageState();
}

class _RecordPaymentPageState extends State<RecordPaymentPage> {
  final _amountController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  Future<void> _recordPayment() async {
    if (_formKey.currentState!.validate()) {
      List<Customer> customers = await StorageManager.loadCustomers();
      int customerIndex = customers.indexWhere((c) => c.id == widget.customer.id);

      if (customerIndex != -1) {
        double amount = double.parse(_amountController.text);
        String currentDate = DateFormat('yyyy-MM-dd').format(DateTime.now());
        Item newPayment = Item(type: 'payment', amount: amount, date: currentDate);

        customers[customerIndex].items.add(newPayment);
        customers[customerIndex].balance -= amount;
        await StorageManager.saveCustomers(customers);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Payment of PKR $amount recorded for ${widget.customer.name}!'),
              backgroundColor: Colors.green,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              margin: const EdgeInsets.all(10),
            ),
          );
          Navigator.pop(context);
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Record Payment for ${widget.customer.name}'),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              TextFormField(
                controller: _amountController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Amount Recovered (PKR)',
                  hintText: 'e.g., 500, 1000',
                  prefixIcon: Icon(Icons.payments),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter an amount';
                  }
                  if (double.tryParse(value) == null) {
                    return 'Please enter a valid number';
                  }
                  if (double.parse(value) <= 0) {
                    return 'Amount must be positive';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: _recordPayment,
                icon: const Icon(Icons.save),
                label: const Text('Record Payment'),
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size.fromHeight(50),
                  elevation: 5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Inventory Page (Static for now)
class InventoryPage extends StatelessWidget {
  const InventoryPage({super.key});

  @override
  Widget build(BuildContext context) {
    // Static inventory data for demonstration
    final List<Map<String, dynamic>> staticInventory = [
      {'name': 'Sugar (1 kg)', 'stock': 50, 'unit': 'kg'},
      {'name': 'Flour (5 kg)', 'stock': 20, 'unit': 'bags'},
      {'name': 'Cooking Oil (1 L)', 'stock': 30, 'unit': 'bottles'},
      {'name': 'Rice (10 kg)', 'stock': 15, 'unit': 'bags'},
      {'name': 'Lentils (1 kg)', 'stock': 40, 'unit': 'kg'},
      {'name': 'Soap Bars', 'stock': 100, 'unit': 'pieces'},
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Inventory (Static)'),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Column(
          children: [
            Card(
              margin: const EdgeInsets.all(16.0),
              color: Colors.blue.shade50,
              child: const Padding(
                padding: EdgeInsets.all(16.0),
                child: Text(
                  'This is a static inventory view. Future updates will allow stock management.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 16, color: Colors.blueGrey),
                ),
              ),
            ),
            Expanded(
              child: ListView.builder(
                itemCount: staticInventory.length,
                itemBuilder: (context, index) {
                  final item = staticInventory[index];
                  return Card(
                    margin: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
                    elevation: 2,
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: Colors.blue.shade100,
                        child: Icon(Icons.category, color: Colors.blue.shade700),
                      ),
                      title: Text(
                        item['name'],
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      trailing: Text(
                        'Stock: ${item['stock']} ${item['unit']}',
                        style: TextStyle(color: Colors.blue.shade700, fontWeight: FontWeight.bold),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Extension to simulate firstWhereOrNull for List (prior to Dart 2.12 or if preferred)
extension ListExtension<T> on List<T> {
  T? firstWhereOrNull(bool Function(T element) test) {
    for (var element in this) {
      if (test(element)) {
        return element;
      }
    }
    return null;
  }
}

