import 'package:go_router/go_router.dart';
import '../viewmodels/auth_vm.dart';
import '../views/booking_view.dart';
import '../views/catalog_view.dart';
import '../views/checkin_view.dart';
import '../views/guided_view.dart';
import '../views/home_shell.dart';
import '../views/login_view.dart';
import '../views/machine_detail_view.dart';
import '../views/profile_view.dart';
import '../views/register_view.dart';
import '../views/rentals_view.dart';

/// Rutas con guardia de autenticación (redirect).
GoRouter buildRouter(AuthVM auth) => GoRouter(
      initialLocation: '/home',
      refreshListenable: auth,
      redirect: (context, state) {
        final p = state.uri.path;
        final isAuthRoute = p == '/login' || p == '/register';
        if (!auth.isLoggedIn && !isAuthRoute) return '/login';
        if (auth.isLoggedIn && isAuthRoute) return '/home';
        return null;
      },
      routes: [
        GoRoute(path: '/login', builder: (_, __) => const LoginView()),
        GoRoute(path: '/register', builder: (_, __) => const RegisterView()),
        ShellRoute(
          builder: (_, __, child) => HomeShell(child: child),
          routes: [
            GoRoute(path: '/home', builder: (_, __) => const GuidedView()),
            GoRoute(path: '/rentals', builder: (_, __) => const RentalsView()),
            GoRoute(path: '/quote', builder: (_, __) => const CatalogView()),
            GoRoute(path: '/profile', builder: (_, __) => const ProfileView()),
          ],
        ),
        GoRoute(
          path: '/machine/:id',
          builder: (_, s) => MachineDetailView(machineId: s.pathParameters['id']!),
        ),
        GoRoute(
          path: '/booking/:id',
          builder: (_, s) => BookingView(machineId: s.pathParameters['id']!),
        ),
        GoRoute(
          path: '/checkin/:id',
          builder: (_, s) => CheckInView(rentalId: s.pathParameters['id']!),
        ),
      ],
    );
