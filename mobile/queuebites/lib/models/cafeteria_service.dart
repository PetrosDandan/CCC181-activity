class CafeteriaService {
  const CafeteriaService({
    required this.id,
    required this.name,
    required this.averageMinutes,
  });

  final int id;
  final String name;
  final int averageMinutes;

  factory CafeteriaService.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final name = json['name'];
    final averageMinutes = json['avg_minutes'];
    if (id is! int || name is! String || averageMinutes is! int) {
      throw const FormatException('Invalid service response.');
    }

    return CafeteriaService(id: id, name: name, averageMinutes: averageMinutes);
  }
}
