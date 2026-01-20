
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import '../models/customer.dart';
import '../helpers/database_helper.dart';
import '../widgets/app_drawer.dart';

class AddCustomerScreen extends StatefulWidget {
  final Customer? customerToEdit;

  const AddCustomerScreen({super.key, this.customerToEdit});

  @override
  State<AddCustomerScreen> createState() => _AddCustomerScreenState();
}

class _AddCustomerScreenState extends State<AddCustomerScreen> {
  final _formKey = GlobalKey<FormState>();
  
  late final TextEditingController _nameController;
  late final TextEditingController _addressController;
  late final TextEditingController _saleDateController;
  late final TextEditingController _serviceDateController;
  late final TextEditingController _nextServiceDateController;
  late final TextEditingController _complainController;
  late final TextEditingController _instrumentController;
  
  String _itemSold = 'R/O';
  final List<String> _items = ['R/O', 'Aquaguard'];

  @override
  void initState() {
    super.initState();
    final c = widget.customerToEdit;
    
    _nameController = TextEditingController(text: c?.name ?? '');
    _addressController = TextEditingController(text: c?.address ?? '');
    _saleDateController = TextEditingController(text: c?.saleDate ?? '');
    _serviceDateController = TextEditingController(text: c?.serviceDate ?? '');
    _nextServiceDateController = TextEditingController(text: c?.nextServiceDate ?? '');
    _complainController = TextEditingController(text: c?.complainHistory ?? '');
    _instrumentController = TextEditingController(text: c?.instrumentHistory ?? '');
    
    if (c != null && _items.contains(c.itemSold)) {
      _itemSold = c.itemSold;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _addressController.dispose();
    _saleDateController.dispose();
    _serviceDateController.dispose();
    _nextServiceDateController.dispose();
    _complainController.dispose();
    _instrumentController.dispose();
    super.dispose();
  }

  Future<void> _selectDate(TextEditingController controller) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              primary: Theme.of(context).primaryColor,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      controller.text = DateFormat('yyyy-MM-dd').format(picked);
    }
  }

  import 'dart:math';

  // ... (inside class)

  String _generateCustomId() {
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ';
    final random = Random();
    final letters = List.generate(4, (_) => chars[random.nextInt(chars.length)]).join();
    final numbers = List.generate(4, (_) => random.nextInt(10)).join();
    return '$letters$numbers';
  }

  Future<void> _deleteCustomer() async {
    if (widget.customerToEdit == null) return;
    
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Customer'),
        content: Text('Are you sure you want to delete ${widget.customerToEdit!.name}? This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ), // TextButton
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ), // TextButton
        ], // actions
      ), // AlertDialog
    ); // showDialog

    if (confirm == true) {
      await DatabaseHelper.instance.delete(widget.customerToEdit!.id!);
      if (mounted) {
        Navigator.pop(context, true); // Return true to refresh list
      } 
    }
  }

  Future<void> _saveCustomer() async {
    if (_formKey.currentState!.validate()) {
      final customId = widget.customerToEdit?.customId.isNotEmpty == true 
          ? widget.customerToEdit!.customId 
          : _generateCustomId();

      final customer = Customer(
        id: widget.customerToEdit?.id,
        name: _nameController.text,
        address: _addressController.text,
        itemSold: _itemSold,
        saleDate: _saleDateController.text,
        serviceDate: _serviceDateController.text,
        nextServiceDate: _nextServiceDateController.text,
        complainHistory: _complainController.text,
        instrumentHistory: _instrumentController.text,
        status: widget.customerToEdit?.status ?? 'Pending',
        serviceNotes: widget.customerToEdit?.serviceNotes ?? '',
        customId: customId,
      );

      // ... rest of save logic (update DatabaseHelper calls)
      
      String message;
      if (widget.customerToEdit == null) {
        await DatabaseHelper.instance.create(customer);
        message = 'Customer record has been saved successfully.\nID: $customId\nThe form is now ready for the next entry.';
      } else {
        await DatabaseHelper.instance.update(customer);
        message = 'Customer record has been updated successfully.';
      }

      if (mounted) {
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            icon: const Icon(Icons.check_circle, color: Colors.green, size: 48),
            title: const Text('Success'),
            content: Text(message, textAlign: TextAlign.center),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(context);
                  if (widget.customerToEdit != null) {
                    Navigator.pop(context, true); 
                  }
                },
                child: const Text('OK'),
              ),
            ],
          ),
        );

        if (widget.customerToEdit == null) {
          _formKey.currentState!.reset();
          _nameController.clear();
          _addressController.clear();
          _saleDateController.clear();
          _serviceDateController.clear();
          _nextServiceDateController.clear();
          _complainController.clear();
          _instrumentController.clear();
          setState(() => _itemSold = 'R/O');
        }
      }
    }
  }

  // ... (skipping unchanged code until build/buttons)

                        // Action Buttons
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            if (widget.customerToEdit == null)
                              TextButton(
                                onPressed: () {
                                  _formKey.currentState!.reset();
                                  _nameController.clear();
                                  _addressController.clear();
                                  _saleDateController.clear();
                                  _serviceDateController.clear();
                                  _nextServiceDateController.clear();
                                  _complainController.clear();
                                  _instrumentController.clear();
                                },
                                child: Text('Clear Form', style: TextStyle(color: Colors.grey[600])),
                              )
                            else 
                              TextButton.icon(
                                onPressed: _deleteCustomer,
                                icon: const Icon(Icons.delete, color: Colors.red),
                                label: const Text('Delete User', style: TextStyle(color: Colors.red)),
                              ),
                              
                            const SizedBox(width: 16),
                            Container(
                              // ... (Keep existing Save/Update button code)
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [primaryBlue, primaryTeal],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                borderRadius: BorderRadius.circular(12),
                                boxShadow: [
                                  BoxShadow(
                                    color: primaryTeal.withValues(alpha: 0.4),
                                    blurRadius: 10,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: ElevatedButton.icon(
                                onPressed: _saveCustomer,
                                icon: Icon(widget.customerToEdit == null ? Icons.save_alt : Icons.update, color: Colors.white),
                                label: Text(widget.customerToEdit == null ? 'Save Record' : 'Update Record', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.transparent,
                                  shadowColor: Colors.transparent,
                                  padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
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
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, Color color) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(FontAwesomeIcons.filePen, color: color, size: 24),
        ),
        const SizedBox(width: 16),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Entry Form',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
                color: const Color(0xFF2D3436),
              ),
            ),
            Text(
              'Please fill in all mandatory fields marked with *',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSectionHeader(String title, IconData icon, Color color) {
    return Row(
      children: [
        Icon(icon, size: 18, color: color),
        const SizedBox(width: 10),
        Text(
          title.toUpperCase(),
          style: TextStyle(
            color: color,
            fontWeight: FontWeight.bold,
            letterSpacing: 1.0,
            fontSize: 14,
          ),
        ),
      ],
    );
  }
  
  InputDecoration _buildInputDecoration(String label, {String? hint, IconData? prefixIcon, IconData? suffixIcon}) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: prefixIcon != null ? Icon(prefixIcon, size: 18, color: Colors.blueGrey) : null,
      suffixIcon: suffixIcon != null ? Icon(suffixIcon, size: 20, color: const Color(0xFF4CA1AF)) : null,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.grey.withValues(alpha: 0.3)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.grey.withValues(alpha: 0.3)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFF4CA1AF), width: 2),
      ),
      filled: true,
      fillColor: const Color(0xFFF9FAFB),
      floatingLabelBehavior: FloatingLabelBehavior.always,
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
    );
  }

  Widget _buildNameField() {
    return TextFormField(
      controller: _nameController,
      decoration: _buildInputDecoration('Customer Name *', hint: 'e.g. John Doe', prefixIcon: FontAwesomeIcons.user),
      validator: (value) => value!.isEmpty ? 'Required' : null,
    );
  }

  Widget _buildItemDropdown() {
    return DropdownButtonFormField<String>(
      value: _itemSold,
      decoration: _buildInputDecoration('Product Type *', prefixIcon: FontAwesomeIcons.box),
      items: _items.map((String value) {
        return DropdownMenuItem<String>(
          value: value,
          child: Text(value),
        );
      }).toList(),
      onChanged: (newValue) => setState(() => _itemSold = newValue!),
    );
  }

  Widget _buildAddressField() {
    return TextFormField(
      controller: _addressController,
      decoration: _buildInputDecoration('Full Address *', hint: 'Flat/House No, Street, City...', prefixIcon: FontAwesomeIcons.mapLocationDot),
      maxLines: 3,
      validator: (value) => value!.isEmpty ? 'Required' : null,
    );
  }

  Widget _buildDatePicker(TextEditingController controller, String label) {
    return TextFormField(
      controller: controller,
      readOnly: true,
      onTap: () => _selectDate(controller),
      decoration: _buildInputDecoration(label, suffixIcon: FontAwesomeIcons.calendar),
      validator: (value) => controller.text.isEmpty ? 'Required' : null,
    );
  }

  Widget _buildHistoryField(TextEditingController controller, String label, IconData icon) {
    return TextFormField(
      controller: controller,
      decoration: _buildInputDecoration(label, prefixIcon: icon),
      maxLines: 2,
    );
  }
}
