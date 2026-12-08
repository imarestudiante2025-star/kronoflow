import 'package:flutter/foundation.dart'
    show TargetPlatform, debugPrint, defaultTargetPlatform, kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../controllers/login_controller.dart';
import '../services/google_auth_service.dart';

// Debe coincidir con AndroidManifest.xml y las Redirect URLs de Supabase.
const _redirectMovil = 'io.supabase.kronoflow://login-callback/';

// Estilo publicitario: color intenso y titular grande.
const _principal = Color(0xFF4B22D6);
const _texto = Color(0xFF1B1240);
const _error = Color(0xFFB3261E);
const _panel = Color(0xFFFFFFFF);
const _fondo = Color(0xFFF1EEFF);
const _sol = Color(0xFFFFD23F);

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _c = LoginController();
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _verPassword = false;
  bool _google = false;

  bool get _ocupado => _c.cargando || _google;

  @override
  void dispose() {
    _c.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _mostrarInfo() {
    final info = _c.consumirInfo();
    if (info == null || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(info)));
  }

  Future<void> _enviar() async {
    if (_ocupado || !(_formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    final resultado =
        await _c.autenticar(email: _email.text, password: _password.text);
    if (!mounted) return;
    if (resultado != LoginResult.failure) TextInput.finishAutofillContext();
    _mostrarInfo();
  }

  Future<void> _recuperar() async {
    if (_ocupado) return;
    if (_c.validarEmail(_email.text) != null) {
      _c.reportarError('Escribe tu correo para recuperar tu contraseña.');
      return;
    }
    await _c.recuperarPassword(_email.text);
    _mostrarInfo();
  }

  Future<void> _entrarConGoogle() async {
    if (_ocupado) return;
    setState(() => _google = true);
    try {
      final nativo = !kIsWeb &&
          (defaultTargetPlatform == TargetPlatform.android ||
              defaultTargetPlatform == TargetPlatform.iOS);
      if (nativo) {
        await GoogleAuthService.signIn();
      } else {
        await Supabase.instance.client.auth.signInWithOAuth(
          OAuthProvider.google,
          redirectTo: kIsWeb ? null : _redirectMovil,
        );
      }
    } catch (e) {
      debugPrint('Login con Google falló: $e');
      final texto = e.toString().toLowerCase();
      final cancelado = texto.contains('cancel');
      if (mounted && !cancelado) {
        _c.reportarError('No se pudo entrar con Google. Inténtalo de nuevo.');
      }
    } finally {
      if (mounted) setState(() => _google = false);
    }
  }

  InputDecoration _campo(String etiqueta, IconData icono, {Widget? accion}) {
    OutlineInputBorder borde(Color color, double ancho) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: color, width: ancho),
        );
    return InputDecoration(
      filled: true,
      fillColor: _fondo,
      labelText: etiqueta,
      labelStyle: const TextStyle(color: _texto),
      prefixIcon: Icon(icono, color: _texto),
      suffixIcon: accion,
      enabledBorder: borde(Colors.black26, 1.5),
      disabledBorder: borde(Colors.black26, 1.5),
      focusedBorder: borde(_principal, 2.5),
      errorBorder: borde(_error, 1.5),
      focusedErrorBorder: borde(_error, 3),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: _principal,
          brightness: Brightness.light,
        ),
      ),
      child: Scaffold(
        backgroundColor: _principal,
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [_principal, Color(0xFFB5179E)],
            ),
          ),
          child: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Column(
                    children: [
                      _encabezado(),
                      const SizedBox(height: 28),
                      Material(
                        color: _panel,
                        borderRadius: BorderRadius.circular(24),
                        elevation: 2,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(26, 24, 26, 20),
                          child: ListenableBuilder(
                            listenable: _c,
                            builder: (context, _) => _formulario(),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _encabezado() {
    Widget tarea(String texto, String hora, double giro, bool hecha) {
      return Transform.rotate(
        angle: giro,
        child: Card(
          color: _panel,
          elevation: 8,
          child: ListTile(
            dense: true,
            leading: Icon(
              hecha ? Icons.check_circle : Icons.notifications_active,
              color: hecha ? Colors.green : Colors.deepOrange,
            ),
            title: Text(
              texto,
              style: const TextStyle(
                color: _texto,
                fontWeight: FontWeight.w700,
              ),
            ),
            trailing: Text(hora, style: const TextStyle(color: _texto)),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Metroman',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w900,
            color: _sol,
          ),
        ),
        const SizedBox(height: 10),
        const Text(
          'Haz que hoy cuente.',
          style: TextStyle(
            fontSize: 48,
            height: 1,
            fontWeight: FontWeight.w900,
            letterSpacing: -2,
            color: _panel,
          ),
        ),
        const SizedBox(height: 10),
        const Text(
          'Ponte metas, organiza tus tareas y recibe tus recordatorios.',
          style: TextStyle(fontSize: 16, color: _panel),
        ),
        const SizedBox(height: 18),
        tarea('Terminar el informe', '09:00', -0.03, true),
        tarea('Llamar a mamá', '18:30', 0.025, false),
      ],
    );
  }

  Widget _formulario() {
    final registro = _c.crearCuenta;
    final forma =
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(12));

    return AutofillGroup(
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              registro ? 'Crea tu cuenta' : 'Inicia sesión',
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w800,
                color: _texto,
              ),
            ),
            const SizedBox(height: 20),
            if (_c.error != null) ...[
              Text(
                _c.error!,
                style: const TextStyle(
                  color: _error,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 12),
            ],
            TextFormField(
              controller: _email,
              enabled: !_ocupado,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.email],
              style: const TextStyle(color: _texto),
              decoration: _campo('Correo', Icons.alternate_email),
              validator: _c.validarEmail,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _password,
              enabled: !_ocupado,
              obscureText: !_verPassword,
              autofillHints: [
                registro ? AutofillHints.newPassword : AutofillHints.password,
              ],
              style: const TextStyle(color: _texto),
              decoration: _campo(
                'Contraseña',
                Icons.lock_outline,
                accion: IconButton(
                  tooltip: _verPassword ? 'Ocultar' : 'Mostrar',
                  icon: Icon(
                    _verPassword ? Icons.visibility_off : Icons.visibility,
                  ),
                  onPressed: () => setState(() => _verPassword = !_verPassword),
                ),
              ),
              validator: _c.validarPassword,
              onFieldSubmitted: (_) => _enviar(),
            ),
            if (!registro)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: _ocupado ? null : _recuperar,
                  child: const Text('¿Olvidaste tu contraseña?'),
                ),
              ),
            const SizedBox(height: 14),
            FilledButton(
              onPressed: _ocupado ? null : _enviar,
              style: FilledButton.styleFrom(
                backgroundColor: _sol,
                foregroundColor: _texto,
                textStyle: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
                minimumSize: const Size.fromHeight(54),
                shape: forma,
              ),
              child: _c.cargando
                  ? const SizedBox.square(
                      dimension: 22,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(registro ? 'Empezar ahora' : 'Organizar mi día'),
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: _ocupado ? null : _entrarConGoogle,
              style: OutlinedButton.styleFrom(
                foregroundColor: _texto,
                side: const BorderSide(color: _principal, width: 2),
                minimumSize: const Size.fromHeight(54),
                shape: forma,
              ),
              child: Text(_google ? 'Conectando…' : 'Continuar con Google'),
            ),
            const SizedBox(height: 16),
            TextButton(
              onPressed: _ocupado ? null : _c.alternarModo,
              child: Text(
                registro
                    ? 'Ya tengo cuenta'
                    : 'Soy nuevo, quiero crear una cuenta',
              ),
            ),
          ],
        ),
      ),
    );
  }
}