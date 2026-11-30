import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../core/validators.dart';
import '../viewmodels/auth_vm.dart';
import '../widgets/common.dart';
import '../widgets/excavator_loader.dart';

class LoginView extends StatefulWidget {
  const LoginView({super.key});
  @override
  State<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<LoginView> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _pass = TextEditingController();
  bool _hide = true;

  @override
  void dispose() {
    _email.dispose();
    _pass.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_form.currentState!.validate()) return;
    context.read<AuthVM>().login(_email.text, _pass.text); // el router redirige
  }

  void _soon() => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
      content: Text('El acceso con Google y SMS todavía no está habilitado')));

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthVM>();
    return Scaffold(
      body: Stack(children: [
        SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Form(
                key: _form,
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.location_on,
                                color: AppColors.amberDark, size: 18),
                            Text(' Mérida, Yucatán'),
                          ]),
                      const SizedBox(height: 24),
                      Text('Bienvenido a Rentek',
                          style: heading(28), textAlign: TextAlign.center),
                      const SizedBox(height: 6),
                      const Text('Maquinaria pesada a tu alcance',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: AppColors.muted)),
                      const SizedBox(height: 28),
                      AppField(
                          controller: _email,
                          label: 'Correo electrónico',
                          icon: Icons.person,
                          keyboard: TextInputType.emailAddress,
                          validator: Validators.email),
                      AppField(
                        controller: _pass,
                        label: 'Contraseña',
                        icon: Icons.lock,
                        obscure: _hide,
                        validator: (v) =>
                            Validators.required(v, 'Ingresa tu contraseña'),
                        suffix: IconButton(
                          icon: Icon(
                              _hide ? Icons.visibility : Icons.visibility_off),
                          onPressed: () => setState(() => _hide = !_hide),
                        ),
                      ),
                      if (auth.error != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Text(auth.error!,
                              style: const TextStyle(color: AppColors.error)),
                        ),
                      AppButton('Iniciar sesión',
                          icon: Icons.arrow_forward,
                          loading: auth.loading,
                          onPressed: _submit),
                      const SizedBox(height: 20),
                      const Center(
                          child: Text('o continúa con',
                              style: TextStyle(color: AppColors.muted))),
                      const SizedBox(height: 12),
                      Row(children: [
                        Expanded(
                            child: OutlinedButton.icon(
                                onPressed: _soon,
                                icon: const Icon(Icons.g_mobiledata),
                                label: const Text('Google'))),
                        const SizedBox(width: 12),
                        Expanded(
                            child: OutlinedButton.icon(
                                onPressed: _soon,
                                icon: const Icon(Icons.sms),
                                label: const Text('SMS'))),
                      ]),
                      const SizedBox(height: 12),
                      TextButton(
                        onPressed: () => context.go('/register'),
                        child: const Text('¿No tienes cuenta? Regístrate aquí'),
                      ),
                    ]),
              ),
            ),
          ),
        ),
        if (auth.loading)
          const Positioned.fill(
            child: ExcavatorLoader(message: 'Iniciando sesión...'),
          ),
      ]),
    );
  }
}
