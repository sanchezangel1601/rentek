import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:rentek/core/validators.dart';
import 'package:rentek/models/machine.dart';
import 'package:rentek/services/auth_service.dart';
import 'package:rentek/services/machine_api_service.dart';
import 'package:rentek/services/machine_catalog_repository.dart';
import 'package:rentek/services/pixabay_service.dart';
import 'package:rentek/services/storage_service.dart';
import 'package:rentek/viewmodels/auth_vm.dart';
import 'package:rentek/viewmodels/catalog_vm.dart';
import 'package:rentek/views/login_view.dart';
import 'package:rentek/widgets/excavator_loader.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('Pruebas unitarias', () {
    test('Pixabay busca maquinaria y conserva resultados por 24 horas',
        () async {
      SharedPreferences.setMockInitialValues({});
      final storage = StorageService(await SharedPreferences.getInstance());
      var requests = 0;
      final client = MockClient((request) async {
        requests++;
        expect(request.url.host, 'pixabay.com');
        expect(request.url.path, '/api/');
        expect(request.url.queryParameters['q'], 'heavy machinery');
        return http.Response(
          jsonEncode({
            'hits': [
              {
                'id': 42,
                'previewURL': 'https://pixabay.com/preview.jpg',
                'webformatURL': 'https://pixabay.com/image.jpg',
                'pageURL': 'https://pixabay.com/photos/heavy-machinery-42/',
                'user': 'RentekTest',
              }
            ]
          }),
          200,
        );
      });
      final service = PixabayService(
        storage: storage,
        client: client,
        apiKey: 'test-key',
      );

      final first = await service.searchHeavyMachinery();
      final second = await service.searchHeavyMachinery();

      expect(first.images.single.id, 42);
      expect(first.images.single.user, 'RentekTest');
      expect(first.fromCache, isFalse);
      expect(second.fromCache, isTrue);
      expect(requests, 1);
      client.close();
    });

    test('precio total con operador', () {
      final m = machineById('cat416');
      expect(m.totalFor(2, true), (3850 + 1150) * 2);
      expect(m.totalFor(1, false), 3850);
    });

    test('filtro del catálogo por marca', () {
      final vm = CatalogVM()..setBrand('Bobcat');
      expect(vm.filtered.every((m) => m.brand == 'Bobcat'), isTrue);
      vm.setQuery('zzz');
      expect(vm.filtered, isEmpty);
    });

    test('el catálogo remoto se cachea y queda disponible sin conexión',
        () async {
      SharedPreferences.setMockInitialValues({});
      final storage = StorageService(await SharedPreferences.getInstance());
      final payload = jsonEncode([
        {
          'id': '30000000-0000-4000-8000-000000000002',
          'code': 'RET-416',
          'brand': 'Caterpillar',
          'model': '416F2',
          'name': 'Retroexcavadora 416F2',
          'category': 'Retroexcavadora',
          'specifications': {'operatingWeightTons': 8.5},
          'rates': [
            {'period': 'day', 'amount': '4200.00'}
          ],
        }
      ]);
      final onlineClient = MockClient((request) async {
        expect(request.url.path, '/api/machines');
        return http.Response(payload, 200);
      });
      final onlineRepository = MachineCatalogRepository(
        api: MachineApiService(
          baseUrl: 'https://rentek.test/api/',
          client: onlineClient,
        ),
        storage: storage,
      );

      final online = await onlineRepository.load();
      expect(online.source, CatalogSource.server);
      expect(online.machines.single.id, '30000000-0000-4000-8000-000000000002');
      expect(online.machines.single.brand, 'CAT');
      expect(online.machines.single.pricePerDay, 4200);
      expect(online.machines.single.operatorFee, 1500);
      expect(online.machines.single.specs, ['8.5 ton']);
      onlineClient.close();

      final offlineClient = MockClient((_) async {
        throw http.ClientException('offline');
      });
      final offlineRepository = MachineCatalogRepository(
        api: MachineApiService(
          baseUrl: 'https://rentek.test/api',
          client: offlineClient,
        ),
        storage: storage,
      );
      final offline = await offlineRepository.load();

      expect(offline.source, CatalogSource.cache);
      expect(offline.warning, isNotNull);
      expect(offline.machines.single.name, 'Retroexcavadora 416F2');
      offlineClient.close();
    });

    test('el error del API se expone cuando no hay caché', () async {
      SharedPreferences.setMockInitialValues({});
      final storage = StorageService(await SharedPreferences.getInstance());
      final client = MockClient((_) async => http.Response('Error', 503));
      final vm = CatalogVM(
        machineRepository: MachineCatalogRepository(
          api: MachineApiService(
            baseUrl: 'https://rentek.test/api',
            client: client,
          ),
          storage: storage,
        ),
      );

      await vm.loadMachines();

      expect(vm.catalogError, contains('HTTP 503'));
      expect(vm.catalogSource, CatalogSource.demo);
      expect(vm.filtered, kMachines);
      client.close();
    });

    test('validadores', () {
      expect(Validators.email('a@b.com'), isNull);
      expect(Validators.email('malo'), isNotNull);
      expect(Validators.password('abc'), isNotNull);
      expect(Validators.password('abcdefg1'), isNull);
    });

    test('registro y login (contraseña con hash)', () async {
      SharedPreferences.setMockInitialValues({});
      final s = StorageService(await SharedPreferences.getInstance());
      final svc = MockAuthService(s);
      await svc.register('Ana', 'ana@mail.com', 'secreto123');
      expect(s.getString('users')!.contains('secreto123'), isFalse);
      await svc.logout();
      expect(() => svc.login('ana@mail.com', 'incorrecta1'),
          throwsA(isA<AuthException>()));
      await svc.login('ana@mail.com', 'secreto123');
      expect(svc.currentUser, 'ana@mail.com');
    });
  });

  group('Prueba de widget', () {
    testWidgets('el loader de excavadora muestra su mensaje', (t) async {
      await t.pumpWidget(
        const MaterialApp(
            home: ExcavatorLoader(message: 'Iniciando sesión...')),
      );
      await t.pump();

      expect(find.text('Iniciando sesión...'), findsOneWidget);

      await t.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('Login muestra errores si el formulario está vacío', (t) async {
      SharedPreferences.setMockInitialValues({});
      final s = StorageService(await SharedPreferences.getInstance());
      await t.pumpWidget(ChangeNotifierProvider(
        create: (_) => AuthVM(MockAuthService(s)),
        child: const MaterialApp(home: LoginView()),
      ));
      await t.tap(find.text('Iniciar sesión'));
      await t.pump();
      expect(find.text('Correo inválido'), findsOneWidget);
    });
  });
}
