/// step: 1 Patio · 2 En tránsito · 3 Llegada · 4 Check-in digital
class Rental {
  final String id, machineId, address;
  final bool withOperator;
  final int days, total;
  int step;
  Rental({
    required this.id,
    required this.machineId,
    required this.address,
    required this.withOperator,
    required this.days,
    required this.total,
    this.step = 1,
  });

  bool get completed => step >= 4;

  Map<String, dynamic> toJson() => {
        'id': id,
        'machineId': machineId,
        'address': address,
        'withOperator': withOperator,
        'days': days,
        'total': total,
        'step': step,
      };

  factory Rental.fromJson(Map<String, dynamic> j) => Rental(
        id: j['id'],
        machineId: j['machineId'],
        address: j['address'],
        withOperator: j['withOperator'],
        days: j['days'],
        total: j['total'],
        step: j['step'],
      );
}
