import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';

import '../../core/auth/auth_provider.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  bool _loading = true;
  String? _error;
  Map<String, dynamic> _stock = {};
  Map<String, dynamic> _production = {};
  Map<String, dynamic> _summary = {};
  List<dynamic> _notifications = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final auth = context.read<AuthProvider>();
    try {
      final today = DateFormat('yyyy-MM-dd').format(DateTime.now());
      final futures = <Future<Map<String, dynamic>>>[];
      futures.add(
        auth.session?.hasPermission('dashboard:view') == true
            ? auth.api.get('/admin/dashboard/summary')
            : Future.value(<String, dynamic>{}),
      );
      if (auth.session?.hasPermission('inventory:read') == true) {
        futures.add(auth.api.get('/admin/stock/summary'));
      } else {
        futures.add(Future.value(<String, dynamic>{}));
      }
      if (auth.session?.hasPermission('production:reports:read') == true) {
        futures.add(
          auth.api.get('/admin/production/reports?from=$today&to=$today'),
        );
      } else {
        futures.add(Future.value(<String, dynamic>{}));
      }
      if (auth.session?.hasPermission('notifications:read') == true) {
        futures.add(auth.api.get('/notifications?limit=5'));
      } else {
        futures.add(Future.value(<String, dynamic>{}));
      }
      final results = await Future.wait(futures);
      if (!mounted) return;
      setState(() {
        _summary = Map<String, dynamic>.from(results[0]['data'] as Map? ?? {});
        _stock = Map<String, dynamic>.from(results[1]['data'] as Map? ?? {});
        _production = Map<String, dynamic>.from(
          results[2]['data'] as Map? ?? {},
        );
        _notifications = results[3]['data'] is List
            ? results[3]['data'] as List
            : const [];
      });
    } on DioException catch (error) {
      _error = auth.api.message(error);
    } catch (error) {
      _error = error.toString();
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  num _number(dynamic value) =>
      value is num ? value : num.tryParse(value?.toString() ?? '') ?? 0;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final session = auth.session!;
    final productionSummary = Map<String, dynamic>.from(
      _production['summary'] as Map? ?? {},
    );
    if (_loading) return const Center(child: CircularProgressIndicator());
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Good to see you, ${session.displayName.split(' ').first}',
            style: Theme.of(context).textTheme.headlineSmall
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(
            '${session.role[0].toUpperCase()}${session.role.substring(1)} workspace',
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Card(
                color: const Color(0xFFFFEBEE),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(
                    _error!,
                    style: const TextStyle(color: Color(0xFFB71C1C)),
                  ),
                ),
              ),
            ),
          const SizedBox(height: 16),
          GridView.count(
            crossAxisCount: MediaQuery.sizeOf(context).width > 600 ? 4 : 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1.25,
            children: [
              if (session.hasPermission('dashboard:view'))
                _MetricCard(
                  title: 'Today sales',
                  value:
                      '₹${_number(_summary['totalSalesToday']).toStringAsFixed(2)}',
                  icon: Icons.currency_rupee,
                  color: const Color(0xFF2E7D32),
                ),
              if (session.hasPermission('dashboard:view'))
                _MetricCard(
                  title: 'Today bills',
                  value: '${_number(_summary['totalBillsToday'])}',
                  icon: Icons.receipt_long_outlined,
                  color: const Color(0xFFF08A24),
                ),
              if (session.hasPermission('dashboard:view'))
                _MetricCard(
                  title: 'Cash',
                  value:
                      '₹${_number(_summary['cashCollection']).toStringAsFixed(2)}',
                  icon: Icons.payments_outlined,
                  color: const Color(0xFF10233F),
                ),
              if (session.hasPermission('dashboard:view'))
                _MetricCard(
                  title: 'UPI',
                  value:
                      '₹${_number(_summary['upiCollection']).toStringAsFixed(2)}',
                  icon: Icons.account_balance_wallet_outlined,
                  color: const Color(0xFF5E35B1),
                ),
              if (session.hasPermission('inventory:read'))
                _MetricCard(
                  title: 'Low stock',
                  value: '${_number(_stock['lowStock'])}',
                  icon: Icons.inventory_2_outlined,
                  color: const Color(0xFFF08A24),
                ),
              if (session.hasPermission('inventory:read'))
                _MetricCard(
                  title: 'Out of stock',
                  value: '${_number(_stock['outOfStock'])}',
                  icon: Icons.error_outline,
                  color: const Color(0xFFC62828),
                ),
              if (session.hasPermission('production:reports:read'))
                _MetricCard(
                  title: 'Production plates',
                  value: '${_number(productionSummary['platesProduced'])}',
                  icon: Icons.soup_kitchen_outlined,
                  color: const Color(0xFF2E7D32),
                ),
              if (session.hasPermission('production:reports:read'))
                _MetricCard(
                  title: 'Production cost',
                  value:
                      '₹${_number(productionSummary['totalProductionCost']).toStringAsFixed(2)}',
                  icon: Icons.currency_rupee,
                  color: const Color(0xFF10233F),
                ),
            ],
          ),
          if (_notifications.isNotEmpty) ...[
            const SizedBox(height: 20),
            Text(
              'Recent notifications',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            ..._notifications.take(5).map((item) {
              final notification = Map<String, dynamic>.from(item as Map);
              return Card(
                child: ListTile(
                  leading: const Icon(Icons.notifications_none),
                  title: Text(notification['title']?.toString() ?? ''),
                  subtitle: Text(notification['message']?.toString() ?? ''),
                ),
              );
            }),
          ],
        ],
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String title;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Icon(icon, color: color),
            Text(
              value,
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            Text(title),
          ],
        ),
      ),
    );
  }
}
