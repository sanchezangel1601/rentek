/// Validación de entradas (OWASP Mobile M4: Insufficient Input Validation).
class Validators {
  static String? required(String? v, [String msg = 'Campo requerido']) =>
      (v == null || v.trim().isEmpty) ? msg : null;

  static String? email(String? v) =>
      (v == null || !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v.trim()))
          ? 'Correo inválido'
          : null;

  static String? password(String? v) =>
      (v == null || v.length < 8 || !RegExp(r'\d').hasMatch(v))
          ? 'Mínimo 8 caracteres y un número'
          : null;

  static String? phone(String? v) =>
      (v == null || !RegExp(r'^\d{10}$').hasMatch(v.trim()))
          ? 'Teléfono de 10 dígitos'
          : null;
}

String mxn(int v) =>
    '\$${v.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',')} MXN';
