import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'core/router.dart';
import 'core/theme.dart';
import 'firebase_options.dart';
import 'services/auth_service.dart';
import 'services/machine_catalog_repository.dart';
import 'services/pixabay_service.dart';
import 'services/permission_service.dart';
import 'services/storage_service.dart';
import 'viewmodels/auth_vm.dart';
import 'viewmodels/catalog_vm.dart';
import 'viewmodels/rental_vm.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  final storage = StorageService(await SharedPreferences.getInstance());
  final auth = AuthVM(FirebaseAuthService(FirebaseAuth.instance));
  final firestore = FirebaseFirestore.instance;
  final rentals = RentalVM(firestore: firestore, storage: storage);
  runApp(MultiProvider(
    providers: [
      ChangeNotifierProvider.value(value: auth),
      ChangeNotifierProxyProvider<AuthVM, RentalVM>(
        create: (_) => rentals,
        update: (_, auth, rentals) => rentals!..setUser(auth.userId),
      ),
      ChangeNotifierProvider(
        create: (_) => CatalogVM(
          imageService: PixabayService(storage: storage),
          machineRepository: MachineCatalogRepository(
            firestore: firestore,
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
