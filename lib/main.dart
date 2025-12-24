import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'models/billing_models.dart';
import 'services/local_storage_service.dart';
import 'services/pdf_service.dart';

const _primaryAccent = Color(0xFFCB3C68);
const _accentDark = Color(0xFF8A2E5C);
const _gradientStart = Color(0xFFFDF2F8);
const _gradientEnd = Color(0xFFE6F0FF);
const _panelGrey = Color(0xFFF7F8FB);
const _complaintOptions = [
  'Display replacement',
  'Battery replacement',
  'Button issue',
  'Board complaints',
  'Display glass replacement',
  'Dead',
  'Water damage',
  'Ic complaint',
  'Keyboard',
  'Back glass',
  'Charging issue',
  'Speak issue',
];

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const BillingApp());
}

class BillingApp extends StatefulWidget {
  const BillingApp({super.key});

  @override
  State<BillingApp> createState() => _BillingAppState();
}

class _BillingAppState extends State<BillingApp> {
  late final BillingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = BillingController(LocalStorageService(), PdfService())
      ..loadBills();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Service Billing',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: _primaryAccent),
        scaffoldBackgroundColor: _panelGrey,
        useMaterial3: true,
        inputDecorationTheme: const InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(10)),
          ),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          foregroundColor: Colors.black,
          elevation: 0,
        ),
        navigationBarTheme: const NavigationBarThemeData(
          indicatorColor: _primaryAccent,
          labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        ),
      ),
      home: BillingHomePage(controller: _controller),
    );
  }
}

class BillingController extends ChangeNotifier {
  BillingController(this._storage, this._pdfService);

  final LocalStorageService _storage;
  final PdfService _pdfService;

  final List<Bill> _bills = [];
  bool _loading = false;

  List<Bill> get bills => List.unmodifiable(_bills);
  bool get loading => _loading;

  Future<void> loadBills() async {
    _loading = true;
    notifyListeners();
    try {
      final stored = await _storage.loadBills();
      _bills
        ..clear()
        ..addAll(stored);
    } catch (e) {
      _showStorageError(e);
    }
    _loading = false;
    notifyListeners();
  }

  Future<void> addBill(Bill bill) async {
    try {
      await _storage.upsertBill(bill);
      _bills.insert(0, bill);
      notifyListeners();
    } catch (e) {
      _showStorageError(e);
    }
  }

  Future<void> updateBill(Bill bill) async {
    try {
      await _storage.upsertBill(bill);
      final index = _bills.indexWhere((b) => b.id == bill.id);
      if (index == -1) {
        _bills.insert(0, bill);
      } else {
        _bills[index] = bill;
      }
      notifyListeners();
    } catch (e) {
      _showStorageError(e);
    }
  }

  Future<void> deleteBill(String id) async {
    try {
      await _storage.deleteBill(id);
      _bills.removeWhere((bill) => bill.id == id);
      notifyListeners();
    } catch (e) {
      _showStorageError(e);
    }
  }

  Future<void> downloadPdf(Bill bill) => _pdfService.downloadPdf(bill);
  Future<void> share(Bill bill) => _pdfService.shareBill(bill);
  Future<void> print(Bill bill) => _pdfService.printBill(bill);

  void _showStorageError(Object error) {
    // In a real app, wire this into a UI logger/snackbar.
    debugPrint('Storage error: $error');
  }
}

class BillingHomePage extends StatefulWidget {
  const BillingHomePage({super.key, required this.controller});

  final BillingController controller;

  @override
  State<BillingHomePage> createState() => _BillingHomePageState();
}

class _BillingHomePageState extends State<BillingHomePage> {
  int _tabIndex = 0;

  final List<String> _titles = const [
    'Service Registration',
    'Saved Bills',
  ];

  @override
  Widget build(BuildContext context) {
    final pages = [
      AddBillScreen(controller: widget.controller),
      SavedBillsScreen(controller: widget.controller),
    ];

    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        return Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [_gradientStart, _gradientEnd],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Scaffold(
            backgroundColor: Colors.transparent,
            appBar: AppBar(
              leadingWidth: 120,
              leading: Padding(
                padding: const EdgeInsets.only(left: 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.start,
                  children: const [
                    _ResetMark(size: 38),
                    SizedBox(width: 8),
                    _ResetWordmark(fontSize: 18),
                  ],
                ),
              ),
              title: Text(
                _titles[_tabIndex],
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              actions: [
                IconButton(
                  tooltip: 'Reload saved bills',
                  onPressed:
                      widget.controller.loading ? null : widget.controller.loadBills,
                  icon: const Icon(Icons.refresh),
                ),
              ],
            ),
            body: SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1380),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 250),
                      child: pages[_tabIndex],
                    ),
                  ),
                ),
              ),
            ),
            bottomNavigationBar: NavigationBar(
              selectedIndex: _tabIndex,
              height: 68,
              backgroundColor: Colors.white.withOpacity(0.9),
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.receipt_long_outlined),
                  selectedIcon: Icon(Icons.receipt_long),
                  label: 'Add bill',
                ),
                NavigationDestination(
                  icon: Icon(Icons.inbox_outlined),
                  selectedIcon: Icon(Icons.inbox),
                  label: 'Saved bills',
                ),
              ],
              onDestinationSelected: (index) {
                setState(() => _tabIndex = index);
              },
            ),
          ),
        );
      },
    );
  }
}

class AddBillScreen extends StatefulWidget {
  const AddBillScreen({
    super.key,
    required this.controller,
    this.editingBill,
  });

  final BillingController controller;
  final Bill? editingBill;

  @override
  State<AddBillScreen> createState() => _AddBillScreenState();
}

class _AddBillScreenState extends State<AddBillScreen> {
  final _formKey = GlobalKey<FormState>();
  final _searchPhoneController = TextEditingController();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _addressController = TextEditingController();
  final _branchController = TextEditingController();
  final _modelController = TextEditingController();
  final _complaintController = TextEditingController();
  final _accessoriesController = TextEditingController();
  final _deliveryDateController = TextEditingController();
  final _advanceController = TextEditingController();
  final _notesController = TextEditingController();
  final List<_ItemRowData> _items = [];

  String _deviceType = 'Mobile';
  String _warrantyType = 'Non Warranty Service';
  String _condition = 'Good';
  String _complaintValue = _complaintOptions.first;
  DateTime? _deliveryDate;

  @override
  void initState() {
    super.initState();
    _branchController.text = 'areecode';
    _deliveryDate = DateTime.now();
    _deliveryDateController.text = DateFormat('dd MMM yyyy').format(_deliveryDate!);
    _complaintController.text = _complaintValue;
    if (widget.editingBill != null) {
      _prefillFromBill(widget.editingBill!);
    } else {
      _addItemRow();
    }
  }

  @override
  void dispose() {
    _searchPhoneController.dispose();
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _addressController.dispose();
    _branchController.dispose();
    _modelController.dispose();
    _complaintController.dispose();
    _accessoriesController.dispose();
    _deliveryDateController.dispose();
    _advanceController.dispose();
    _notesController.dispose();
    for (final row in _items) {
      row.dispose();
    }
    super.dispose();
  }

  double get _runningTotal => _items.fold<double>(
        0,
        (total, row) =>
            total + (row.quantity * row.rate).clamp(0, double.infinity),
      );

  bool get _isEditing => widget.editingBill != null;

  int _columnsForWidth(double width) {
    if (width >= 1150) return 3;
    if (width >= 780) return 2;
    return 1;
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        children: [
          _pageHeading(context),
          const SizedBox(height: 14),
          _buildFormCard(context),
        ],
      ),
    );
  }

  void _prefillFromBill(Bill bill) {
    _nameController.text = bill.customer.name;
    _phoneController.text = bill.customer.phone;
    _emailController.text = bill.customer.email;
    _addressController.text = bill.customer.address;
    _deviceType = bill.deviceType.isNotEmpty ? bill.deviceType : _deviceType;

    final warranty = _extractMeta(bill.notes, 'Warranty');
    if (warranty != null && warranty.isNotEmpty) _warrantyType = warranty;

    final branch = _extractMeta(bill.notes, 'Branch');
    if (branch != null && branch.isNotEmpty) {
      _branchController.text = branch;
    }

    final model = _extractMeta(bill.notes, 'Model/IMEI');
    if (model != null && model.isNotEmpty) {
      _modelController.text = model;
    }

    final complaint = _extractMeta(bill.notes, 'Complaint');
    if (complaint != null &&
        _complaintOptions.contains(complaint.trim())) {
      _complaintValue = complaint.trim();
      _complaintController.text = _complaintValue;
    } else {
      _complaintValue = _complaintOptions.first;
      _complaintController.text = _complaintValue;
    }

    final delivery = _extractMeta(bill.notes, 'Delivery');
    if (delivery != null && delivery.isNotEmpty) {
      try {
        final parsed = DateFormat('dd MMM yyyy').parse(delivery.trim());
        _deliveryDate = parsed;
        _deliveryDateController.text =
            DateFormat('dd MMM yyyy').format(parsed);
      } catch (_) {}
    }

    _notesController.text = _stripMetaFromNotes(bill.notes);
    _items.clear();
    for (final item in bill.items) {
      _items.add(_ItemRowData.prefilled(
        descriptionText: item.description,
        quantity: item.quantity,
        rate: item.rate,
      ));
    }
    if (_items.isEmpty) {
      _addItemRow();
    }
    setState(() {});
  }

  String? _extractMeta(String notes, String label) {
    final regex = RegExp('$label:\\s*([^•\\n]+)');
    final match = regex.firstMatch(notes);
    if (match != null) {
      return match.group(1)?.trim();
    }
    return null;
  }

  String _stripMetaFromNotes(String notes) {
    final metaIndex = notes.indexOf('Warranty:');
    if (metaIndex == -1) return notes.trim();
    return notes.substring(0, metaIndex).trim();
  }

  Widget _pageHeading(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              // const _ResetMark(size: 56),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // const _ResetWordmark(fontSize: 20),
                  const SizedBox(height: 4),
                  Text(
                    'Customer Registration',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Register devices, create bills, print or share instantly.',
                    style: Theme.of(context)
                        .textTheme
                        .bodyMedium
                        ?.copyWith(color: Colors.grey[700]),
                  ),
                ],
              ),
            ],
          ),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: _accentDark,
              side: const BorderSide(color: _accentDark),
            ),
            onPressed: widget.controller.loading ? null : () => _clearFormFields(),
            icon: const Icon(Icons.rotate_left),
            label: const Text('Reset'),
          ),
        ],
      ),
    );
  }

  Widget _buildFormCard(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 18,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
              decoration: const BoxDecoration(
                color: _primaryAccent,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(16),
                  topRight: Radius.circular(16),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: const [
                  Text(
                    'Service registration form',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Icon(Icons.favorite, color: Colors.white),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(18),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final columns = _columnsForWidth(constraints.maxWidth);
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _sectionTitle('Find customer by phone'),
                      _responsiveWrap(
                        constraints,
                        children: [
                          _ResponsiveField(
                            TextFormField(
                              controller: _searchPhoneController,
                              decoration: const InputDecoration(
                                labelText: 'Search phone number',
                                prefixIcon: Icon(Icons.search),
                              ),
                              keyboardType: TextInputType.phone,
                            ),
                            span: columns == 1 ? 1 : 2,
                          ),
                          _ResponsiveField(
                            ElevatedButton.icon(
                              onPressed: _prefillByPhone,
                              icon: const Icon(Icons.person_search),
                              label: const Text('Fetch existing'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: _accentDark,
                                foregroundColor: Colors.white,
                                minimumSize: const Size.fromHeight(56),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      _sectionTitle('Customer details'),
                      _responsiveWrap(
                        constraints,
                        children: [
                          _ResponsiveField(
                            TextFormField(
                              controller: _nameController,
                              decoration: const InputDecoration(
                                labelText: 'Name*',
                                prefixIcon: Icon(Icons.badge),
                              ),
                              validator: (value) =>
                                  value == null || value.trim().isEmpty
                                      ? 'Name required'
                                      : null,
                            ),
                          ),
                          _ResponsiveField(
                            TextFormField(
                              controller: _phoneController,
                              decoration: const InputDecoration(
                                labelText: 'Phone',
                                prefixIcon: Icon(Icons.phone),
                              ),
                              keyboardType: TextInputType.phone,
                              validator: (value) =>
                                  value == null || value.trim().isEmpty
                                      ? 'Phone required'
                                      : null,
                            ),
                          ),
                          _ResponsiveField(
                            TextFormField(
                              controller: _emailController,
                              decoration: const InputDecoration(
                                labelText: 'Email',
                                prefixIcon: Icon(Icons.email_outlined),
                              ),
                              keyboardType: TextInputType.emailAddress,
                            ),
                          ),
                          _ResponsiveField(
                            TextFormField(
                              controller: _addressController,
                              decoration: const InputDecoration(
                                labelText: 'Address',
                                prefixIcon: Icon(Icons.location_pin),
                              ),
                              maxLines: 2,
                            ),
                            span: columns > 1 ? 2 : 1,
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      _sectionTitle('Warranty & device'),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          color: _primaryAccent.withOpacity(0.07),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: _primaryAccent.withOpacity(0.15)),
                        ),
                        child: _responsiveWrap(
                          constraints,
                          children: [
                            _ResponsiveField(
                              DropdownButtonFormField<String>(
                                value: _warrantyType,
                                decoration: const InputDecoration(
                                  labelText: 'Warranty',
                                  prefixIcon: Icon(Icons.verified_outlined),
                                ),
                                items: const [
                                  DropdownMenuItem(
                                    value: 'Non Warranty Service',
                                    child: Text('Non Warranty Service'),
                                  ),
                                  DropdownMenuItem(
                                    value: 'In Warranty',
                                    child: Text('In Warranty'),
                                  ),
                                  DropdownMenuItem(
                                    value: 'Out of Warranty',
                                    child: Text('Out of Warranty'),
                                  ),
                                ],
                                onChanged: (value) {
                                  if (value != null) setState(() => _warrantyType = value);
                                },
                                validator: (value) =>
                                    value == null || value.isEmpty
                                        ? 'Select warranty'
                                        : null,
                              ),
                            ),
                            _ResponsiveField(
                              TextFormField(
                                controller: _branchController,
                                decoration: const InputDecoration(
                                  labelText: 'Branch',
                                  prefixIcon: Icon(Icons.store_mall_directory_outlined),
                                ),
                              ),
                            ),
                            _ResponsiveField(
                              DropdownButtonFormField<String>(
                                value: _deviceType,
                                decoration: const InputDecoration(
                                  labelText: 'Device',
                                  prefixIcon: Icon(Icons.devices),
                                ),
                                items: const [
                                  DropdownMenuItem(
                                    value: 'Mobile',
                                    child: Text('Mobile'),
                                  ),
                                  DropdownMenuItem(
                                    value: 'Laptop',
                                    child: Text('Laptop'),
                                  ),
                                  DropdownMenuItem(
                                    value: 'Tablet',
                                    child: Text('Tablet'),
                                  ),
                                  DropdownMenuItem(
                                    value: 'Accessories',
                                    child: Text('Accessories'),
                                  ),
                                  DropdownMenuItem(
                                    value: 'Other',
                                    child: Text('Other'),
                                  ),
                                ],
                                onChanged: (value) {
                                  if (value != null) setState(() => _deviceType = value);
                                },
                                validator: (value) =>
                                    value == null || value.isEmpty
                                        ? 'Select device'
                                        : null,
                              ),
                            ),
                            _ResponsiveField(
                              TextFormField(
                                controller: _modelController,
                                decoration: const InputDecoration(
                                  labelText: 'Model / IMEI',
                                  prefixIcon: Icon(Icons.qr_code_2),
                                ),
                                validator: (value) =>
                                    value == null || value.trim().isEmpty
                                        ? 'Model/IMEI required'
                                        : null,
                              ),
                            ),
                          ],
                        ),
                      ),
                      _sectionTitle('Service & schedule'),
                      _responsiveWrap(
                        constraints,
                        children: [
                          _ResponsiveField(
                            DropdownButtonFormField<String>(
                              value: _complaintValue,
                              decoration: const InputDecoration(
                                labelText: 'Complaint / issue',
                                prefixIcon: Icon(Icons.report_problem_outlined),
                              ),
                              items: _complaintOptions
                                  .map(
                                    (opt) => DropdownMenuItem(
                                      value: opt,
                                      child: Text(opt),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (value) {
                                if (value != null) {
                                  setState(() {
                                    _complaintValue = value;
                                    _complaintController.text = value;
                                  });
                                }
                              },
                              validator: (value) =>
                                  value == null || value.isEmpty
                                      ? 'Select complaint'
                                      : null,
                            ),
                            span: columns > 1 ? 2 : 1,
                          ),
                          _ResponsiveField(
                            DropdownButtonFormField<String>(
                              value: _condition,
                              decoration: const InputDecoration(
                                labelText: 'Condition',
                                prefixIcon: Icon(Icons.fact_check_outlined),
                              ),
                              items: const [
                                DropdownMenuItem(value: 'Good', child: Text('Good')),
                                DropdownMenuItem(value: 'Fair', child: Text('Fair')),
                                DropdownMenuItem(value: 'Damaged', child: Text('Damaged')),
                              ],
                              onChanged: (value) {
                                if (value != null) setState(() => _condition = value);
                              },
                            ),
                          ),
                          _ResponsiveField(
                            TextFormField(
                              controller: _accessoriesController,
                              decoration: const InputDecoration(
                                labelText: 'Accessories',
                                prefixIcon: Icon(Icons.backpack_outlined),
                              ),
                            ),
                          ),
                          _ResponsiveField(
                            TextFormField(
                              controller: _deliveryDateController,
                              readOnly: true,
                              decoration: const InputDecoration(
                                labelText: 'Delivery date',
                                prefixIcon: Icon(Icons.calendar_today),
                              ),
                              onTap: _pickDeliveryDate,
                            ),
                          ),
                          _ResponsiveField(
                            TextFormField(
                              controller: _advanceController,
                              decoration: const InputDecoration(
                                labelText: 'Advance amount',
                                prefixIcon: Icon(Icons.payments_outlined),
                                prefixText: 'Rs ',
                              ),
                              keyboardType:
                                  const TextInputType.numberWithOptions(decimal: true),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      _sectionTitle('Bill items'),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Add work done or parts replaced',
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                          TextButton.icon(
                            onPressed: _addItemRow,
                            icon: const Icon(Icons.add),
                            label: const Text('Add item'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade50,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.grey.shade200),
                        ),
                        child: Column(
                          children: [
                            ..._items.asMap().entries.map(
                              (entry) {
                                final index = entry.key;
                                final row = entry.value;
                                return Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 6),
                                  child: _ItemRow(
                                    key: ValueKey('item_$index'),
                                    data: row,
                                    onRemove: _items.length == 1
                                        ? null
                                        : () => _removeItemRow(index),
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _notesController,
                        decoration: const InputDecoration(
                          labelText: 'Remarks / internal notes',
                          prefixIcon: Icon(Icons.note_alt),
                        ),
                        maxLines: 3,
                      ),
                      const SizedBox(height: 12),
                      Align(
                        alignment: Alignment.centerRight,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: _primaryAccent.withOpacity(0.08),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: _primaryAccent.withOpacity(0.2)),
                          ),
                          child: Text(
                            'Total preview: Rs ${_runningTotal.toStringAsFixed(2)}',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                          Row(
                            children: [
                              Expanded(
                                child: ElevatedButton.icon(
                              onPressed: widget.controller.loading ? null : _saveBill,
                              icon: const Icon(Icons.save_alt),
                              label:
                                  Text(_isEditing ? 'Update bill' : 'Save bill'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: _primaryAccent,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(vertical: 14),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed:
                                  widget.controller.loading ? null : _clearFormFields,
                              icon: const Icon(Icons.clear),
                              label: const Text('Reset form'),
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(vertical: 14),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _addItemRow() {
    setState(() {
      _items.add(_ItemRowData());
    });
  }

  void _removeItemRow(int index) {
    setState(() {
      _items.removeAt(index);
    });
  }

  Future<void> _prefillByPhone() async {
    final search = _searchPhoneController.text.trim();
    if (search.isEmpty) {
      _showMessage('Enter a phone number to search.');
      return;
    }
    final match = widget.controller.bills.firstWhere(
      (bill) => bill.customer.phone.trim() == search,
      orElse: () =>  Bill(
        id: '',
        customer: Customer(name: '', phone: '', address: ''),
        deviceType: '',
        notes: '',
        items: const [],
        createdAt: DateTime(2000),
      ),
    );
    if (match.id.isEmpty) {
      _showMessage('No existing customer found for that phone.');
      return;
    }
    _nameController.text = match.customer.name;
    _phoneController.text = match.customer.phone;
    _emailController.text = match.customer.email;
    _addressController.text = match.customer.address;
    _deviceType = match.deviceType;
    _notesController.text = match.notes;
    setState(() {});
    _showMessage('Customer details filled from saved bill.');
  }

  Future<void> _pickDeliveryDate() async {
    final now = DateTime.now();
    final selected = await showDatePicker(
      context: context,
      firstDate: now.subtract(const Duration(days: 3650)),
      lastDate: now.add(const Duration(days: 365)),
      initialDate: _deliveryDate ?? now,
    );
    if (selected != null) {
      setState(() {
        _deliveryDate = selected;
        _deliveryDateController.text = DateFormat('dd MMM yyyy').format(selected);
      });
    }
  }

  Future<void> _saveBill() async {
    if (!_formKey.currentState!.validate()) return;

    final parsedItems = _items
        .map(
          (row) => BillItem(
            description: row.description.text.trim(),
            quantity: row.quantity <= 0 ? 0 : row.quantity,
            rate: row.rate < 0 ? 0 : row.rate,
          ),
        )
        .where((item) => item.description.isNotEmpty && item.quantity > 0)
        .toList();

    _complaintController.text = _complaintValue;

    final now = DateTime.now();
    final additionalMeta = [
      'Warranty: $_warrantyType',
      if (_branchController.text.trim().isNotEmpty)
        'Branch: ${_branchController.text.trim()}',
      if (_modelController.text.trim().isNotEmpty)
        'Model/IMEI: ${_modelController.text.trim()}',
      if (_complaintValue.isNotEmpty) 'Complaint: $_complaintValue',
      if (_condition.isNotEmpty) 'Condition: $_condition',
      if (_accessoriesController.text.trim().isNotEmpty)
        'Accessories: ${_accessoriesController.text.trim()}',
      if (_deliveryDate != null)
        'Delivery: ${DateFormat('dd MMM yyyy').format(_deliveryDate!)}',
      if (_advanceController.text.trim().isNotEmpty)
        'Advance: Rs ${_advanceController.text.trim()}',
    ];

    final combinedNotes = [
      _notesController.text.trim(),
      additionalMeta.where((line) => line.isNotEmpty).join(' • '),
    ].where((line) => line.trim().isNotEmpty).join('\n');

    final bill = Bill(
      id: widget.editingBill?.id ?? DateFormat('yyyyMMddHHmmss').format(now),
      customer: Customer(
        name: _nameController.text.trim(),
        phone: _phoneController.text.trim(),
        address: _addressController.text.trim(),
        email: _emailController.text.trim(),
      ),
      deviceType: _deviceType,
      notes: combinedNotes,
      items: parsedItems,
      createdAt: widget.editingBill?.createdAt ?? now.toUtc(),
    );

    if (_isEditing) {
      await widget.controller.updateBill(bill);
      _showMessage('Bill updated.');
      if (mounted) Navigator.of(context).pop();
    } else {
      await widget.controller.addBill(bill);
      _showMessage('Bill saved locally.');
      _clearFormFields();
    }
  }

  Future<void> _downloadPdf(Bill bill) async {
    try {
      await widget.controller.downloadPdf(bill);
      _showMessage('PDF ready to download/share.');
    } catch (e) {
      _showMessage('Could not generate PDF: $e');
    }
  }

  Future<void> _shareBill(Bill bill) async {
    try {
      await widget.controller.share(bill);
    } catch (e) {
      _showMessage('Sharing failed: $e');
    }
  }

  Future<void> _printBill(Bill bill) async {
    try {
      await widget.controller.print(bill);
    } catch (e) {
      _showMessage('Printing failed: $e');
    }
  }

  void _clearFormFields() {
    _formKey.currentState?.reset();
    _searchPhoneController.clear();
    _nameController.clear();
    _phoneController.clear();
    _emailController.clear();
    _addressController.clear();
    _branchController.clear();
    _modelController.clear();
    _complaintController.clear();
    _accessoriesController.clear();
    _deliveryDateController.clear();
    _advanceController.clear();
    _notesController.clear();
    setState(() {
      _deviceType = 'Mobile';
      _warrantyType = 'Non Warranty Service';
      _condition = 'Good';
      _complaintValue = _complaintOptions.first;
      _complaintController.text = _complaintValue;
      _branchController.text = 'areecode';
      _deliveryDate = DateTime.now();
      _deliveryDateController.text =
          DateFormat('dd MMM yyyy').format(_deliveryDate!);
      for (final row in _items) {
        row.dispose();
      }
      _items
        ..clear()
        ..add(_ItemRowData());
    });
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        title,
        style: const TextStyle(
          fontWeight: FontWeight.w700,
          color: _accentDark,
        ),
      ),
    );
  }

  Widget _responsiveWrap(
    BoxConstraints constraints, {
    required List<_ResponsiveField> children,
  }) {
    final columns = _columnsForWidth(constraints.maxWidth);
    final gap = 12.0;
    final baseWidth =
        (constraints.maxWidth - (gap * (columns - 1))) / columns.toDouble();

    return Wrap(
      spacing: gap,
      runSpacing: gap,
      children: children.map((field) {
        final span = field.span.clamp(1, columns);
        final width = (baseWidth * span) + (gap * (span - 1));
        return SizedBox(width: width, child: field.child);
      }).toList(),
    );
  }
}

class SavedBillsScreen extends StatefulWidget {
  const SavedBillsScreen({super.key, required this.controller});

  final BillingController controller;

  @override
  State<SavedBillsScreen> createState() => _SavedBillsScreenState();
}

class _SavedBillsScreenState extends State<SavedBillsScreen> {
  final _searchPhoneController = TextEditingController();
  DateTime? _fromDate;
  DateTime? _toDate;

  @override
  void dispose() {
    _searchPhoneController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        if (widget.controller.loading) {
          return const Center(child: CircularProgressIndicator());
        }

        final filtered = _filteredBills();

        if (filtered.isEmpty) {
          return Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: _panelDecoration(),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.inbox_outlined, size: 42, color: _accentDark),
                const SizedBox(height: 8),
                Text(
                  widget.controller.bills.isEmpty
                      ? 'No bills yet'
                      : 'No bills match your filter',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                Text(
                  widget.controller.bills.isEmpty
                      ? 'Create a bill from the Add bill tab to see it here.'
                      : 'Adjust phone or date filters to see results.',
                ),
              ],
            ),
          );
        }

        return Container(
          width: double.infinity,
          decoration: _panelDecoration(),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.inventory, color: _primaryAccent),
                        const SizedBox(width: 8),
                        Text(
                          'Saved bills',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ],
                    ),
                    Text(
                      '${filtered.length} shown',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                _filtersRow(context),
                const Divider(),
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemBuilder: (context, index) {
                    final bill = filtered[index];
                    return _BillTile(
                      bill: bill,
                      onPrint: () => widget.controller.print(bill),
                      onShare: () => widget.controller.share(bill),
                      onPdf: () => widget.controller.downloadPdf(bill),
                      onDelete: () => _confirmDelete(context, bill),
                      onEdit: () => _editBill(context, bill),
                    );
                  },
                  separatorBuilder: (_, __) => const Divider(height: 16),
                  itemCount: filtered.length,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  List<Bill> _filteredBills() {
    final phone = _searchPhoneController.text.trim();
    return widget.controller.bills.where((bill) {
      final phoneMatch =
          phone.isEmpty || bill.customer.phone.contains(phone);
      final date = bill.createdAt.toLocal();
      final afterStart = _fromDate == null ||
          !date.isBefore(DateTime(
            _fromDate!.year,
            _fromDate!.month,
            _fromDate!.day,
          ));
      final beforeEnd = _toDate == null ||
          !date.isAfter(DateTime(
            _toDate!.year,
            _toDate!.month,
            _toDate!.day,
            23,
            59,
            59,
          ));
      return phoneMatch && afterStart && beforeEnd;
    }).toList();
  }

  Widget _filtersRow(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _searchPhoneController,
          decoration: InputDecoration(
            labelText: 'Find customer by phone',
            prefixIcon: const Icon(Icons.search),
            suffixIcon: _searchPhoneController.text.isEmpty
                ? null
                : IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () {
                      _searchPhoneController.clear();
                      setState(() {});
                    },
                  ),
          ),
          keyboardType: TextInputType.phone,
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _FilterChipButton(
              label: _fromDate == null
                  ? 'From date'
                  : 'From: ${DateFormat('dd MMM yyyy').format(_fromDate!)}',
              icon: Icons.calendar_today,
              onPressed: _pickFromDate,
              onClear: _fromDate != null
                  ? () => setState(() => _fromDate = null)
                  : null,
            ),
            _FilterChipButton(
              label: _toDate == null
                  ? 'To date'
                  : 'To: ${DateFormat('dd MMM yyyy').format(_toDate!)}',
              icon: Icons.event,
              onPressed: _pickToDate,
              onClear:
                  _toDate != null ? () => setState(() => _toDate = null) : null,
            ),
          ],
        ),
      ],
    );
  }

  Future<void> _pickFromDate() async {
    final now = DateTime.now();
    final selected = await showDatePicker(
      context: context,
      firstDate: now.subtract(const Duration(days: 365 * 5)),
      lastDate: now.add(const Duration(days: 365 * 5)),
      initialDate: _fromDate ?? now,
    );
    if (selected != null) {
      setState(() => _fromDate = selected);
    }
  }

  Future<void> _pickToDate() async {
    final now = DateTime.now();
    final selected = await showDatePicker(
      context: context,
      firstDate: now.subtract(const Duration(days: 365 * 5)),
      lastDate: now.add(const Duration(days: 365 * 5)),
      initialDate: _toDate ?? now,
    );
    if (selected != null) {
      setState(() => _toDate = selected);
    }
  }

  Future<void> _confirmDelete(BuildContext context, Bill bill) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete bill?'),
        content: Text(
            'Remove bill for ${bill.customer.name}? This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text(
              'Delete',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await widget.controller.deleteBill(bill.id);
    }
  }

  void _editBill(BuildContext context, Bill bill) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [_gradientStart, _gradientEnd],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Scaffold(
            backgroundColor: Colors.transparent,
            appBar: AppBar(
              title: const Text('Edit bill'),
            ),
            body: SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1380),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: AddBillScreen(
                      controller: widget.controller,
                      editingBill: bill,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

BoxDecoration _panelDecoration() {
  return BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(14),
    border: Border.all(color: Colors.grey.shade200),
    boxShadow: [
      BoxShadow(
        color: Colors.black.withOpacity(0.05),
        blurRadius: 14,
        offset: const Offset(0, 8),
      ),
    ],
  );
}

class _ResponsiveField {
  const _ResponsiveField(this.child, {this.span = 1});

  final Widget child;
  final int span;
}

class _ItemRowData {
  _ItemRowData()
      : description = TextEditingController(),
        quantityController = TextEditingController(text: '1'),
        rateController = TextEditingController(text: '0.0');

  _ItemRowData.prefilled({
    required String descriptionText,
    required int quantity,
    required double rate,
  })  : description = TextEditingController(text: descriptionText),
        quantityController =
            TextEditingController(text: quantity.toString()),
        rateController = TextEditingController(text: rate.toStringAsFixed(2));

  final TextEditingController description;
  final TextEditingController quantityController;
  final TextEditingController rateController;

  int get quantity => int.tryParse(quantityController.text.trim()) ?? 0;
  double get rate => double.tryParse(rateController.text.trim()) ?? 0;

  void dispose() {
    description.dispose();
    quantityController.dispose();
    rateController.dispose();
  }
}

class _ItemRow extends StatelessWidget {
  const _ItemRow({
    super.key,
    required this.data,
    this.onRemove,
  });

  final _ItemRowData data;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: TextFormField(
              controller: data.description,
              decoration: const InputDecoration(
                labelText: 'Work / Part',
                prefixIcon: Icon(Icons.handyman),
              ),
              // Optional field per requirement.
              validator: (_) => null,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: TextFormField(
              controller: data.quantityController,
              decoration: const InputDecoration(
                labelText: 'Qty',
              ),
              keyboardType: TextInputType.number,
              validator: (value) {
                final qty = int.tryParse(value?.trim() ?? '');
                if (qty == null || qty <= 0) {
                  return 'Qty?';
                }
                return null;
              },
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: TextFormField(
              controller: data.rateController,
              decoration: const InputDecoration(
                labelText: 'Rate',
                prefixText: 'Rs ',
              ),
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              validator: (value) {
                final rate = double.tryParse(value?.trim() ?? '');
                if (rate == null || rate <= 0) {
                  return 'Rate required';
                }
                return null;
              },
            ),
          ),
          if (onRemove != null) ...[
            const SizedBox(width: 8),
            IconButton(
              onPressed: onRemove,
              icon: const Icon(Icons.close),
              tooltip: 'Remove item',
            ),
          ],
        ],
      ),
    );
  }
}

class _BillTile extends StatelessWidget {
  const _BillTile({
    required this.bill,
    required this.onPrint,
    required this.onShare,
    required this.onPdf,
    required this.onDelete,
    required this.onEdit,
  });

  final Bill bill;
  final VoidCallback onPrint;
  final VoidCallback onShare;
  final VoidCallback onPdf;
  final VoidCallback onDelete;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final dateString =
        DateFormat('MMM d, yyyy h:mm a').format(bill.createdAt.toLocal());
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        children: [
          Container(
            width: 6,
            height: 56,
            decoration: BoxDecoration(
              color: _primaryAccent,
              borderRadius: BorderRadius.circular(6),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  bill.customer.name,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 2),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    _ChipText('${bill.deviceType} • $dateString'),
                    if (bill.customer.phone.isNotEmpty)
                      _ChipText('Phone: ${bill.customer.phone}'),
                    if (bill.customer.email.isNotEmpty)
                      _ChipText('Email: ${bill.customer.email}'),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Total: Rs ${bill.total.toStringAsFixed(2)}',
                  style: TextStyle(color: Colors.grey.shade800),
                ),
              ],
            ),
          ),
          Wrap(
            spacing: 4,
            children: [
              IconButton(
                tooltip: 'Print bill',
                icon: const Icon(Icons.print),
                onPressed: onPrint,
              ),
              IconButton(
                tooltip: 'Share (WhatsApp supported)',
                icon: const Icon(Icons.share),
                onPressed: onShare,
              ),
              IconButton(
                tooltip: 'Edit bill',
                icon: const Icon(Icons.edit),
                onPressed: onEdit,
              ),
              IconButton(
                tooltip: 'Download PDF',
                icon: const Icon(Icons.picture_as_pdf),
                onPressed: onPdf,
              ),
              IconButton(
                tooltip: 'Remove',
                icon: const Icon(Icons.delete_outline),
                onPressed: onDelete,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ChipText extends StatelessWidget {
  const _ChipText(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Text(
        label,
        style: TextStyle(color: Colors.grey.shade800),
      ),
    );
  }
}

class _FilterChipButton extends StatelessWidget {
  const _FilterChipButton({
    required this.label,
    required this.icon,
    required this.onPressed,
    this.onClear,
  });

  final String label;
  final IconData icon;
  final VoidCallback onPressed;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      ),
      onPressed: onPressed,
      icon: Icon(icon, size: 18),
      label: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label),
          if (onClear != null) ...[
            const SizedBox(width: 6),
            GestureDetector(
              onTap: onClear,
              child: const Icon(Icons.close, size: 16),
            ),
          ],
        ],
      ),
    );
  }
}

class _ResetMark extends StatelessWidget {
  const _ResetMark({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          colors: [
            Color(0xFF22252A),
            Color(0xFF3A3F46),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.25),
            blurRadius: 8,
            offset: const Offset(2, 4),
          ),
        ],
        border: Border.all(color: Colors.black.withOpacity(0.35), width: 1),
      ),
      alignment: Alignment.center,
      child: Text(
        'R',
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w900,
          fontSize: size * 0.45,
          letterSpacing: 1.4,
          shadows: const [
            Shadow(color: Colors.black45, blurRadius: 6, offset: Offset(1, 2)),
          ],
        ),
      ),
    );
  }
}

class _ResetWordmark extends StatelessWidget {
  const _ResetWordmark({required this.fontSize});

  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return Text(
      'RESET',
      style: TextStyle(
        fontWeight: FontWeight.w900,
        letterSpacing: 1.6,
        fontSize: fontSize,
        color: Colors.black.withOpacity(0.9),
        shadows: const [
          Shadow(
            color: Colors.black26,
            blurRadius: 6,
            offset: Offset(1, 2),
          ),
        ],
      ),
    );
  }
}
