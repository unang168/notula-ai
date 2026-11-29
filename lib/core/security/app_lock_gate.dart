import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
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
  bool _isBiometricInFlight = false;
  DateTime? _pausedAt;
  DateTime? _lastUnlockedAt;

  final _pinCtrl = TextEditingController();
  String _error = '';

  static const int _autoLockIdleSeconds = 60;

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
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      // Never start background timer while already locked, while biometric dialog
      // is visible, or while auto-lock is suppressed (recording / pickers).
      if (!_locked &&
          !_isBiometricInFlight &&
          ref.read(suppressAutoLockProvider) == 0) {
        _pausedAt ??= DateTime.now();
      }
      return;
    }

    if (state == AppLifecycleState.resumed) {
      // Always consume & clear `_pausedAt` immediately so it can NEVER loop.
      final awaySince = _pausedAt;
      _pausedAt = null;

      if (_locked || _isBiometricInFlight || awaySince == null) return;
      if (ref.read(suppressAutoLockProvider) > 0) return;

      // Short grace period right after unlocking (prevents Android BiometricPrompt
      // dismissal lifecycle callbacks from immediately re-locking).
      if (_lastUnlockedAt != null &&
          DateTime.now().difference(_lastUnlockedAt!).inSeconds < 4) {
        return;
      }

      final elapsed = DateTime.now().difference(awaySince).inSeconds;
      if (elapsed >= _autoLockIdleSeconds) {
        _lockIfAllowedAfterBackground();
      }
    }
  }

  Future<void> _lockIfAllowedAfterBackground() async {
    if (_locked || _isBiometricInFlight) return;
    if (ref.read(suppressAutoLockProvider) > 0) return;

    // Never interrupt an active meeting recording (screen may have turned off
    // during a long meeting while Foreground Service keeps recording).
    final recStatus =
        await ref.read(audioEngineProvider).getRecordingStatus();
    if (recStatus.isRecording || !mounted) return;

    await _checkLockOnStart();
  }

  Future<void> _checkLockOnStart() async {
    if (_isBiometricInFlight) return;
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
      _pausedAt = null;
    });
    if (enabled && canBio) {
      // Trigger biometric once after frame settles.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _locked && !_isBiometricInFlight) {
          _tryBiometric();
        }
      });
    }
  }

  Future<void> _tryBiometric() async {
    if (_isBiometricInFlight || !_locked) return;
    _isBiometricInFlight = true;
    _pausedAt = null;
    try {
      final ok = await ref.read(appLockServiceProvider).authenticateBiometric();
      if (ok && mounted) {
        setState(() {
          _locked = false;
          _error = '';
          _pinCtrl.clear();
          _pausedAt = null;
          _lastUnlockedAt = DateTime.now();
        });
      }
    } finally {
      _pausedAt = null;
      _isBiometricInFlight = false;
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
        _pinCtrl.clear();
        _pausedAt = null;
        _lastUnlockedAt = DateTime.now();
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
                    style: TextStyle(
                      color: AppColors.dangerAccent(context),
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
