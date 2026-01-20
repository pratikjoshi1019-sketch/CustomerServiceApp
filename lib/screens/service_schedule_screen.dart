
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:intl/intl.dart';
import '../models/customer.dart';
import '../helpers/database_helper.dart';
import '../widgets/app_drawer.dart';

class ServiceScheduleScreen extends StatefulWidget {
  const ServiceScheduleScreen({super.key});

  @override
  State<ServiceScheduleScreen> createState() => _ServiceScheduleScreenState();
}

class _ServiceScheduleScreenState extends State<ServiceScheduleScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  
  // List helpers
  List<Customer> _customers = [];
  bool _isLoading = false;
  
  // Define time ranges
  int _selectedIndex = 0; // 0: Today, 1: Tomorrow, 2: Week, 3: Month

  // Search filter
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

  // Dialog State
  bool _isUpdating = false;
  bool _isSearchActive = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _tabController.addListener(() {
      if (_tabController.indexIsChanging) return;
      setState(() {
        _selectedIndex = _tabController.index;
      });
      _loadData();
    });
    _loadData(); // Initial load
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    
    final now = DateTime.now();
    List<Customer> results = [];
    
    String fmt(DateTime d) => DateFormat('yyyy-MM-dd').format(d);

    try {
      if (_selectedIndex == 0) {
        // Today
        results = await DatabaseHelper.instance.getServicesForDate(fmt(now), limit: 200);
      } else if (_selectedIndex == 1) {
        // Tomorrow
        results = await DatabaseHelper.instance.getServicesForDate(fmt(now.add(const Duration(days: 1))), limit: 200);
      } else if (_selectedIndex == 2) {
        // Week
        final end = now.add(const Duration(days: 7));
        results = await DatabaseHelper.instance.getServicesForRange(fmt(now), fmt(end), limit: 200);
      } else {
        // Month
        final end = now.add(const Duration(days: 30));
        results = await DatabaseHelper.instance.getServicesForRange(fmt(now), fmt(end), limit: 200);
      }

      // Apply Local Search Filter
      if (_searchQuery.isNotEmpty) {
        final query = _searchQuery.toLowerCase();
        results = results.where((c) {
          return c.name.toLowerCase().contains(query) || 
                 c.address.toLowerCase().contains(query) ||
                 c.itemSold.toLowerCase().contains(query);
        }).toList();
      }
      
      setState(() {
        _customers = results;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _markAsDone(Customer customer) async {
    // 1. Ask for details via Dialog
    final DateTime? nextService = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 90)), // Default 3 months
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365 * 5)),
      helpText: 'Select Next Service Date',
    );

    if (nextService == null) return;

    if (!mounted) return;

    final result = await showDialog<String>(
      context: context,
      builder: (context) {
        final noteController = TextEditingController();
        return AlertDialog(
          title: const Text('Add Service Note?'),
          content: TextField(
            controller: noteController,
            decoration: const InputDecoration(
              hintText: 'e.g., Filter changed, general service...',
              border: OutlineInputBorder(),
            ),
            maxLines: 2,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, ''), // No note
              child: const Text('Skip Note'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, noteController.text),
              child: const Text('Save'),
            ),
          ],
        );
      },
    );

    if (result == null) return; // Dismissed

    // 2. Perform Update
    setState(() => _isUpdating = true);

    try {
      final today = DateFormat('yyyy-MM-dd').format(DateTime.now());
      final nextDate = DateFormat('yyyy-MM-dd').format(nextService);
      
      // Update history
      String newHistory = customer.complainHistory;
      if (result.isNotEmpty) {
        newHistory = '${result.trim()} ($today)\n$newHistory'; 
      }
      
      final updatedCustomer = Customer(
        id: customer.id,
        name: customer.name,
        address: customer.address,
        itemSold: customer.itemSold,
        saleDate: customer.saleDate,
        serviceDate: today, // Last service becomes today
        nextServiceDate: nextDate, // Updated next due
        complainHistory: newHistory,
        instrumentHistory: customer.instrumentHistory,
      );

      await DatabaseHelper.instance.update(updatedCustomer);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Marked as done. Next due: $nextDate'),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
          ),
        );
        _loadData(); // Refresh list
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    } finally {
      if (mounted) setState(() => _isUpdating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        title: !_isSearchActive 
          ? const Text('Service Schedule', style: TextStyle(fontWeight: FontWeight.w600))
          : TextField(
              controller: _searchController,
              autofocus: true,
              decoration: const InputDecoration(
                hintText: 'Filter by name, address...',
                border: InputBorder.none,
                hintStyle: TextStyle(color: Colors.grey),
              ),
              style: const TextStyle(color: Colors.black),
              onChanged: (val) {
                setState(() => _searchQuery = val);
                _loadData(); // Trigger local filter
              },
            ),
        centerTitle: true,
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        actions: [
          IconButton(
            icon: Icon(!_isSearchActive ? Icons.search : Icons.close),
            onPressed: () {
              setState(() {
                if (_isSearchActive) {
                   _isSearchActive = false;
                   _searchQuery = '';
                   _searchController.clear();
                   _loadData();
                } else {
                   _isSearchActive = true;
                }
              });
            },
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(60),
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFFE9ECEF),
              borderRadius: BorderRadius.circular(25),
            ),
            child: TabBar(
              controller: _tabController,
              indicator: BoxDecoration(
                borderRadius: BorderRadius.circular(25),
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.1),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              labelColor: Theme.of(context).primaryColor,
              unselectedLabelColor: Colors.grey[600],
              labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
              indicatorSize: TabBarIndicatorSize.tab,
              dividerColor: Colors.transparent,
              tabs: const [
                Tab(child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.today, size: 16), SizedBox(width: 4), Text('Today')])),
                Tab(child: Text('Tmrw')),
                Tab(text: 'Week'),
                Tab(text: 'Month'),
              ],
            ),
          ),
        ),
      ),
      drawer: const AppDrawer(),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _customers.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: Colors.orange.withValues(alpha: 0.1),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(Icons.event_available, size: 48, color: Colors.orange[300]),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'No services scheduled.',
                        style: TextStyle(color: Colors.grey[600], fontSize: 16),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _customers.length,
                  itemBuilder: (context, index) {
                    final customer = _customers[index];
                    return _buildServiceCard(customer, index);
                  },
                ),
    );
  }

  Widget _buildServiceCard(Customer customer, int index) {
    bool isUrgent = _selectedIndex == 0; // Today is urgent
    Color statusColor = isUrgent ? const Color(0xFFD32F2F) : const Color(0xFF1976D2);
    Color statusBg = isUrgent ? const Color(0xFFFFEBEE) : const Color(0xFFE3F2FD);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => _showDetailDialog(customer),
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                Container(
                  width: 4,
                  height: 50,
                  decoration: BoxDecoration(
                    color: statusColor,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        customer.name,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        customer.address,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: Colors.grey[600], fontSize: 13),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: statusBg,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Row(
                              children: [
                                Icon(Icons.calendar_today, size: 12, color: statusColor),
                                const SizedBox(width: 4),
                                Text(
                                  customer.nextServiceDate,
                                  style: TextStyle(
                                    color: statusColor, 
                                    fontSize: 12, 
                                    fontWeight: FontWeight.bold
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          if (customer.itemSold.isNotEmpty)
                            Text('•  ${customer.itemSold}', style: const TextStyle(color: Colors.grey, fontSize: 12)),
                        ],
                      ),
                    ],
                  ),
                ),
                Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.check_circle_outline, color: Colors.green),
                      tooltip: 'Mark as Done',
                      onPressed: () => _markAsDone(customer),
                    ),
                    const SizedBox(width: 4),
                    Container(
                       decoration: BoxDecoration(
                         color: Colors.grey[100],
                         shape: BoxShape.circle,
                       ),
                       child: IconButton(
                         icon: const Icon(Icons.arrow_forward_ios, size: 14, color: Colors.grey),
                         onPressed: () => _showDetailDialog(customer),
                       ),
                    ),
                  ],
                )
              ],
            ),
          ),
        ),
      ),
    ).animate().fadeIn(delay: (50 * index).ms).slideX(begin: 0.1, end: 0);
  }

  void _showDetailDialog(Customer customer) {
    showDialog(
      context: context, 
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            CircleAvatar(
              backgroundColor: Colors.blueGrey[50],
              child: Text(customer.name[0], style: const TextStyle(color: Colors.blueGrey)),
            ),
            const SizedBox(width: 12),
            Expanded(child: Text(customer.name, style: const TextStyle(fontSize: 18))),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
             _buildDialogRow(Icons.location_on, customer.address),
             const SizedBox(height: 12),
             _buildDialogRow(Icons.phone_android, customer.itemSold),
             if (customer.complainHistory.isNotEmpty) ...[
               const Divider(height: 24),
               const Text("History", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.grey)),
               const SizedBox(height: 4),
               Text(customer.complainHistory),
             ]
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx), 
            child: const Text('Close', style: TextStyle(color: Colors.grey))
          ),
          ElevatedButton.icon(
             onPressed: () {
               Navigator.pop(ctx);
               _markAsDone(customer);
             },
             icon: const Icon(Icons.check, size: 16),
             label: const Text("Mark Done"),
             style: ElevatedButton.styleFrom(
               elevation: 0,
               backgroundColor: Colors.green,
               foregroundColor: Colors.white,
               shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
             ), 
          ),
        ],
      )
    );
  }

  Widget _buildDialogRow(IconData icon, String text) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: Colors.grey[400]),
        const SizedBox(width: 12),
        Expanded(child: Text(text, style: const TextStyle(fontSize: 14))),
      ],
    );
  }
}
