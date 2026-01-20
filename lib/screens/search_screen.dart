
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:intl/intl.dart';
import 'dart:async';
import '../models/customer.dart';
import '../helpers/database_helper.dart';
import '../widgets/app_drawer.dart';
import 'add_customer_screen.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  
  List<Customer> _customers = [];
  bool _isLoading = false;
  bool _hasMore = true;
  int _offset = 0;
  final int _limit = 10;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _loadCustomers();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >= _scrollController.position.maxScrollExtent - 200 &&
        !_isLoading &&
        _hasMore) {
      _loadCustomers();
    }
  }

  void _onSearchChanged(String query) {
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), () {
      setState(() {
        _customers = [];
        _offset = 0;
        _hasMore = true;
      });
      _loadCustomers();
    });
  }

  Future<void> _loadCustomers() async {
    if (_isLoading) return;
    setState(() => _isLoading = true);

    try {
      final query = _searchController.text;
      final results = await DatabaseHelper.instance.searchCustomers(query, limit: _limit, offset: _offset);
      
      setState(() {
        _customers.addAll(results);
        _offset += _limit;
        _hasMore = results.length == _limit;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      // Handle error potentially
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA), // Soft professional grey
      appBar: AppBar(
        title: const Text('Search Database', style: TextStyle(fontWeight: FontWeight.w600)),
        centerTitle: true,
        backgroundColor: Colors.white,
        elevation: 0,
        foregroundColor: Colors.black87,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(80),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(50),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.08),
                    blurRadius: 15,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: TextField(
                controller: _searchController,
                onChanged: _onSearchChanged,
                decoration: InputDecoration(
                  hintText: 'Search clients, addresses, devices...',
                  hintStyle: TextStyle(color: Colors.grey[400]),
                  prefixIcon: Icon(Icons.search, color: Colors.blueGrey[400]),
                  suffixIcon: _searchController.text.isNotEmpty 
                      ? IconButton(
                          icon: const Icon(Icons.clear, size: 20),
                          onPressed: () {
                            _searchController.clear();
                            _onSearchChanged('');
                          },
                        )
                      : null,
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
                ),
              ),
            ),
          ),
        ),
      ),
      drawer: const AppDrawer(),
      body: _customers.isEmpty && !_isLoading
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                   Container(
                     padding: const EdgeInsets.all(30),
                     decoration: BoxDecoration(
                       color: Colors.blueGrey.withValues(alpha: 0.05),
                       shape: BoxShape.circle,
                     ),
                     child: Icon(FontAwesomeIcons.magnifyingGlass, size: 50, color: Colors.blueGrey[200]),
                   ),
                  const SizedBox(height: 20),
                  Text('No clients found', 
                    style: TextStyle(color: Colors.blueGrey[300], fontSize: 18, fontWeight: FontWeight.w500)
                  ),
                ],
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              controller: _scrollController,
              itemCount: _customers.length + (_hasMore ? 1 : 0),
              itemBuilder: (context, index) {
                if (index == _customers.length) {
                  return const Center(child: Padding(
                    padding: EdgeInsets.all(24.0),
                    child: CircularProgressIndicator(),
                  ));
                }
                final customer = _customers[index];
                return _buildProfessionalCard(customer, index);
              },
            ),
    );
  }

  Widget _buildProfessionalCard(Customer customer, int index) {
    final nextServiceDate = DateTime.tryParse(customer.nextServiceDate) ?? DateTime.now();
    final isOverdue = nextServiceDate.isBefore(DateTime.now()) && !customer.nextServiceDate.startsWith(DateFormat('yyyy-MM-dd').format(DateTime.now()));
    final isToday = customer.nextServiceDate.startsWith(DateFormat('yyyy-MM-dd').format(DateTime.now()));
    
    // Status Logic
    Color statusColor = Colors.grey;
    String statusText = 'Upcoming';
    if (isOverdue) {
      statusColor = Colors.redAccent;
      statusText = 'Overdue';
    } else if (isToday) {
      statusColor = Colors.orange;
      statusText = 'Today';
    } else {
      statusColor = Colors.green;
      statusText = 'On Track';
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.withValues(alpha: 0.1)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.all(16),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          leading: Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  statusColor.withValues(alpha: 0.2),
                  statusColor.withValues(alpha: 0.05),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: statusColor.withValues(alpha: 0.2)),
            ),
            child: Center(
              child: Text(
                customer.name.isNotEmpty ? customer.name.substring(0, 1).toUpperCase() : '?',
                style: TextStyle(color: statusColor, fontWeight: FontWeight.bold, fontSize: 20),
              ),
            ),
          ),
          title: Row(
            children: [
              Expanded(
                child: Text(
                  customer.name,
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF2D3436)),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.edit_outlined, size: 20, color: Colors.blueGrey),
                tooltip: 'Edit Details',
                splashRadius: 20,
                onPressed: () async {
                   final result = await Navigator.push(
                     context,
                     MaterialPageRoute(
                       builder: (_) => AddCustomerScreen(customerToEdit: customer),
                     ),
                   );
                   if (result == true) {
                     _onSearchChanged(_searchController.text);
                   }
                },
              ),
            ],
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 4.0),
                child: Row(
                  children: [
                    Icon(Icons.location_on_outlined, size: 14, color: Colors.blueGrey[300]),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        customer.address,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: Colors.grey[600], fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  statusText.toUpperCase(),
                  style: TextStyle(color: statusColor, fontSize: 10, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          children: [
             const Divider(color: Color(0xFFF1F2F6), thickness: 1),
            const SizedBox(height: 8),
            
            // Rich Info Grid
            Row(
              children: [
                Expanded(child: _buildRichInfoBlock('Product', customer.itemSold, Icons.inventory_2_outlined, Colors.purple)),
                const SizedBox(width: 12),
                Expanded(child: _buildRichInfoBlock('Next Due', customer.nextServiceDate, Icons.event_available, statusColor)),
              ],
            ),
             const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: _buildRichInfoBlock('Last Service', customer.serviceDate, Icons.history, Colors.blue)),
                const SizedBox(width: 12),
                Expanded(child: _buildRichInfoBlock('Phone', 'N/A', Icons.phone, Colors.grey)), 
              ],
            ),

            if (customer.complainHistory.isNotEmpty || customer.instrumentHistory.isNotEmpty) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8F9FA),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE9ECEF)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (customer.complainHistory.isNotEmpty)
                      _buildDetailRow('Recent History', customer.complainHistory, Icons.notes),
                    if (customer.instrumentHistory.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      _buildDetailRow('Parts Replaced', customer.instrumentHistory, Icons.build_circle_outlined),
                    ]
                  ],
                ),
              ),
            ]
          ],
        ),
      ),
    ).animate().fadeIn(delay: (50 * index).ms).slideY(begin: 0.1, end: 0);
  }
  Widget _buildRichInfoBlock(String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 14, color: color),
              const SizedBox(width: 6),
              Text(
                label.toUpperCase(),
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.5,
                  color: color.withValues(alpha: 0.8),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            value.isNotEmpty ? value : '-',
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 13,
              color: Colors.black87,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String content, IconData icon) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: Colors.blueGrey),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.blueGrey)),
              const SizedBox(height: 2),
              Text(content, style: const TextStyle(fontSize: 13, height: 1.4, color: Colors.black87)),
            ],
          ),
        ),
      ],
    );
  }
}
