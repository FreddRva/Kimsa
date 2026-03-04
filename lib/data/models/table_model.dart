class TableModel {
  final String id;
  final String tableNumber;
  final String status; // 'available', 'occupied', 'waiting_payment'
  final String? currentOrderId;
  final int capacity;

  TableModel({
    required this.id,
    required this.tableNumber,
    this.status = 'available',
    this.currentOrderId,
    this.capacity = 4,
  });

  factory TableModel.fromJson(Map<String, dynamic> json, String id) {
    return TableModel(
      id: id,
      tableNumber: json['tableNumber']?.toString() ?? '',
      status: json['status'] ?? 'available',
      currentOrderId: json['currentOrderId'],
      capacity: json['capacity'] ?? 4,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'tableNumber': tableNumber,
      'status': status,
      'currentOrderId': currentOrderId,
      'capacity': capacity,
    };
  }
}
