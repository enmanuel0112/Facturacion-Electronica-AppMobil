import 'package:flutter/material.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../data/auth_controller.dart';

enum AuthMode { login, register, reset, change, forcedChange }

class AuthPage extends StatefulWidget {
  const AuthPage({required this.auth, required this.mode, super.key});
  final AuthController auth;
  final AuthMode mode;
  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  final form = GlobalKey<FormState>();
  final email = TextEditingController(),
      name = TextEditingController(),
      surname = TextEditingController(),
      password = TextEditingController(),
      current = TextEditingController();
  bool busy = false;
  bool showPassword = false;
  String? error;
  @override
  void dispose() {
    email.dispose();
    name.dispose();
    surname.dispose();
    password.dispose();
    current.dispose();
    super.dispose();
  }

  void open(AuthMode mode) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => AuthPage(auth: widget.auth, mode: mode),
    ),
  );
  Future<void> submit() async {
    if (busy || !form.currentState!.validate()) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      switch (widget.mode) {
        case AuthMode.login:
          await widget.auth.login(email.text.trim(), password.text);
          break;
        case AuthMode.register:
          await widget.auth.register(
            email.text.trim(),
            name.text.trim(),
            surname.text.trim(),
            password.text,
          );
          if (mounted) {
            Navigator.pop(context);
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Cuenta creada. Inicia sesión.')),
            );
          }
          break;
        case AuthMode.reset:
          final temporary = await widget.auth.reset(email.text.trim());
          if (mounted) {
            await showDialog<void>(
              context: context,
              barrierDismissible: false,
              builder: (ctx) => AlertDialog(
                title: const Text('Clave temporal'),
                content: SelectableText(
                  'Tu clave temporal es: $temporary\nInicia sesión con ella y crea una nueva clave.',
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('Entendido'),
                  ),
                ],
              ),
            );
          }
          if (mounted) Navigator.pop(context);
          break;
        case AuthMode.change:
        case AuthMode.forcedChange:
          await widget.auth.changePassword(current.text, password.text);
          if (mounted && widget.mode == AuthMode.change) {
            Navigator.pop(context);
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(const SnackBar(content: Text('Clave actualizada.')));
          }
          break;
      }
    } on ApiException catch (e) {
      if (mounted && widget.mode == AuthMode.change && !widget.auth.signedIn) {
        Navigator.of(context).pop();
      } else if (mounted) {
        setState(() => error = e.message);
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => error =
              'No fue posible completar la operación. Inténtalo de nuevo.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final mode = widget.mode;
    final title = switch (mode) {
      AuthMode.login => 'Iniciar sesión',
      AuthMode.register => 'Crear cuenta',
      AuthMode.reset => 'Recuperar clave',
      AuthMode.change => 'Cambiar clave',
      AuthMode.forcedChange => 'Crea una clave nueva',
    };
    final needsEmail =
        mode == AuthMode.login ||
        mode == AuthMode.register ||
        mode == AuthMode.reset;
    Widget field(
      TextEditingController c,
      String label, {
      bool secret = false,
      bool isEmail = false,
      int minimum = 1,
    }) => Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: c,
        obscureText: secret,
        keyboardType: isEmail ? TextInputType.emailAddress : TextInputType.text,
        autocorrect: !secret,
        enableSuggestions: !secret,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
        ),
        validator: (v) {
          final value = v?.trim() ?? '';
          if (value.length < minimum) {
            return minimum > 1
                ? 'Debe tener al menos $minimum caracteres.'
                : 'Este campo es obligatorio.';
          }
          if (isEmail &&
              !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value)) {
            return 'Introduce un correo válido.';
          }
          return null;
        },
      ),
    );
    if (mode == AuthMode.login || mode == AuthMode.register) {
      return _buildAccountPage(context);
    }

    return Scaffold(
      appBar: AppBar(
        title: Text('FACe · $title'),
        automaticallyImplyLeading:
            mode != AuthMode.forcedChange && mode != AuthMode.login,
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Form(
                key: form,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (mode == AuthMode.forcedChange)
                      const Padding(
                        padding: EdgeInsets.only(bottom: 16),
                        child: Text(
                          'Debes cambiar tu clave temporal para continuar.',
                        ),
                      ),
                    if (needsEmail)
                      field(email, 'Correo electrónico', isEmail: true),
                    if (mode == AuthMode.register) ...[
                      field(name, 'Nombre'),
                      field(surname, 'Apellido'),
                    ],
                    if (mode == AuthMode.change)
                      field(current, 'Clave actual', secret: true),
                    if (mode != AuthMode.reset)
                      field(
                        password,
                        mode == AuthMode.change || mode == AuthMode.forcedChange
                            ? 'Clave nueva'
                            : 'Clave',
                        secret: true,
                        minimum:
                            mode == AuthMode.register ||
                                mode == AuthMode.change ||
                                mode == AuthMode.forcedChange
                            ? 6
                            : 1,
                      ),
                    if (error != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Text(
                          error!,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      ),
                    FilledButton(
                      onPressed: busy ? null : submit,
                      child: Text(busy ? 'Procesando...' : title),
                    ),
                    if (mode == AuthMode.login) ...[
                      TextButton(
                        onPressed: busy ? null : () => open(AuthMode.register),
                        child: const Text('Crear cuenta'),
                      ),
                      TextButton(
                        onPressed: busy ? null : () => open(AuthMode.reset),
                        child: const Text('Olvidé mi clave'),
                      ),
                    ],
                    if (mode == AuthMode.forcedChange)
                      TextButton(
                        onPressed: busy
                            ? null
                            : () async {
                                try {
                                  await widget.auth.logout();
                                } catch (_) {}
                              },
                        child: const Text('Cerrar sesión'),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAccountPage(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final registering = widget.mode == AuthMode.register;
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (registering) ...[
                    Align(
                      alignment: Alignment.centerLeft,
                      child: IconButton(
                        onPressed: busy
                            ? null
                            : () => Navigator.of(context).pop(),
                        tooltip: 'Volver a iniciar sesión',
                        icon: const Icon(Icons.arrow_back),
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                  Row(
                    children: [
                      Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          color: colors.primary,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(
                          Icons.receipt_long_outlined,
                          color: colors.onPrimary,
                          size: 28,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'FACe',
                              style: theme.textTheme.titleLarge?.copyWith(
                                color: colors.primary,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              'Facturación electrónica RD',
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: List.generate(
                              5,
                              (index) => Container(
                                width: 20,
                                height: 20,
                                alignment: Alignment.center,
                                margin: const EdgeInsets.only(left: 2),
                                decoration: BoxDecoration(
                                  color: index.isEven
                                      ? colors.primary
                                      : colors.secondary,
                                  shape: BoxShape.circle,
                                ),
                                child: Text(
                                  '${index + 1}',
                                  style: TextStyle(
                                    color: colors.onPrimary,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Grupo 6',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: colors.primary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  AppCard(
                    padding: const EdgeInsets.all(18),
                    child: Form(
                      key: form,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            registering ? 'Crear cuenta' : 'Iniciar sesión',
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            registering
                                ? 'Completa tus datos para comenzar en FACe'
                                : 'Accede para emitir comprobantes e-CF',
                            style: theme.textTheme.bodySmall,
                          ),
                          const SizedBox(height: 20),
                          Text(
                            'Correo electrónico',
                            style: theme.textTheme.labelLarge,
                          ),
                          const SizedBox(height: 6),
                          TextFormField(
                            controller: email,
                            keyboardType: TextInputType.emailAddress,
                            autofillHints: const [AutofillHints.username],
                            decoration: const InputDecoration(
                              hintText: 'Correo electrónico',
                              prefixIcon: Icon(Icons.mail_outline),
                            ),
                            validator: (value) {
                              final text = value?.trim() ?? '';
                              if (text.isEmpty) {
                                return 'Este campo es obligatorio.';
                              }
                              if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                                  .hasMatch(text)) {
                                return 'Introduce un correo válido.';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),
                          if (registering) ...[
                            Text('Nombre', style: theme.textTheme.labelLarge),
                            const SizedBox(height: 6),
                            TextFormField(
                              controller: name,
                              textCapitalization: TextCapitalization.words,
                              autofillHints: const [AutofillHints.givenName],
                              decoration: const InputDecoration(
                                hintText: 'Nombre',
                                prefixIcon: Icon(Icons.person_outline),
                              ),
                              validator: (value) =>
                                  (value?.trim().isEmpty ?? true)
                                  ? 'Este campo es obligatorio.'
                                  : null,
                            ),
                            const SizedBox(height: 16),
                            Text('Apellido', style: theme.textTheme.labelLarge),
                            const SizedBox(height: 6),
                            TextFormField(
                              controller: surname,
                              textCapitalization: TextCapitalization.words,
                              autofillHints: const [AutofillHints.familyName],
                              decoration: const InputDecoration(
                                hintText: 'Apellido',
                                prefixIcon: Icon(Icons.person_outline),
                              ),
                              validator: (value) =>
                                  (value?.trim().isEmpty ?? true)
                                  ? 'Este campo es obligatorio.'
                                  : null,
                            ),
                            const SizedBox(height: 16),
                          ],
                          Text('Clave', style: theme.textTheme.labelLarge),
                          const SizedBox(height: 6),
                          TextFormField(
                            controller: password,
                            obscureText: !showPassword,
                            autocorrect: false,
                            enableSuggestions: false,
                            autofillHints: [
                              registering
                                  ? AutofillHints.newPassword
                                  : AutofillHints.password,
                            ],
                            decoration: InputDecoration(
                              hintText: 'Clave',
                              prefixIcon: const Icon(Icons.lock_outline),
                              suffixIcon: IconButton(
                                tooltip: showPassword
                                    ? 'Ocultar clave'
                                    : 'Mostrar clave',
                                onPressed: () => setState(
                                  () => showPassword = !showPassword,
                                ),
                                icon: Icon(
                                  showPassword
                                      ? Icons.visibility_off_outlined
                                      : Icons.visibility_outlined,
                                ),
                              ),
                            ),
                            validator: (value) {
                              final text = value?.trim() ?? '';
                              if (registering && text.length < 6) {
                                return 'Debe tener al menos 6 caracteres.';
                              }
                              return text.isEmpty
                                  ? 'Este campo es obligatorio.'
                                  : null;
                            },
                          ),
                          if (registering) const SizedBox(height: 16),
                          if (!registering)
                            Align(
                              alignment: Alignment.centerLeft,
                              child: TextButton(
                                onPressed: busy
                                    ? null
                                    : () => open(AuthMode.reset),
                                child: const Text('Olvidé mi clave'),
                              ),
                            ),
                          if (error != null) ...[
                            Text(error!, style: TextStyle(color: colors.error)),
                            const SizedBox(height: 12),
                          ],
                          AppButton(
                            label: busy
                                ? 'Procesando...'
                                : (registering
                                      ? 'Crear cuenta'
                                      : 'Iniciar sesión'),
                            onPressed: submit,
                            isLoading: busy,
                          ),
                          const SizedBox(height: 12),
                          const Divider(),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  registering
                                      ? '¿Ya tienes cuenta?'
                                      : '¿Nuevo en FACe?',
                                  style: theme.textTheme.bodySmall,
                                ),
                              ),
                              TextButton(
                                onPressed: busy
                                    ? null
                                    : () => registering
                                          ? Navigator.of(context).pop()
                                          : open(AuthMode.register),
                                child: Text(
                                  registering
                                      ? 'Iniciar sesión'
                                      : 'Crear cuenta',
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 48),
                  Text(
                    'Grupo 6 · Los Devs',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
