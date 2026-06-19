import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../settings/presentation/providers/settings_provider.dart';
import '../../vendors/presentation/screens/home_screen.dart';
import 'widgets/passcode_keypad.dart';

enum PasscodeMode { verify, create }

/// Numeric passcode screen.
///   - [PasscodeMode.verify]  : unlock the app on launch -> Home.
///   - [PasscodeMode.create]  : set/change passcode (enter then confirm) -> pops true.
class PasscodeScreen extends ConsumerStatefulWidget {
  const PasscodeScreen({super.key, required this.mode});

  final PasscodeMode mode;

  @override
  ConsumerState<PasscodeScreen> createState() => _PasscodeScreenState();
}

class _PasscodeScreenState extends ConsumerState<PasscodeScreen> {
  String _entry = '';
  String? _firstEntry; // create mode: stores first pass to confirm
  String? _error;
  bool _confirming = false;

  int get _len => AppConstants.passcodeLength;

  void _onKey(String digit) {
    if (_entry.length >= _len) return;
    setState(() {
      _entry += digit;
      _error = null;
    });
    if (_entry.length == _len) {
      // Slight delay so the last dot fills before we act.
      Future.delayed(const Duration(milliseconds: 120), _onComplete);
    }
  }

  void _onBackspace() {
    if (_entry.isEmpty) return;
    setState(() => _entry = _entry.substring(0, _entry.length - 1));
  }

  Future<void> _onComplete() async {
    if (widget.mode == PasscodeMode.verify) {
      final ok = ref.read(settingsProvider.notifier).verifyPasscode(_entry);
      if (ok) {
        if (!mounted) return;
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const HomeScreen()),
        );
      } else {
        _fail('Incorrect passcode');
      }
      return;
    }

    // create / change mode
    if (!_confirming) {
      setState(() {
        _firstEntry = _entry;
        _entry = '';
        _confirming = true;
      });
    } else {
      if (_entry == _firstEntry) {
        await ref.read(settingsProvider.notifier).enablePasscode(_entry);
        if (!mounted) return;
        Navigator.of(context).pop(true);
      } else {
        setState(() {
          _firstEntry = null;
          _confirming = false;
        });
        _fail('Passcodes did not match. Try again.');
      }
    }
  }

  void _fail(String message) {
    HapticFeedback.mediumImpact();
    setState(() {
      _entry = '';
      _error = message;
    });
  }

  String get _title {
    if (widget.mode == PasscodeMode.verify) return 'Enter Passcode';
    return _confirming ? 'Confirm Passcode' : 'Set a New Passcode';
  }

  @override
  Widget build(BuildContext context) {
    final canPop = widget.mode == PasscodeMode.create;
    return Scaffold(
      appBar: canPop ? AppBar(title: const Text('Passcode')) : null,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            children: [
              const Spacer(),
              Icon(
                widget.mode == PasscodeMode.verify ? Icons.lock_rounded : Icons.lock_open_rounded,
                size: 48,
                color: AppColors.primary,
              ),
              const SizedBox(height: 16),
              Text(_title, style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 8),
              Text(
                'Enter $_len digits',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 28),
              _Dots(length: _len, filled: _entry.length, error: _error != null),
              const SizedBox(height: 16),
              SizedBox(
                height: 22,
                child: _error != null
                    ? Text(_error!, style: const TextStyle(color: AppColors.error))
                    : null,
              ),
              const Spacer(),
              PasscodeKeypad(onDigit: _onKey, onBackspace: _onBackspace),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}

class _Dots extends StatelessWidget {
  const _Dots({required this.length, required this.filled, required this.error});

  final int length;
  final int filled;
  final bool error;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(length, (i) {
        final active = i < filled;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          margin: const EdgeInsets.symmetric(horizontal: 10),
          width: 18,
          height: 18,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: active ? (error ? AppColors.error : AppColors.primary) : Colors.transparent,
            border: Border.all(
              color: error ? AppColors.error : AppColors.primary,
              width: 1.8,
            ),
          ),
        );
      }),
    );
  }
}
