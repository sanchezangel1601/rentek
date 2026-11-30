import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../core/validators.dart';
import '../viewmodels/catalog_vm.dart';
import '../widgets/common.dart';
import '../widgets/machine_photo.dart';

class MachineDetailView extends StatefulWidget {
  final String machineId;
  const MachineDetailView({super.key, required this.machineId});

  @override
  State<MachineDetailView> createState() => _MachineDetailViewState();
}

class _MachineDetailViewState extends State<MachineDetailView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<CatalogVM>().loadImages();
    });
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<CatalogVM>();
    final m = vm.machineForId(widget.machineId);
    return Scaffold(
      appBar: AppBar(title: Text(m.name)),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Container(
          height: 220,
          decoration: BoxDecoration(
            color: AppColors.navy,
            borderRadius: BorderRadius.circular(16),
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF334155), AppColors.navy],
            ),
          ),
          child: Stack(alignment: Alignment.center, children: [
            Positioned.fill(child: MachinePhoto(machine: m, showCredit: true)),
            if (vm.imagesLoading && vm.images.isEmpty)
              const Positioned(
                top: 12,
                right: 12,
                child: SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            const Positioned(
              top: 12,
              left: 12,
              child: Tag('Disponibilidad por confirmar'),
            ),
            Positioned(
              right: 12,
              bottom: 12,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.bolt, size: 15, color: AppColors.green),
                  SizedBox(width: 4),
                  Text('Sujeto a confirmación',
                      style:
                          TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
                ]),
              ),
            ),
          ]),
        ),
        const SizedBox(height: 14),
        Text(m.name, style: heading(24)),
        const SizedBox(height: 4),
        Text('${m.category} • ${m.brand}',
            style: const TextStyle(color: AppColors.muted)),
        const SizedBox(height: 12),
        Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [for (final s in m.specs) Tag(s, color: AppColors.navy)]),
        const SizedBox(height: 16),
        AppCard(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Detalles del equipo', style: heading(16)),
            const SizedBox(height: 10),
            const _DetailRow(
                icon: Icons.inventory_2_outlined,
                title: 'Estado',
                value: 'Por confirmar'),
            const _DetailRow(
                icon: Icons.location_on_outlined,
                title: 'Entrega',
                value: 'Mérida, menos de 4 h'),
            const _DetailRow(
                icon: Icons.engineering_outlined,
                title: 'Operador',
                value: 'Disponible'),
            const _DetailRow(
                icon: Icons.verified_outlined,
                title: 'Garantía',
                value: 'Asistencia en obra'),
          ]),
        ),
        const SizedBox(height: 16),
        AppCard(
          child: Row(children: [
            Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  const Text('Desde', style: TextStyle(color: AppColors.muted)),
                  Text('${mxn(m.pricePerDay)}/día', style: heading(21)),
                ])),
            Text('+ operador ${mxn(m.operatorFee)}/día',
                style: const TextStyle(fontSize: 12, color: AppColors.muted)),
          ]),
        ),
        const SizedBox(height: 16),
        AppButton(
          'Ver disponibilidad y reservar',
          icon: Icons.calendar_month,
          onPressed: () => context.push('/booking/${m.id}'),
        ),
      ]),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;
  const _DetailRow(
      {required this.icon, required this.title, required this.value});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Row(children: [
          Icon(icon, size: 20, color: AppColors.amberDark),
          const SizedBox(width: 10),
          Expanded(
              child:
                  Text(title, style: const TextStyle(color: AppColors.muted))),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w700)),
        ]),
      );
}
