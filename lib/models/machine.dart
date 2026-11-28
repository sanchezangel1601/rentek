import 'package:flutter/material.dart';

class Machine {
  final String id, name, brand, category;
  final int pricePerDay, operatorFee;
  final List<String> specs;
  final IconData icon;
  const Machine(this.id, this.name, this.brand, this.category, this.pricePerDay,
      this.operatorFee, this.specs, this.icon);

  int totalFor(int days, bool withOperator) =>
      (pricePerDay + (withOperator ? operatorFee : 0)) * days;
}

const kMachines = <Machine>[
  Machine('cat416', 'Retroexcavadora CAT 416F', 'CAT', 'Excavación y Carga',
      3850, 1150, ['87 HP', '7.9 ton'], Icons.agriculture),
  Machine('e35', 'Miniexcavadora Bobcat E35', 'Bobcat', 'Excavación Compacta',
      2850, 950, ['33 HP', '3.5 ton'], Icons.construction),
  Machine('s70', 'Minicargador Bobcat S70', 'Bobcat', 'Nivelación',
      2350, 950, ['70 HP', '2.4 ton'], Icons.landscape),
  Machine('gs1930', 'Plataforma Tijera Genie GS-1930', 'Genie', 'Elevación',
      1450, 800, ['7.6 m altura'], Icons.height),
];

Machine machineById(String id) => kMachines.firstWhere((m) => m.id == id);

class JobTask {
  final String id, title, subtitle, machineId, reason;
  final IconData icon;
  const JobTask(this.id, this.title, this.subtitle, this.icon, this.machineId,
      this.reason);
}

const kTasks = <JobTask>[
  JobTask('zanja', 'Excavar zanja', 'Drenaje y cimientos', Icons.straighten,
      'cat416', 'Ideal para zanjas profundas y cimentación en terreno calizo.'),
  JobTask('nivel', 'Nivelar terreno', 'Terracería y compacto', Icons.landscape,
      's70', 'Nivela y mueve material en espacios medianos.'),
  JobTask('demoler', 'Demoler concreto', 'Losa, piedra y asfalto',
      Icons.hardware, 'e35',
      'Con martillo hidráulico rompe piedra caliza y losa en espacios reducidos.'),
  JobTask('elevar', 'Elevar carga', 'Materiales en altura',
      Icons.precision_manufacturing, 'gs1930',
      'Plataforma segura para trabajos en altura hasta 7.6 m.'),
];
