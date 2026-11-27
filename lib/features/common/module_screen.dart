import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/auth/auth_provider.dart';

enum Module {
  billing,
  customers,
  menu,
  inventory,
  production,
  reports,
  notifications,
}

class ModuleScreen extends StatefulWidget {
  const ModuleScreen({super.key, required this.title, required this.module});

  final String title;
  final Module module;

  @override
  State<ModuleScreen> createState() => _ModuleScreenState();
}

class _ModuleScreenState extends State<ModuleScreen> {
  bool _loading = true;
  String? _error;
  List<dynamic> _rows = const [];
  final _search = TextEditingController();

  String get _path {
    switch (widget.module) {
      case Module.billing:
      case Module.reports:
        return '/admin/production/financial-reports';
      case Module.customers:
        return '/admin/customers';
      case Module.menu:
        return '/admin/production/menu-items?status=all&limit=100';
      case Module.inventory:
        return '/admin/stock/items?status=all&limit=100';
      case Module.production:
        return '/admin/production/records?limit=100';
      case Module.notifications:
        return '/notifications';
    }
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load([String? search]) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final auth = context.read<AuthProvider>();
    try {
      var path = _path;
      if (search != null && search.trim().isNotEmpty) {
        if (widget.module == Module.customers) {
          path =
              '/admin/customers?q=${Uri.encodeQueryComponent(search.trim())}';
        } else if (widget.module == Module.inventory) {
          path =
              '/admin/stock/items?q=${Uri.encodeQueryComponent(search.trim())}&status=all&limit=100';
        } else if (widget.module == Module.menu) {
          path =
              '/admin/production/menu-items?q=${Uri.encodeQueryComponent(search.trim())}&status=all&limit=100';
        }
      }
      final response = await auth.api.get(path);
      var data = response['data'];
      if (widget.module == Module.reports) {
        data = (data is Map ? data['menuItems'] : null) ?? const [];
      }
      if (widget.module == Module.billing) {
        data =
            (response['data'] is Map ? response['data']['sales'] : null) ??
            const [];
      }
      setState(() {
        _rows = data is List ? data : const [];
      });
    } on DioException catch (error) {
      setState(() => _error = auth.api.message(error));
    } catch (error) {
      setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Map<String, dynamic> _asMap(dynamic value) =>
      value is Map ? Map<String, dynamic>.from(value) : {};

  String _titleFor(dynamic row) {
    final item = _asMap(row);
    return item['title']?.toString() ??
        item['name']?.toString() ??
        item['fullName']?.toString() ??
        item['reference']?.toString() ??
        item['message']?.toString() ??
        'Record';
  }

  String _subtitleFor(dynamic row) {
    final item = _asMap(row);
    switch (widget.module) {
      case Module.customers:
        return '${item['phoneNumber'] ?? ''} · ₹${item['totalSpending'] ?? 0}';
      case Module.menu:
        return '${item['category'] ?? ''} · ₹${item['price'] ?? 0} · ${item['isVegetarian'] == true ? 'Veg' : 'Non-Veg'}';
      case Module.inventory:
        return '${item['sku'] ?? 'No SKU'} · ${item['quantity'] ?? 0} ${item['unit'] ?? ''}';
      case Module.production:
        final menu = _asMap(item['menuItem']);
        return '${menu['name'] ?? ''} · ${item['productionQuantity'] ?? 0} ${item['productionUnit'] ?? ''}';
      case Module.billing:
        return '${item['paymentMethod'] ?? ''} · ₹${item['totalAmount'] ?? 0}';
      case Module.reports:
        return 'Sales: ₹${item['salesRevenue'] ?? 0} · Cost: ₹${item['productionCost'] ?? 0}';
      case Module.notifications:
        return '${item['category'] ?? 'general'} · ${item['readAt'] == null ? 'Unread' : 'Read'}';
    }
  }

  IconData get _icon {
    switch (widget.module) {
      case Module.billing:
        return Icons.receipt_long_outlined;
      case Module.customers:
        return Icons.people_outline;
      case Module.menu:
        return Icons.restaurant_menu;
      case Module.inventory:
        return Icons.inventory_2_outlined;
      case Module.production:
        return Icons.soup_kitchen_outlined;
      case Module.reports:
        return Icons.bar_chart_outlined;
      case Module.notifications:
        return Icons.notifications_outlined;
    }
  }

  Future<void> _markNotificationRead(Map<String, dynamic> item) async {
    final auth = context.read<AuthProvider>();
    await auth.api.patch('/notifications/${item['id']}/read');
    await _load();
  }

  Future<void> _createSimpleRecord() async {
    if (widget.module == Module.customers) {
      await _customerDialog();
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Use the dedicated API workflow for this module.'),
      ),
    );
  }

  Future<void> _customerDialog([Map<String, dynamic>? existing]) async {
    final name = TextEditingController(
      text: existing?['fullName']?.toString() ?? '',
    );
    final phone = TextEditingController(
      text: existing?['phoneNumber']?.toString() ?? '',
    );
    final email = TextEditingController(
      text: existing?['email']?.toString() ?? '',
    );
    final address = TextEditingController(
      text: existing?['address']?.toString() ?? '',
    );
    final auth = context.read<AuthProvider>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(existing == null ? 'Add customer' : 'Edit customer'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: name,
                decoration: const InputDecoration(labelText: 'Full name'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: phone,
                decoration: const InputDecoration(labelText: 'Phone number'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: email,
                decoration: const InputDecoration(labelText: 'Email'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: address,
                decoration: const InputDecoration(labelText: 'Address'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (confirmed != true) {
      name.dispose();
      phone.dispose();
      email.dispose();
      address.dispose();
      return;
    }
    try {
      final body = {
        'fullName': name.text.trim(),
        'phoneNumber': phone.text.trim(),
        'email': email.text.trim().isEmpty ? null : email.text.trim(),
        'address': address.text.trim(),
      };
      if (existing == null) {
        await auth.api.post('/admin/customers', body);
      } else {
        await auth.api.patch('/admin/customers/${existing['id']}', body);
      }
      await _load();
    } on DioException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(auth.api.message(error))));
      }
    } finally {
      name.dispose();
      phone.dispose();
      email.dispose();
      address.dispose();
    }
  }

  Future<void> _deleteCustomer(Map<String, dynamic> item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Deactivate customer'),
        content: Text('Deactivate ${item['fullName']}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Deactivate'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    if (!mounted) return;
    final auth = context.read<AuthProvider>();
    try {
      await auth.api.delete('/admin/customers/${item['id']}');
      await _load();
    } on DioException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(auth.api.message(error))));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final session = auth.session!;
    final canUpdateCustomer =
        widget.module == Module.customers &&
        session.hasPermission('customers:update');

    return RefreshIndicator(
      onRefresh: () => _load(_search.text),
      child: Column(
        children: [
          if ([
            Module.customers,
            Module.menu,
            Module.inventory,
          ].contains(widget.module))
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: Column(
                children: [
                  TextField(
                    controller: _search,
                    textInputAction: TextInputAction.search,
                    onSubmitted: _load,
                    decoration: InputDecoration(
                      labelText: 'Search ${widget.title.toLowerCase()}',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: IconButton(
                        onPressed: () => _load(_search.text),
                        icon: const Icon(Icons.arrow_forward),
                      ),
                    ),
                  ),
                  if (widget.module == Module.customers &&
                      context.watch<AuthProvider>().session?.hasPermission(
                            'customers:create',
                          ) ==
                          true)
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton.icon(
                        onPressed: _createSimpleRecord,
                        icon: const Icon(Icons.add),
                        label: const Text('Add customer'),
                      ),
                    ),
                ],
              ),
            ),
          if (_loading)
            const Expanded(child: Center(child: CircularProgressIndicator()))
          else if (_error != null)
            Expanded(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(_error!, textAlign: TextAlign.center),
                ),
              ),
            )
          else if (_rows.isEmpty)
            Expanded(
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(_icon, size: 52, color: Colors.grey),
                    const SizedBox(height: 12),
                    Text('No ${widget.title.toLowerCase()} found'),
                  ],
                ),
              ),
            )
          else
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: _rows.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final row = _asMap(_rows[index]);
                  return Card(
                    child: ListTile(
                      leading: Icon(_icon),
                      title: Text(_titleFor(row)),
                      subtitle: Text(_subtitleFor(row)),
                      trailing:
                          widget.module == Module.customers &&
                              (canUpdateCustomer)
                          ? PopupMenuButton<String>(
                              onSelected: (value) {
                                if (value == 'edit') _customerDialog(row);
                                if (value == 'delete') _deleteCustomer(row);
                              },
                              itemBuilder: (_) => const [
                                PopupMenuItem(
                                  value: 'edit',
                                  child: Text('Edit'),
                                ),
                                PopupMenuItem(
                                  value: 'delete',
                                  child: Text('Deactivate'),
                                ),
                              ],
                            )
                          : widget.module == Module.notifications
                          ? TextButton(
                              onPressed: row['readAt'] == null
                                  ? () => _markNotificationRead(row)
                                  : null,
                              child: Text(
                                row['readAt'] == null ? 'Mark read' : 'Read',
                              ),
                            )
                          : null,
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}
