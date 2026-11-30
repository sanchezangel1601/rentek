import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../core/validators.dart';
import '../models/machine.dart';
import '../viewmodels/catalog_vm.dart';
import '../viewmodels/rental_vm.dart';
import '../widgets/common.dart';
import '../widgets/machine_photo.dart';

/// Confirmar pre-reserva con desglose transparente de precio.
class BookingView extends StatefulWidget {
  final String machineId;
  const BookingView({super.key, required this.machineId});
  @override
  State<BookingView> createState() => _BookingViewState();
}

class _BookingViewState extends State<BookingView> {
  final _form = GlobalKey<FormState>();
  final _addr = TextEditingController();
  bool _operator = false;
  int _days = 1;

  @override
  void dispose() {
    _addr.dispose();
    super.dispose();
  }

  Widget _row(String a, String b, {bool bold = false}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(children: [
          Expanded(child: Text(a)),
          Text(b,
              style: TextStyle(
                  fontWeight: bold ? FontWeight.w800 : FontWeight.w500)),
        ]),
      );

  Future<void> _confirm(Machine m) async {
    if (!_form.currentState!.validate()) return;
    try {
      await context.read<RentalVM>().create(
          machine: m,
          withOperator: _operator,
          days: _days,
          address: _addr.text.trim());
    } on RentalException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error.message)));
      return;
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text(
            'Solicitud guardada. Un asesor confirmará tu disponibilidad.')));
    context.go('/rentals');
  }

  @override
  Widget build(BuildContext context) {
    final m = context.watch<CatalogVM>().machineForId(widget.machineId);
    return Scaffold(
      appBar: AppBar(title: const Text('Confirmar Reserva')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _form,
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            AppCard(
                child: Row(children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: SizedBox(
                  width: 88,
                  height: 88,
                  child: MachinePhoto(machine: m),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    const Tag('Equipo del catálogo'),
                    Text(m.name, style: heading(17)),
                    Text(m.specs.join(' • '),
                        style: const TextStyle(color: AppColors.muted)),
                    const SizedBox(height: 4),
                    const Text('Disponibilidad sujeta a confirmación',
                        style: TextStyle(fontSize: 12)),
                  ])),
            ])),
            const SizedBox(height: 16),
            const Row(children: [
              Icon(Icons.location_on, color: AppColors.amberDark, size: 18),
              SizedBox(width: 4),
              Expanded(
                  child: Text(
                'Zona de entrega: Mérida, Yucatán (<4 h)',
                style: TextStyle(fontWeight: FontWeight.w600),
              )),
              Tag('Por confirmar', color: AppColors.amberDark),
            ]),
            const SizedBox(height: 8),
            Container(
              height: 132,
              decoration: BoxDecoration(
                color: const Color(0xFFE7EEF0),
                borderRadius: BorderRadius.circular(12),
              ),
              clipBehavior: Clip.antiAlias,
              child: Stack(fit: StackFit.expand, children: [
                CustomPaint(painter: _BookingMapPainter()),
                const Positioned(
                  left: 10,
                  bottom: 10,
                  child: Tag('Mapa de referencia · sin GPS en vivo',
                      color: AppColors.navy),
                ),
                const Positioned(
                  right: 16,
                  top: 24,
                  child:
                      Icon(Icons.location_on, color: AppColors.error, size: 30),
                ),
              ]),
            ),
            const SizedBox(height: 12),
            const SizedBox(height: 8),
            AppField(
                controller: _addr,
                label: 'Dirección de obra',
                icon: Icons.location_on,
                validator: (v) =>
                    Validators.required(v, 'Indica la dirección de la obra')),
            Row(children: [
              const Expanded(
                  child: Text('Días de renta',
                      style: TextStyle(fontWeight: FontWeight.w600))),
              IconButton(
                  onPressed: _days > 1 ? () => setState(() => _days--) : null,
                  icon: const Icon(Icons.remove_circle_outline)),
              Text('$_days', style: heading(18)),
              IconButton(
                  onPressed: _days < 30 ? () => setState(() => _days++) : null,
                  icon: const Icon(Icons.add_circle_outline)),
            ]),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: _operator,
              activeThumbColor: AppColors.amber,
              onChanged: (v) => setState(() => _operator = v),
              secondary: const Icon(Icons.engineering),
              title: const Text('Incluir operador certificado'),
              subtitle: Text('+${mxn(m.operatorFee)}/día'),
            ),
            const SizedBox(height: 8),
            AppCard(
                child: Column(children: [
              Text('Desglose de precio • Sin letras chiquitas',
                  style: heading(15)),
              const Divider(),
              _row('Renta × $_days día(s)', mxn(m.pricePerDay * _days)),
              if (_operator)
                _row('Operador certificado', mxn(m.operatorFee * _days)),
              _row('Traslado en Mérida', 'Incluido'),
              const Divider(),
              _row('Estimado (sujeto a confirmación)',
                  mxn(m.totalFor(_days, _operator)),
                  bold: true),
              const Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'No es una cotización confirmada ni un cobro.',
                  style: TextStyle(fontSize: 12, color: AppColors.muted),
                ),
              ),
            ])),
            const SizedBox(height: 16),
            AppButton('Enviar solicitud de renta',
                icon: Icons.check_circle, onPressed: () => _confirm(m)),
          ]),
        ),
      ),
    );
  }
}

class _BookingMapPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final blockPaint = Paint()..color = const Color(0xFFD8E2DF);
    final roadPaint = Paint()
      ..color = Colors.white
      ..strokeWidth = 9
      ..style = PaintingStyle.stroke;
    for (var y = 18.0; y < size.height; y += 38) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y + 10), roadPaint);
    }
    for (var x = 20.0; x < size.width; x += 58) {
      canvas.drawLine(Offset(x, 0), Offset(x + 18, size.height), roadPaint);
    }
    for (var y = 5.0; y < size.height; y += 38) {
      for (var x = 4.0; x < size.width; x += 58) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromLTWH(x, y, 24, 14), const Radius.circular(3)),
          blockPaint,
        );
      }
    }
    final route = Path()
      ..moveTo(18, size.height - 20)
      ..cubicTo(size.width * .32, size.height * .18, size.width * .58,
          size.height * .78, size.width - 22, 28);
    canvas.drawPath(
      route,
      Paint()
        ..color = AppColors.amberDark
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
    canvas.drawCircle(
        Offset(18, size.height - 20), 5, Paint()..color = AppColors.navy);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
