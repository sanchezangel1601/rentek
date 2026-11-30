import 'dart:io';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../services/permission_service.dart';
import '../viewmodels/catalog_vm.dart';
import '../viewmodels/rental_vm.dart';
import '../widgets/common.dart';

/// Acta de entrega: 4 fotos obligatorias con la cámara (permiso en runtime).
class CheckInView extends StatefulWidget {
  final String rentalId;
  const CheckInView({super.key, required this.rentalId});
  @override
  State<CheckInView> createState() => _CheckInViewState();
}

class _CheckInViewState extends State<CheckInView> {
  static const _titles = [
    '1. Horómetro digital',
    '2. Nivel de diésel',
    '3. Carrocería y cucharón',
    '4. Llantas e hidráulico'
  ];
  final List<String?> _photos = List.filled(4, null);
  final List<bool> _signatures = List.filled(2, false);
  XFile? _video;

  int get _done => _photos.where((p) => p != null).length;

  Future<void> _recordVideo() async {
    final ok = await context.read<PermissionService>().camera();
    if (!mounted) return;
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Necesitas permitir la cámara para grabar el video')));
      return;
    }
    final video = await ImagePicker().pickVideo(
      source: ImageSource.camera,
      maxDuration: const Duration(seconds: 30),
    );
    if (video != null && mounted) setState(() => _video = video);
  }

  Future<void> _take(int i) async {
    final ok = await context.read<PermissionService>().camera();
    if (!mounted) return;
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Necesitas permitir la cámara para el check-in')));
      return;
    }
    final x = await ImagePicker()
        .pickImage(source: ImageSource.camera, imageQuality: 70);
    if (x != null) setState(() => _photos[i] = x.path);
  }

  Future<void> _finish() async {
    try {
      await context.read<RentalVM>().completeCheckIn(widget.rentalId);
    } on RentalException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error.message)));
      return;
    }
    if (!mounted) return;
    context.go('/rentals');
  }

  @override
  Widget build(BuildContext context) {
    final rental = context.watch<RentalVM>().byId(widget.rentalId);
    final machine = context.watch<CatalogVM>().machineForId(rental.machineId);
    final canFinish = _done == 4 && _signatures.every((signed) => signed);
    return Scaffold(
      appBar: AppBar(title: const Text('Check-in de entrega')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        AppCard(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text('Folio ${rental.id}', style: heading(16))),
            const Tag('Inspección en sitio', color: AppColors.green),
          ]),
          const SizedBox(height: 4),
          Text(machine.name,
              style: const TextStyle(fontWeight: FontWeight.w600)),
          Text('Acta fotográfica · ${rental.address}',
              style: const TextStyle(fontSize: 12, color: AppColors.muted)),
          const Text(
            'Las fotos y firmas solo están en este dispositivo; no se suben a Firebase.',
            style: TextStyle(fontSize: 12, color: AppColors.muted),
          ),
        ])),
        const SizedBox(height: 14),
        Row(children: [
          const Icon(Icons.verified_user, color: AppColors.green),
          const SizedBox(width: 8),
          Expanded(
              child: Text('Garantía Rentek: $_done/4 fotos',
                  style: const TextStyle(fontWeight: FontWeight.w700))),
          Text('Firma ${_signatures.where((s) => s).length}/2',
              style: const TextStyle(fontSize: 12, color: AppColors.muted)),
        ]),
        const SizedBox(height: 8),
        LinearProgressIndicator(
            value: _done / 4, color: AppColors.amber, minHeight: 6),
        const SizedBox(height: 16),
        Text('Inspección digital de caución', style: heading(18)),
        const Text('Documenta las 4 tomas para activar tu cobertura de seguro.',
            style: TextStyle(color: AppColors.muted)),
        const SizedBox(height: 8),
        const Text('Cuadrícula de evidencia (4 tomas) · obligatoria',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
        const SizedBox(height: 14),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 1,
          children: [
            for (var i = 0; i < 4; i++)
              GestureDetector(
                onTap: () => _take(i),
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                        color: _photos[i] != null
                            ? AppColors.green
                            : AppColors.outline,
                        width: 2),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: _photos[i] != null
                      ? Image.file(File(_photos[i]!), fit: BoxFit.cover)
                      : Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                              const Icon(Icons.photo_camera,
                                  size: 32, color: AppColors.navy),
                              const SizedBox(height: 6),
                              Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 8),
                                child: Text(_titles[i],
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600)),
                              ),
                            ]),
                ),
              ),
          ],
        ),
        const SizedBox(height: 14),
        AppCard(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Video de entrega · opcional', style: heading(15)),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _recordVideo,
            icon: const Icon(Icons.videocam),
            label: Text(_video == null
                ? 'Grabar video (máx. 30 s)'
                : 'Volver a grabar video'),
          ),
          if (_video != null)
            Text(
              'Video guardado: ${_video!.path.split(Platform.pathSeparator).last}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11, color: AppColors.muted),
            ),
        ])),
        const SizedBox(height: 14),
        AppCard(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Firmas digitales de conformidad', style: heading(15)),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(
                child: _SignaturePad(
              label: 'Firma del cliente',
              onSigned: (value) => setState(() => _signatures[0] = value),
            )),
            const SizedBox(width: 10),
            Expanded(
                child: _SignaturePad(
              label: 'Firma del operador',
              onSigned: (value) => setState(() => _signatures[1] = value),
            )),
          ]),
        ])),
        const SizedBox(height: 14),
        Text(
          canFinish
              ? 'Evidencias y firmas completas. Puedes finalizar el check-in.'
              : 'Completa las 4 fotos y ambas firmas para finalizar.',
          style: const TextStyle(fontSize: 12, color: AppColors.muted),
        ),
        const SizedBox(height: 20),
        AppButton('Finalizar check-in y liberar máquina',
            icon: Icons.check_circle, onPressed: canFinish ? _finish : null),
        TextButton.icon(
          onPressed: () => context.pop(),
          icon: const Icon(Icons.arrow_back),
          label: const Text('Volver a Mis Rentas'),
        ),
      ]),
    );
  }
}

class _SignaturePad extends StatefulWidget {
  final String label;
  final ValueChanged<bool> onSigned;
  const _SignaturePad({required this.label, required this.onSigned});

  @override
  State<_SignaturePad> createState() => _SignaturePadState();
}

class _SignaturePadState extends State<_SignaturePad> {
  final List<Offset?> _points = [];

  @override
  Widget build(BuildContext context) => Column(children: [
        Text(widget.label,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
        const SizedBox(height: 5),
        GestureDetector(
          onPanStart: (details) =>
              setState(() => _points.add(details.localPosition)),
          onPanUpdate: (details) =>
              setState(() => _points.add(details.localPosition)),
          onPanEnd: (_) {
            widget.onSigned(_points.whereType<Offset>().length > 2);
            setState(() => _points.add(null));
          },
          child: Container(
            height: 82,
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: AppColors.outline),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Stack(children: [
              Positioned.fill(
                  child: CustomPaint(painter: _SignaturePainter(_points))),
              if (_points.isEmpty)
                const Center(
                    child: Text('Firma aquí',
                        style:
                            TextStyle(fontSize: 11, color: AppColors.muted))),
              Positioned(
                right: 2,
                top: 0,
                child: IconButton(
                  visualDensity: VisualDensity.compact,
                  iconSize: 16,
                  tooltip: 'Borrar firma',
                  onPressed: () {
                    setState(_points.clear);
                    widget.onSigned(false);
                  },
                  icon: const Icon(Icons.refresh),
                ),
              ),
            ]),
          ),
        ),
      ]);
}

class _SignaturePainter extends CustomPainter {
  final List<Offset?> points;
  const _SignaturePainter(this.points);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.navy
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < points.length - 1; i++) {
      final start = points[i];
      final end = points[i + 1];
      if (start != null && end != null) canvas.drawLine(start, end, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _SignaturePainter oldDelegate) =>
      oldDelegate.points != points;
}
