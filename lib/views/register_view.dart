import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../core/theme.dart';
import '../core/validators.dart';
import '../viewmodels/auth_vm.dart';
import '../widgets/common.dart';
import '../widgets/excavator_loader.dart';

class RegisterView extends StatefulWidget {
  const RegisterView({super.key});

  @override
  State<RegisterView> createState() => _RegisterViewState();
}

class _RegisterViewState extends State<RegisterView> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _email = TextEditingController();
  final _company = TextEditingController();
  final _pass = TextEditingController();
  bool _company_ = false, _terms = false, _hide = true;

  @override
  void dispose() {
    for (final controller in [_name, _phone, _email, _company, _pass]) {
      controller.dispose();
    }
    super.dispose();
  }

  void _submit() {
    if (!_form.currentState!.validate()) return;
    if (!_terms) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Debes aceptar los términos y la política de privacidad'),
        ),
      );
      return;
    }
    context.read<AuthVM>().register(_name.text, _email.text, _pass.text);
  }

  Widget _mode(String title, String description, IconData icon, bool selected,
          VoidCallback onTap) =>
      Expanded(
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: selected ? const Color(0xFFFFF3DD) : Colors.white,
              border: Border.all(
                color: selected ? AppColors.amber : AppColors.outline,
                width: selected ? 2 : 1,
              ),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, color: AppColors.navy),
                const SizedBox(height: 6),
                Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
                Text(
                  description,
                  style: const TextStyle(fontSize: 11, color: AppColors.muted),
                ),
              ],
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthVM>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Únete a Rentek'),
        leading: BackButton(onPressed: () => context.go('/login')),
      ),
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Form(
              key: _form,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Maquinaria pesada a tu alcance en obra',
                    style: heading(20),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    '¿Cómo vas a operar?',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      _mode(
                        'Particular',
                        'Te asesoramos paso a paso',
                        Icons.engineering,
                        !_company_,
                        () => setState(() => _company_ = false),
                      ),
                      const SizedBox(width: 10),
                      _mode(
                        'Empresa',
                        'Facturación CFDI 4.0',
                        Icons.domain,
                        _company_,
                        () => setState(() => _company_ = true),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  AppField(
                    controller: _name,
                    label: 'Nombre y apellido',
                    icon: Icons.person,
                    validator: Validators.required,
                  ),
                  AppField(
                    controller: _phone,
                    label: 'Teléfono / WhatsApp (+52)',
                    icon: Icons.phone_iphone,
                    keyboard: TextInputType.phone,
                    validator: Validators.phone,
                  ),
                  AppField(
                    controller: _email,
                    label: 'Correo electrónico',
                    icon: Icons.mail,
                    keyboard: TextInputType.emailAddress,
                    validator: Validators.email,
                  ),
                  if (_company_)
                    AppField(
                      controller: _company,
                      label: 'Empresa o razón social',
                      icon: Icons.apartment,
                      validator: Validators.required,
                    ),
                  AppField(
                    controller: _pass,
                    label: 'Contraseña segura',
                    icon: Icons.lock,
                    obscure: _hide,
                    validator: Validators.password,
                    suffix: IconButton(
                      icon: Icon(
                        _hide ? Icons.visibility : Icons.visibility_off,
                      ),
                      onPressed: () => setState(() => _hide = !_hide),
                    ),
                  ),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    value: _terms,
                    onChanged: (value) =>
                        setState(() => _terms = value ?? false),
                    title: const Text(
                      'Acepto los Términos de Servicio y la Política de Privacidad',
                      style: TextStyle(fontSize: 13),
                    ),
                  ),
                  if (auth.error != null)
                    Text(
                      auth.error!,
                      style: const TextStyle(color: AppColors.error),
                    ),
                  const SizedBox(height: 8),
                  AppButton(
                    'Crear cuenta',
                    icon: Icons.arrow_forward,
                    loading: auth.loading,
                    onPressed: _submit,
                  ),
                ],
              ),
            ),
          ),
          if (auth.loading)
            const Positioned.fill(
              child: ExcavatorLoader(message: 'Creando tu cuenta...'),
            ),
        ],
      ),
    );
  }
}
