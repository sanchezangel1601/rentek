import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../core/validators.dart';
import '../models/rental.dart';
import '../services/permission_service.dart';
import '../viewmodels/catalog_vm.dart';
import '../viewmodels/rental_vm.dart';
import '../widgets/common.dart';

/// Solicitudes de renta almacenadas en Firestore.
class RentalsView extends StatelessWidget {
  const RentalsView({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<RentalVM>();
    return DefaultTabController(
      length: 2,
      child: Column(children: [
        TabBar(
          labelColor: AppColors.navy,
          indicatorColor: AppColors.amber,
          tabs: [
            Tab(text: 'Activas (${vm.active.length})'),
            Tab(text: 'Historial (${vm.history.length})')
          ],
        ),
        if (vm.error != null)
          Padding(
            padding: const EdgeInsets.all(8),
            child: Text(
              'No se pudieron sincronizar tus rentas: ${vm.error}',
              style: const TextStyle(color: AppColors.error),
            ),
          ),
        Expanded(
          child: TabBarView(children: [
            _list(context, vm.active,
                'No tienes rentas activas.\nReserva una desde Inicio o Cotizador.'),
            _list(context, vm.history, 'Aún no tienes rentas finalizadas.'),
          ]),
        ),
      ]),
    );
  }

  Widget _list(BuildContext context, List<Rental> items, String empty) =>
      items.isEmpty
          ? _EmptyRentals(
              message: empty,
              canPreview: empty.startsWith('No tienes'),
            )
          : ListView(padding: const EdgeInsets.all(16), children: [
              for (final r in items) _RentalCard(r),
            ]);
}

class _EmptyRentals extends StatelessWidget {
  final String message;
  final bool canPreview;
  const _EmptyRentals({required this.message, required this.canPreview});

  @override
  Widget build(BuildContext context) => Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.construction,
                size: 48, color: AppColors.amberDark),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            if (canPreview) ...[
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => context.go('/quote'),
                child: const Text('Ir al catálogo y crear una reserva'),
              ),
            ],
          ]),
        ),
      );
}

class _RentalCard extends StatelessWidget {
  final Rental r;
  const _RentalCard(this.r);

  static const _steps = ['Solicitud', 'En tránsito', 'Llegada', 'Check-in'];

  Future<void> _myLocation(BuildContext context) async {
    final ok = await context.read<PermissionService>().location();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(ok
            ? 'Permiso concedido. La app aún no recibe el GPS de la maquinaria.'
            : 'Permiso de ubicación denegado')));
  }

  @override
  Widget build(BuildContext context) {
    final m = context.watch<CatalogVM>().machineForId(r.machineId);
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: AppCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Text(r.id, style: heading(16)),
            const Spacer(),
            Tag(
                r.completed
                    ? 'Check-in local registrado'
                    : 'Seguimiento de demostración',
                color: r.completed ? AppColors.green : AppColors.amberDark),
          ]),
          Text(m.name, style: const TextStyle(color: AppColors.muted)),
          const SizedBox(height: 8),
          const Tag('Ruta ilustrativa · sin GPS de maquinaria',
              color: AppColors.amberDark),
          const SizedBox(height: 12),
          if (!r.completed)
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: SizedBox(
                  height: 150,
                  width: double.infinity,
                  child: CustomPaint(painter: _RoutePainter())),
            ),
          const SizedBox(height: 12),
          Row(children: [
            for (var i = 0; i < 4; i++)
              Expanded(
                  child: Column(children: [
                CircleAvatar(
                  radius: 13,
                  backgroundColor:
                      i + 1 <= r.step ? AppColors.amber : AppColors.outline,
                  child: i + 1 < r.step || r.completed
                      ? const Icon(Icons.check, size: 15, color: AppColors.navy)
                      : Text('${i + 1}',
                          style: const TextStyle(
                              fontSize: 11, color: AppColors.navy)),
                ),
                const SizedBox(height: 4),
                Text(_steps[i], style: const TextStyle(fontSize: 10)),
              ])),
          ]),
          const SizedBox(height: 8),
          Text('Obra: ${r.address} • ${mxn(r.total)}',
              style: const TextStyle(fontSize: 12)),
          const SizedBox(height: 12),
          if (!r.completed) ...[
            OutlinedButton.icon(
                onPressed: () => _myLocation(context),
                icon: const Icon(Icons.my_location),
                label: const Text('Comprobar permiso de ubicación')),
            const SizedBox(height: 8),
            AppButton('Validar estado de entrega (Check-in)',
                icon: Icons.add_a_photo,
                onPressed: () => context.push('/checkin/${r.id}')),
          ],
        ]),
      ),
    );
  }
}

/// Mapa simulado de la ruta Patio → Obra (sin API key de Google Maps).
class _RoutePainter extends CustomPainter {
  @override
  void paint(Canvas c, Size s) {
    c.drawRect(Offset.zero & s, Paint()..color = const Color(0xFFE6E8EA));
    final grid = Paint()
      ..color = Colors.white
      ..strokeWidth = 2;
    for (var x = 0.0; x < s.width; x += 40) {
      c.drawLine(Offset(x, 0), Offset(x, s.height), grid);
    }
    for (var y = 0.0; y < s.height; y += 40) {
      c.drawLine(Offset(0, y), Offset(s.width, y), grid);
    }
    final p = Path()
      ..moveTo(30, s.height - 30)
      ..cubicTo(s.width * .3, s.height * .2, s.width * .6, s.height * .9,
          s.width - 30, 30);
    c.drawPath(
        p,
        Paint()
          ..color = AppColors.amber
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5);
    c.drawCircle(Offset(30, s.height - 30), 8, Paint()..color = AppColors.navy);
    c.drawCircle(Offset(s.width - 30, 30), 8, Paint()..color = AppColors.error);
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}
