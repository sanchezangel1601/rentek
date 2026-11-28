import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../core/validators.dart';
import '../services/machine_catalog_repository.dart';
import '../viewmodels/catalog_vm.dart';
import '../widgets/common.dart';
import '../widgets/machine_photo.dart';

/// Modo Experto / Cotizador: búsqueda y filtros por marca.
class CatalogView extends StatefulWidget {
  const CatalogView({super.key});

  @override
  State<CatalogView> createState() => _CatalogViewState();
}

class _CatalogViewState extends State<CatalogView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<CatalogVM>().loadMachines();
        context.read<CatalogVM>().loadImages();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<CatalogVM>();
    final items = vm.filtered;
    return ListView(padding: const EdgeInsets.all(16), children: [
      TextField(
        onChanged: vm.setQuery,
        decoration: const InputDecoration(
            hintText: 'Buscar modelo o marca', prefixIcon: Icon(Icons.search)),
      ),
      const SizedBox(height: 10),
      SizedBox(
        height: 40,
        child: ListView(scrollDirection: Axis.horizontal, children: [
          for (final b in vm.brands)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(b),
                selected: vm.brand == b,
                selectedColor: AppColors.amber,
                onSelected: (_) => vm.setBrand(b),
              ),
            ),
        ]),
      ),
      const SizedBox(height: 10),
      const Tag('Patio Mérida: unidades inspeccionadas • Entrega <4h',
          color: AppColors.green),
      if (vm.machinesLoading)
        const Padding(
          padding: EdgeInsets.only(top: 10),
          child: LinearProgressIndicator(minHeight: 2),
        ),
      if (vm.catalogSource == CatalogSource.server && vm.catalogError == null)
        const Padding(
          padding: EdgeInsets.only(top: 8),
          child: Tag('Catálogo actualizado desde el servidor',
              color: AppColors.green),
        ),
      if (vm.catalogSource == CatalogSource.cache)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(
            'Sin conexión: mostrando el último catálogo guardado. ${vm.catalogError ?? ''}',
            style: const TextStyle(fontSize: 11, color: AppColors.muted),
          ),
        ),
      if (vm.catalogSource == CatalogSource.demo && !vm.machinesLoading)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(
            vm.catalogError == null
                ? 'Catálogo local de demostración.'
                : 'No se pudo cargar el catálogo del servidor; se muestran datos locales de demostración. ${vm.catalogError}',
            style: const TextStyle(fontSize: 11, color: AppColors.muted),
          ),
        ),
      if (vm.canRetryCatalog)
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () => vm.loadMachines(retry: true),
            icon: const Icon(Icons.refresh),
            label: const Text('Actualizar catálogo'),
          ),
        ),
      if (vm.imagesLoading)
        const Padding(
          padding: EdgeInsets.only(top: 10),
          child: LinearProgressIndicator(minHeight: 2),
        ),
      if (vm.imagesError != null)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Row(children: [
            Expanded(
              child: Text(
                vm.imagesError!,
                style: const TextStyle(fontSize: 11, color: AppColors.muted),
              ),
            ),
            TextButton(
              onPressed:
                  vm.imagesLoading ? null : () => vm.loadImages(retry: true),
              child: const Text('Reintentar'),
            ),
          ]),
        ),
      if (vm.images.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(
            'Fotos de Pixabay · ${vm.images.length} resultados',
            style: const TextStyle(fontSize: 11, color: AppColors.muted),
          ),
        ),
      const SizedBox(height: 12),
      if (items.isEmpty)
        const Padding(
          padding: EdgeInsets.all(32),
          child: Column(children: [
            Icon(Icons.search_off, size: 48, color: AppColors.muted),
            Text('Sin resultados en Patio Mérida',
                style: TextStyle(fontWeight: FontWeight.w700)),
            Text('Intenta con otro modelo, marca o limpia los filtros.',
                textAlign: TextAlign.center),
          ]),
        ),
      for (final m in items)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: InkWell(
            onTap: () => context.push('/machine/${m.id}'),
            borderRadius: BorderRadius.circular(12),
            child: AppCard(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: SizedBox(
                          width: 72,
                          height: 72,
                          child: MachinePhoto(machine: m),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                            const Tag('Inspeccionado'),
                            const SizedBox(height: 4),
                            Text('${m.category} • ${m.brand}',
                                style: const TextStyle(
                                    fontSize: 11, color: AppColors.muted)),
                            Text(m.name, style: heading(16)),
                          ])),
                    ]),
                    const SizedBox(height: 10),
                    Row(children: [
                      for (final s in m.specs) ...[
                        Tag(s, color: AppColors.navy),
                        const SizedBox(width: 6)
                      ],
                    ]),
                    const SizedBox(height: 12),
                    Row(children: [
                      Expanded(
                          child: Text('Desde ${mxn(m.pricePerDay)}/día',
                              style: heading(16))),
                      FilledButton(
                          onPressed: () => context.push('/machine/${m.id}'),
                          child: const Text('Ver equipo')),
                    ]),
                  ]),
            ),
          ),
        ),
    ]);
  }
}
