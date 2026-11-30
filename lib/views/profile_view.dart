import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../viewmodels/auth_vm.dart';
import '../widgets/common.dart';

class ProfileView extends StatelessWidget {
  const ProfileView({super.key});
  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthVM>();
    return ListView(padding: const EdgeInsets.all(16), children: [
      AppCard(
          child: Row(children: [
        const CircleAvatar(
            radius: 28,
            backgroundColor: AppColors.navy,
            child: Icon(Icons.person, color: Colors.white, size: 30)),
        const SizedBox(width: 14),
        Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(auth.name, style: heading(18)),
          Text(auth.email, style: const TextStyle(color: AppColors.muted)),
        ])),
      ])),
      const SizedBox(height: 16),
      AppButton('Cerrar sesión', icon: Icons.logout, onPressed: auth.logout),
      if (auth.error != null)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(
            auth.error!,
            style: const TextStyle(color: AppColors.error),
          ),
        ),
      const SizedBox(height: 16),
      const Center(
          child: Text('Rentek v1.0.0+1',
              style: TextStyle(color: AppColors.muted))),
    ]);
  }
}
