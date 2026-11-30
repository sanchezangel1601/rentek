import 'dart:convert';
import 'dart:async';

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:rentek/core/validators.dart';
import 'package:rentek/models/machine.dart';
import 'package:rentek/services/auth_service.dart';
import 'package:rentek/services/machine_catalog_repository.dart';
import 'package:rentek/services/pixabay_service.dart';
import 'package:rentek/services/storage_service.dart';
import 'package:rentek/viewmodels/auth_vm.dart';
import 'package:rentek/viewmodels/catalog_vm.dart';
import 'package:rentek/viewmodels/rental_vm.dart';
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

    test('Firestore proporciona el catálogo y lo cachea localmente', () async {
      SharedPreferences.setMockInitialValues({});
      final storage = StorageService(await SharedPreferences.getInstance());
      final firestore = FakeFirebaseFirestore();
      await firestore.collection('machines').doc('machine-1').set({
        'name': 'Retroexcavadora 416F2',
        'brand': 'Caterpillar',
        'category': 'Retroexcavadora',
        'specifications': {'operatingWeightTons': 8.5},
        'rates': [
          {'period': 'day', 'amount': 4200},
        ],
      });

      final result = await MachineCatalogRepository(
        firestore: firestore,
        storage: storage,
      ).load();

      expect(result.source, CatalogSource.firestore);
      expect(result.machines.single.id, 'machine-1');
      expect(result.machines.single.brand, 'CAT');
      expect(result.machines.single.pricePerDay, 4200);
      expect(result.machines.single.specs, ['8.5 ton']);
      expect(storage.getString('machine_catalog_v1'), isNotNull);
    });

    test('el catálogo usa caché si Firestore no devuelve documentos', () async {
      SharedPreferences.setMockInitialValues({});
      final storage = StorageService(await SharedPreferences.getInstance());
      await storage.setString(
        'machine_catalog_v1',
        jsonEncode([
          {
            'id': 'machine-cached',
            'name': 'Retroexcavadora guardada',
            'brand': 'Caterpillar',
            'category': 'Retroexcavadora',
            'specifications': {'operatingWeightTons': 8.5},
            'rates': [
              {'period': 'day', 'amount': 4200},
            ],
          }
        ]),
      );

      final result = await MachineCatalogRepository(
        firestore: FakeFirebaseFirestore(),
        storage: storage,
      ).load();

      expect(result.source, CatalogSource.cache);
      expect(result.warning, isNotNull);
      expect(result.machines.single.id, 'machine-cached');
    });

    test('las rentas de Firestore se aíslan por usuario autenticado', () async {
      SharedPreferences.setMockInitialValues({});
      final storage = StorageService(await SharedPreferences.getInstance());
      final firestore = FakeFirebaseFirestore();
      await firestore.collection('machines').doc('cat416').set({
        'name': 'Retroexcavadora CAT 416F',
        'brand': 'Caterpillar',
        'category': 'Excavación y Carga',
        'specifications': {'operatingWeightTons': 7.9},
        'rates': [
          {'period': 'day', 'amount': 3850},
        ],
      });
      final vm = RentalVM(firestore: firestore, storage: storage);

      vm.setUser('user-a');
      await vm.load();
      final rental = await vm.create(
        machine: machineById('cat416'),
        withOperator: false,
        days: 2,
        address: 'Mérida',
      );

      final saved = await firestore
          .collection('users')
          .doc('user-a')
          .collection('rentals')
          .doc(rental.id)
          .get();
      expect(saved.exists, isTrue);
      expect(saved.data()?['step'], 1);
      await vm.completeCheckIn(rental.id);
      final checkedIn = await firestore
          .collection('users')
          .doc('user-a')
          .collection('rentals')
          .doc(rental.id)
          .get();
      expect(checkedIn.data()?['step'], 4);

      vm.setUser('user-b');
      await vm.load();
      expect(vm.active, isEmpty);
      vm.dispose();
    });

    test('AuthVM refleja autenticación y permite cerrar sesión', () async {
      final service = _TestAuthService();
      final vm = AuthVM(service);

      expect(await vm.register('Ana', 'ana@mail.com', 'secreto123'), isTrue);
      expect(vm.isLoggedIn, isTrue);
      expect(vm.userId, 'user-1');
      await vm.logout();
      expect(vm.isLoggedIn, isFalse);
      await service.dispose();
      vm.dispose();
    });

    test('validadores', () {
      expect(Validators.email('a@b.com'), isNull);
      expect(Validators.email('malo'), isNotNull);
      expect(Validators.password('abc'), isNotNull);
      expect(Validators.password('abcdefg1'), isNull);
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
      await t.pumpWidget(ChangeNotifierProvider(
        create: (_) => AuthVM(_TestAuthService()),
        child: const MaterialApp(home: LoginView()),
      ));
      await t.tap(find.text('Iniciar sesión'));
      await t.pump();
      expect(find.text('Correo inválido'), findsOneWidget);
    });
  });
}

class _TestAuthService implements AuthService {
  final StreamController<String?> _changes =
      StreamController<String?>.broadcast();
  String? _userId;
  String? _email;
  String? _name;

  @override
  String? get userId => _userId;

  @override
  String? get currentUser => _email;

  @override
  String? get currentName => _name;

  @override
  Stream<String?> get userIdChanges => _changes.stream;

  @override
  Future<void> login(String email, String password) async {
    _userId = 'user-1';
    _email = email;
    _changes.add(_userId);
  }

  @override
  Future<void> register(String name, String email, String password) async {
    _userId = 'user-1';
    _email = email;
    _name = name;
    _changes.add(_userId);
  }

  @override
  Future<void> logout() async {
    _userId = null;
    _email = null;
    _name = null;
    _changes.add(null);
  }

  Future<void> dispose() => _changes.close();
}
