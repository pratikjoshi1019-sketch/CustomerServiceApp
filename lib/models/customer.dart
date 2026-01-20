
class Customer {
  final int? id;
  final String name;
  final String address;
  final String itemSold;
  final String saleDate; // ISO8601 String
  final String serviceDate; // ISO8601 String
  final String nextServiceDate; // ISO8601 String
  final String complainHistory;
  final String instrumentHistory;
  final String status;
  final String serviceNotes;
  final String customId;

  Customer({
    this.id,
    required this.name,
    required this.address,
    required this.itemSold,
    required this.saleDate,
    required this.serviceDate,
    required this.nextServiceDate,
    this.complainHistory = '',
    this.instrumentHistory = '',
    this.status = 'Pending',
    this.serviceNotes = '',
    this.customId = '',
  });

  factory Customer.fromMap(Map<String, dynamic> json) => Customer(
        id: json['id'],
        name: json['name'],
        address: json['address'],
        itemSold: json['item_sold'],
        saleDate: json['sale_date'],
        serviceDate: json['service_date'],
        nextServiceDate: json['next_service_date'],
        complainHistory: json['complain_history'] ?? '',
        instrumentHistory: json['instrument_history'] ?? '',
        status: json['status'] ?? 'Pending',
        serviceNotes: json['service_notes'] ?? '',
        customId: json['custom_id'] ?? '',
      );

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'address': address,
      'item_sold': itemSold,
      'sale_date': saleDate,
      'service_date': serviceDate,
      'next_service_date': nextServiceDate,
      'complain_history': complainHistory,
      'instrument_history': instrumentHistory,
      'status': status,
      'service_notes': serviceNotes,
      'custom_id': customId,
    };
  }
}
