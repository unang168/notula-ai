import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:notula_ai/core/providers/app_providers.dart';
import 'package:notula_ai/core/theme/app_theme.dart';

class AppLockGate extends ConsumerStatefulWidget {
  const AppLockGate({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<AppLockGate> createState() => _AppLockGateState();
}

class _AppLockGateState extends ConsumerState<AppLockGate>
    with WidgetsBindingObserver {
  bool _checkedInitial = false;
  bool _locked = false;
  bool _bioAvailable = false;
  final _pinCtrl = TextEditingController();
  String _error = '';
  DateTime? _pausedAt;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _checkLockOnStart();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pinCtrl.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      _pausedAt = DateTime.now();
    } else if (state == AppLifecycleState.resumed) {
      final elapsed = _pausedAt != null
          ? DateTime.now().difference(_pausedAt!).inSeconds
          : 0;
      if (elapsed >= 15) {
        _checkLockOnStart();
      }
    }
  }

  Future<void> _checkLockOnStart() async {
    final svc = ref.read(appLockServiceProvider);
    final enabled = await svc.isLockEnabled();
    final bioEnabled = await svc.isBiometricEnabled();
    final canBio = bioEnabled && await svc.canUseBiometrics();
    if (!mounted) return;
    setState(() {
      _checkedInitial = true;
      _locked = enabled;
      _bioAvailable = canBio;
      _error = '';
      _pinCtrl.clear();
    });
    if (enabled && canBio) {
      await _tryBiometric();
    }
  }

  Future<void> _tryBiometric() async {
    final ok = await ref.read(appLockServiceProvider).authenticateBiometric();
    if (ok && mounted) {
      setState(() => _locked = false);
    }
  }

  Future<void> _verifyPin() async {
    final ok =
        await ref.read(appLockServiceProvider).verifyPin(_pinCtrl.text.trim());
    if (!mounted) return;
    if (ok) {
      setState(() {
        _locked = false;
        _error = '';
      });
    } else {
      setState(() {
        _error = 'PIN salah. Silakan coba lagi.';
        _pinCtrl.clear();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_checkedInitial) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    if (!_locked) return widget.child;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: AppColors.primaryAccent(context)
                        .withValues(alpha: 0.14),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.lock_rounded,
                    size: 42,
                    color: AppColors.primaryAccent(context),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'NotulaAI Terkunci',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 6),
                Text(
                  'Masukkan PIN 6 digit untuk membuka catatan rapat BOD & Manager.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: 220,
                  child: TextField(
                    controller: _pinCtrl,
                    keyboardType: TextInputType.number,
                    obscureText: true,
                    maxLength: 6,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 24,
                      letterSpacing: 8,
                      fontWeight: FontWeight.w700,
                    ),
                    onChanged: (v) {
                      if (v.length == 6) _verifyPin();
                    },
                  ),
                ),
                if (_error.isNotEmpty)
                  Text(
                    _error,
                    style: const TextStyle(
                      color: AppColors.danger,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: _verifyPin,
                  child: const Text('Buka Kunci'),
                ),
                if (_bioAvailable) ...[
                  const SizedBox(height: 12),
                  TextButton.icon(
                    onPressed: _tryBiometric,
                    icon: const Icon(Icons.fingerprint_rounded),
                    label: const Text('Gunakan Biometrik'),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
