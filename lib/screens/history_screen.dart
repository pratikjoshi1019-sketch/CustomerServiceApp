
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:intl/intl.dart';
import '../models/customer.dart';
import '../helpers/database_helper.dart';
import '../widgets/app_drawer.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  TextEditingController _searchController = TextEditingController();
  Timer? _debounce;

  @override
  void dispose() {
    _searchController.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  void _onSearchChanged(String query) {
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), () {
      _loadHistory();
    });
  }

  Future<void> _loadHistory() async {
    setState(() => _isLoading = true);
    try {
      String? start;
      String? end;
      if (_selectedDateRange != null) {
        start = DateFormat('yyyy-MM-dd').format(_selectedDateRange!.start);
        end = DateFormat('yyyy-MM-dd').format(_selectedDateRange!.end);
      }
      
      final results = await DatabaseHelper.instance.getServiceHistory(
        startDate: start,
        endDate: end,
        status: 'Completed',
        query: _searchController.text,
        limit: 100,
      );
      
      setState(() {
        _history = results;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  // ... (rest of methods like _pickDateRange, _clearFilter, _showUpdateStatusDialog - keep unchanged)

  Future<void> _pickDateRange() async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      initialDateRange: _selectedDateRange,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            useMaterial3: true,
            colorScheme: ColorScheme.fromSeed(seedColor: Colors.blueGrey),
          ),
          child: child!,
        );
      },
    );
    
    if (picked != null) {
      setState(() => _selectedDateRange = picked);
      _loadHistory();
    }
  }

  void _clearFilter() {
    setState(() => _selectedDateRange = null);
    _loadHistory();
  }
  
  // ... (keep _showUpdateStatusDialog unchanged)
  // Re-declare it only if needed for context, but here we just need to target the build method block next.
  // Actually, I can replace just the methods I changed.
  
  // WAIT, I need to insert the TextField into the UI as well.
  // Let's replace the whole body column logic or insert it.

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        title: const Text('Service History', style: TextStyle(fontWeight: FontWeight.w600)),
        centerTitle: true,
        backgroundColor: Colors.white,
        elevation: 0,
        foregroundColor: Colors.black87,
        actions: [
          if (_selectedDateRange != null)
            IconButton(
              icon: const Icon(Icons.filter_list_off, color: Colors.redAccent),
              onPressed: _clearFilter,
              tooltip: 'Clear Filter',
            ),
          IconButton(
            icon: Icon(_selectedDateRange == null ? Icons.filter_list : Icons.date_range, color: Colors.blueGrey),
            onPressed: _pickDateRange,
            tooltip: 'Filter by Date',
          ),
        ],
      ),
      drawer: const AppDrawer(),
      body: Column(
        children: [
          Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: TextField(
              controller: _searchController,
              onChanged: _onSearchChanged,
              decoration: InputDecoration(
                hintText: 'Search by Customer Name',
                prefixIcon: const Icon(Icons.search),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Colors.grey.shade300),
                ),
                filled: true,
                fillColor: Colors.grey.shade50,
              ),
            ),
          ),
          if (_selectedDateRange != null)
            Container(
              width: double.infinity,
              color: Colors.blueGrey[50],
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                   const Icon(Icons.date_range, size: 16, color: Colors.blueGrey),
                   const SizedBox(width: 8),
                   Text(
                     '${DateFormat('MMM d, y').format(_selectedDateRange!.start)} - ${DateFormat('MMM d, y').format(_selectedDateRange!.end)}',
                     style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.blueGrey),
                   ),
                ],
              ),
            ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _history.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.history_toggle_off, size: 60, color: Colors.grey[300]),
                            const SizedBox(height: 16),
                            Text(
                              'No completed services found.',
                              style: TextStyle(color: Colors.grey[500], fontSize: 18),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: _history.length,
                        itemBuilder: (context, index) {
                          final customer = _history[index];
                          return _buildHistoryCard(customer, index);
                        },
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildHistoryCard(Customer customer, int index) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
         border: Border.all(color: Colors.grey.withValues(alpha: 0.1)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          leading: CircleAvatar(
            backgroundColor: Colors.green[50],
            child: const Icon(Icons.check, color: Colors.green),
          ),
          title: Text(
            customer.name,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Service Date: ${customer.serviceDate}',
                style: const TextStyle(color: Colors.black87, fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 2),
              Text(customer.address, style: TextStyle(color: Colors.grey[600], fontSize: 12)),
            ],
          ),
          trailing: IconButton(
            icon: const Icon(Icons.edit_note, color: Colors.blueGrey),
            onPressed: () => _showUpdateStatusDialog(customer),
          ),
          children: [
             Padding(
               padding: const EdgeInsets.all(16.0),
               child: Column(
                 crossAxisAlignment: CrossAxisAlignment.start,
                 children: [
                   _buildInfoRow(Icons.inventory_2, 'Item', customer.itemSold),
                   const SizedBox(height: 8),
                   _buildInfoRow(Icons.event, 'Next Due', customer.nextServiceDate),
                   if (customer.serviceNotes.isNotEmpty) ...[
                     const SizedBox(height: 8),
                     _buildInfoRow(Icons.note, 'Notes', customer.serviceNotes),
                   ],
                    if (customer.complainHistory.isNotEmpty) ...[
                      const Divider(height: 24),
                      const Text('Recent History:', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey)),
                      const SizedBox(height: 4),
                      Text(customer.complainHistory),
                    ]
                 ],
               ),
             )
          ],
        ),
      ),
    ).animate().fadeIn(delay: (30 * index).ms).slideX(begin: 0.1, end: 0);
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, size: 16, color: Colors.grey[600]),
        const SizedBox(width: 8),
        Text('$label: ', style: TextStyle(color: Colors.grey[800], fontWeight: FontWeight.bold)),
        Expanded(child: Text(value, style: const TextStyle(color: Colors.black87))),
      ],
    );
  }
}
