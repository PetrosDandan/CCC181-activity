class QueueTicket {
  const QueueTicket({
    required this.id,
    required this.status,
    required this.serviceId,
    required this.serviceName,
    required this.priority,
    required this.pickup,
    required this.position,
    required this.inLine,
    required this.createdAt,
  });

  final int id;
  final String status;
  final int serviceId;
  final String serviceName;
  final bool priority;
  final String pickup;
  final int? position;
  final int? inLine;
  final DateTime createdAt;

  bool get isWaiting => status == 'waiting';

  factory QueueTicket.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final status = json['status'];
    final serviceId = json['service_id'];
    final serviceName = json['service'];
    final priority = json['priority'];
    final pickup = json['pickup'];
    final position = json['position'];
    final inLine = json['in_line'];
    final createdAt = json['created_at'];

    if (id is! int ||
        status is! String ||
        serviceId is! int ||
        serviceName is! String ||
        priority is! bool ||
        pickup is! String ||
        (position != null && position is! int) ||
        (inLine != null && inLine is! int) ||
        createdAt is! String) {
      throw const FormatException('Invalid ticket response.');
    }

    final parsedCreatedAt = DateTime.tryParse(createdAt);
    if (parsedCreatedAt == null) {
      throw const FormatException('Invalid ticket creation date.');
    }

    return QueueTicket(
      id: id,
      status: status,
      serviceId: serviceId,
      serviceName: serviceName,
      priority: priority,
      pickup: pickup,
      position: position as int?,
      inLine: inLine as int?,
      createdAt: parsedCreatedAt,
    );
  }
}
