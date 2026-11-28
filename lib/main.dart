import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'core/router.dart';
import 'core/theme.dart';
import 'services/auth_service.dart';
import 'services/machine_api_service.dart';
import 'services/machine_catalog_repository.dart';
import 'services/pixabay_service.dart';
import 'services/permission_service.dart';
import 'services/storage_service.dart';
import 'viewmodels/auth_vm.dart';
import 'viewmodels/catalog_vm.dart';
import 'viewmodels/rental_vm.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final storage = StorageService(await SharedPreferences.getInstance());
  final auth = AuthVM(MockAuthService(storage)); // cambia por Firebase en prod
  final rentals = RentalVM(storage)..load();
  runApp(MultiProvider(
    providers: [
      ChangeNotifierProvider.value(value: auth),
      ChangeNotifierProvider.value(value: rentals),
      ChangeNotifierProvider(
        create: (_) => CatalogVM(
          imageService: PixabayService(storage: storage),
          machineRepository: MachineCatalogRepository(
            api: MachineApiService(),
            storage: storage,
          ),
        ),
      ),
      Provider(create: (_) => PermissionService()),
    ],
    child: RentekApp(auth: auth),
  ));
}

class RentekApp extends StatefulWidget {
  final AuthVM auth;
  const RentekApp({super.key, required this.auth});
  @override
  State<RentekApp> createState() => _RentekAppState();
}

class _RentekAppState extends State<RentekApp> {
  late final GoRouter _router = buildRouter(widget.auth);
  @override
  Widget build(BuildContext context) => MaterialApp.router(
        title: 'Rentek',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        routerConfig: _router,
      );
}
