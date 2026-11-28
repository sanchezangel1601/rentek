import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../core/validators.dart';
import '../models/machine.dart';
import '../viewmodels/catalog_vm.dart';
import '../widgets/common.dart';

/// Modo Guiado + Asesor IA (recomendación por reglas).
class GuidedView extends StatelessWidget {
  const GuidedView({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<CatalogVM>();
    final rec = vm.recommended;
    return ListView(padding: const EdgeInsets.all(16), children: [
      Text('¿Qué trabajo vas a realizar hoy?', style: heading(24)),
      const SizedBox(height: 6),
      const Text('Selecciona tu tarea y nuestro asesor elegirá el equipo ideal para tu obra en Mérida.',
          style: TextStyle(color: AppColors.muted)),
      const SizedBox(height: 16),
      GridView.count(
        crossAxisCount: 2, shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 10, crossAxisSpacing: 10, childAspectRatio: 1.25,
        children: [
          for (final t in kTasks)
            GestureDetector(
              onTap: () => vm.selectTask(t.id),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: vm.taskId == t.id ? const Color(0xFFFFF3DD) : Colors.white,
                  border: Border.all(
                      color: vm.taskId == t.id ? AppColors.amber : AppColors.outline,
                      width: vm.taskId == t.id ? 2 : 1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center, children: [
                  Icon(t.icon, color: AppColors.navy, size: 28),
                  const SizedBox(height: 8),
                  Text(t.title, style: const TextStyle(fontWeight: FontWeight.w700)),
                  Text(t.subtitle, style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                ]),
              ),
            ),
        ],
      ),
      const SizedBox(height: 18),
      if (rec != null)
        AppCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Row(children: [
              Icon(Icons.auto_awesome, color: AppColors.amberDark, size: 18),
              SizedBox(width: 6),
              Text('Asesor Rentek IA', style: TextStyle(fontWeight: FontWeight.w700)),
              Spacer(),
              Tag('Recomendado', color: AppColors.amberDark),
            ]),
            const SizedBox(height: 10),
            Text(rec.name, style: heading(18)),
            const SizedBox(height: 4),
            Text(vm.task!.reason, style: const TextStyle(color: AppColors.muted)),
            const SizedBox(height: 10),
            Wrap(spacing: 8, children: [for (final s in rec.specs) Tag(s, color: AppColors.navy)]),
            const SizedBox(height: 8),
            Text('Operador certificado: +${mxn(rec.operatorFee)}/día',
                style: const TextStyle(fontSize: 12)),
            const Divider(height: 24),
            Text('Desde ${mxn(rec.pricePerDay)}/día', style: heading(18)),
            const SizedBox(height: 12),
            AppButton('Rentar ahora', icon: Icons.arrow_forward,
                onPressed: () => context.push('/machine/${rec.id}')),
          ]),
        ),
    ]);
  }
}
