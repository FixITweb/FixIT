class WorkerBookingModel {
  final int id;
  final String status;
  final String serviceTitle;
  final String customerName;
  final String? customerPhone;
  final double price;
  final DateTime scheduledDate;
  final DateTime createdAt;
  final bool isScheduled;
  final String note;
  final String category;
  final double? customerLat;
  final double? customerLng;

  WorkerBookingModel({
    required this.id,
    required this.status,
    required this.serviceTitle,
    required this.customerName,
    this.customerPhone,
    required this.price,
    required this.scheduledDate,
    required this.createdAt,
    this.isScheduled = false,
    this.note = '',
    this.category = '',
    this.customerLat,
    this.customerLng,
  });

  WorkerBookingModel copyWith({String? status}) => WorkerBookingModel(
        id: id,
        status: status ?? this.status,
        serviceTitle: serviceTitle,
        customerName: customerName,
        customerPhone: customerPhone,
        price: price,
        scheduledDate: scheduledDate,
        createdAt: createdAt,
        isScheduled: isScheduled,
        note: note,
        category: category,
        customerLat: customerLat,
        customerLng: customerLng,
      );

  static DateTime? _date(dynamic v) => v == null ? null : DateTime.tryParse(v.toString())?.toLocal();

  static double? _num(dynamic v) => v == null ? null : double.tryParse(v.toString());

  factory WorkerBookingModel.fromJson(Map<String, dynamic> json) {
    return WorkerBookingModel(
      id: json['id'] as int,
      status: json['status'] as String? ?? 'pending',
      serviceTitle: json['service'] != null
          ? json['service']['title'] as String? ?? 'Unknown Service'
          : 'Unknown Service',
      customerName: json['customer'] != null
          ? json['customer']['username'] as String? ?? 'Unknown Customer'
          : 'Unknown Customer',
      customerPhone: json['customerPhone']?.toString() ??
          json['customer_phone']?.toString(),
      price: json['service'] != null
          ? (json['service']['price'] as num?)?.toDouble() ?? 0.0
          : 0.0,
      // The API sends scheduled_for (when the customer wants it) and created_at.
      scheduledDate: _date(json['scheduled_for']) ?? _date(json['created_at']) ?? DateTime.now(),
      createdAt: _date(json['created_at']) ?? DateTime.now(),
      isScheduled: json['scheduled_for'] != null,
      note: json['note']?.toString() ?? '',
      category: json['service'] is Map ? (json['service']['category']?.toString() ?? '') : '',
      customerLat: json['customer'] is Map ? _num(json['customer']['latitude']) : null,
      customerLng: json['customer'] is Map ? _num(json['customer']['longitude']) : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'status': status,
      'service': {
        'title': serviceTitle,
        'price': price,
      },
      'customer': {
        'username': customerName,
      },
      'customer_phone': customerPhone,
      'scheduled_date': scheduledDate.toIso8601String(),
      'created_at': createdAt.toIso8601String(),
    };
  }
}
