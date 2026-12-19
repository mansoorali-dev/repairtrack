import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities.dart';
import '../cubits/auth_cubit.dart';
import 'tracking_page.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});
  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _register = false;
  UserRole _role = UserRole.owner;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthCubit>().state;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Icon(Icons.build_circle, size: 72, color: Colors.indigo),
                  const SizedBox(height: 8),
                  Text('RepairTrack',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineMedium),
                  const SizedBox(height: 24),
                  if (_register) ...[
                    TextField(
                        controller: _name,
                        decoration: const InputDecoration(labelText: 'Your name', border: OutlineInputBorder())),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<UserRole>(
                      value: _role,
                      decoration: const InputDecoration(labelText: 'Role', border: OutlineInputBorder()),
                      items: const [
                        DropdownMenuItem(value: UserRole.owner, child: Text('Shop owner')),
                        DropdownMenuItem(value: UserRole.technician, child: Text('Technician')),
                      ],
                      onChanged: (v) => setState(() => _role = v!),
                    ),
                    const SizedBox(height: 12),
                  ],
                  TextField(
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(labelText: 'Email', border: OutlineInputBorder())),
                  const SizedBox(height: 12),
                  TextField(
                      controller: _password,
                      obscureText: true,
                      decoration: const InputDecoration(labelText: 'Password', border: OutlineInputBorder())),
                  const SizedBox(height: 12),
                  if (auth.error != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(auth.error!, style: const TextStyle(color: Colors.red)),
                    ),
                  FilledButton(
                    onPressed: auth.loading ? null : _submit,
                    child: auth.loading
                        ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2))
                        : Text(_register ? 'Create account' : 'Sign in'),
                  ),
                  TextButton(
                    onPressed: () => setState(() => _register = !_register),
                    child: Text(_register ? 'I already have an account' : 'Create a staff account'),
                  ),
                  const Divider(height: 32),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.search),
                    label: const Text("I'm a customer - track my repair"),
                    onPressed: () => Navigator.push(
                        context, MaterialPageRoute(builder: (_) => const TrackingPage())),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _submit() {
    final c = context.read<AuthCubit>();
    if (_register) {
      c.signUp(_name.text, _email.text, _password.text, _role);
    } else {
      c.signIn(_email.text, _password.text);
    }
  }
}
