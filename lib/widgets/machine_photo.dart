import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme.dart';
import '../models/machine.dart';
import '../viewmodels/catalog_vm.dart';
import 'common.dart';

class MachinePhoto extends StatelessWidget {
  final Machine machine;
  final BoxFit fit;
  final bool showCredit;

  const MachinePhoto({
    super.key,
    required this.machine,
    this.fit = BoxFit.cover,
    this.showCredit = false,
  });

  @override
  Widget build(BuildContext context) {
    final image = context.watch<CatalogVM>().imageForMachine(machine.id);
    if (image == null) {
      return _fallback();
    }

    return Stack(fit: StackFit.expand, children: [
      Image.network(
        image.imageUrl,
        fit: fit,
        loadingBuilder: (context, child, progress) {
          if (progress == null) return child;
          return Container(
            color: AppColors.bg,
            alignment: Alignment.center,
            child: const SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          );
        },
        errorBuilder: (_, __, ___) => _fallback(),
      ),
      if (showCredit)
        Positioned(
          left: 8,
          right: 8,
          bottom: 8,
          child: Align(
            alignment: Alignment.bottomLeft,
            child: Tag(
              'Foto: ${image.user} · Pixabay',
              color: AppColors.navy,
            ),
          ),
        ),
    ]);
  }

  Widget _fallback() => ColoredBox(
        color: AppColors.navy,
        child: Center(
          child: Icon(machine.icon, color: AppColors.amber, size: 44),
        ),
      );
}
