import 'dart:convert';

/// Represents the customer placing the service request.
class Customer {
  final String name;
  final String phone;
  final String address;
  final String email;

  const Customer({
    required this.name,
    required this.phone,
    required this.address,
    this.email = '',
  });

  Map<String, dynamic> toJson() => {
        'name': name,
        'phone': phone,
        'address': address,
        'email': email,
      };

  factory Customer.fromJson(Map<String, dynamic> json) => Customer(
        name: json['name'] as String? ?? '',
        phone: json['phone'] as String? ?? '',
        address: json['address'] as String? ?? '',
        email: json['email'] as String? ?? '',
      );
}

/// Each chargeable item in a bill.
class BillItem {
  final String description;
  final int quantity;
  final double rate;

  const BillItem({
    required this.description,
    required this.quantity,
    required this.rate,
  });

  double get total => quantity * rate;

  Map<String, dynamic> toJson() => {
        'description': description,
        'quantity': quantity,
        'rate': rate,
      };

  factory BillItem.fromJson(Map<String, dynamic> json) => BillItem(
        description: json['description'] as String? ?? '',
        quantity: json['quantity'] as int? ?? 0,
        rate: (json['rate'] as num?)?.toDouble() ?? 0,
      );
}

/// Complete bill for a customer including device info and charges.
class Bill {
  final String id;
  final Customer customer;
  final String deviceType;
  final String notes;
  final List<BillItem> items;
  final DateTime createdAt;

  const Bill({
    required this.id,
    required this.customer,
    required this.deviceType,
    required this.notes,
    required this.items,
    required this.createdAt,
  });

  double get total =>
      items.fold<double>(0, (sum, item) => sum + item.total).toDouble();

  Map<String, dynamic> toJson() => {
        'id': id,
        'customer': customer.toJson(),
        'deviceType': deviceType,
        'notes': notes,
        'items': items.map((e) => e.toJson()).toList(),
        'createdAt': createdAt.toIso8601String(),
      };

  String toStorageString() => jsonEncode(toJson());

  factory Bill.fromJson(Map<String, dynamic> json) => Bill(
        id: json['id'] as String? ?? '',
        customer: Customer.fromJson(
            (json['customer'] as Map<String, dynamic>?) ?? <String, dynamic>{}),
        deviceType: json['deviceType'] as String? ?? '',
        notes: json['notes'] as String? ?? '',
        items: (json['items'] as List<dynamic>? ?? [])
            .map((e) => BillItem.fromJson(e as Map<String, dynamic>))
            .toList(),
        createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
            DateTime.now(),
      );

  static Bill fromStorageString(String value) =>
      Bill.fromJson(jsonDecode(value) as Map<String, dynamic>);
}
