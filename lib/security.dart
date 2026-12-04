import 'package:flutter/material.dart';

import 'data/store.dart';
import 'design.dart';
import 'forms.dart';

class LockStatus {
  const LockStatus({
    this.enabled = false,
    this.biometric = false,
    this.supported = false,
  });
  final bool enabled;
  final bool biometric;
  final bool supported;

  static Future<LockStatus> read() async {
    final map =
        await campusPlatform.invokeMapMethod<String, bool>('lockState') ?? {};
    return LockStatus(
      enabled: map['enabled'] ?? false,
      biometric: map['biometric'] ?? false,
      supported: map['supported'] ?? false,
    );
  }
}

String lockMessage(BuildContext context, String? status) => switch (status) {
  'wrong' => context.tr('پین درست نیست.', 'Incorrect PIN.'),
  'wait' => context.tr(
    'تعداد تلاش‌ها زیاد است. ۳۰ ثانیه صبر کنید.',
    'Too many attempts. Wait 30 seconds.',
  ),
  'unsupported' => context.tr(
    'ابتدا اثر انگشت یا زیست‌سنجی را در تنظیمات دستگاه فعال کنید.',
    'Enroll a fingerprint or another supported biometric in Android settings.',
  ),
  _ => context.tr('قفل محلی در دسترس نیست.', 'Local lock is unavailable.'),
};

class LockScreen extends StatefulWidget {
  const LockScreen({required this.status, required this.onUnlock, super.key});
  final LockStatus status;
  final VoidCallback onUnlock;

  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen> {
  String pin = '';
  String? feedback;
  bool busy = false;

  Future<void> digit(int number) async {
    if (busy || pin.length >= 4) return;
    setState(() {
      pin += number.toString();
      feedback = null;
    });
    if (pin.length != 4) return;
    final value = pin;
    setState(() => busy = true);
    String? status;
    try {
      status = await campusPlatform.invokeMethod<String>('verifyPin', {
        'pin': value,
      });
    } catch (_) {
      status = null;
    }
    if (!mounted) return;
    if (status == 'ok') {
      widget.onUnlock();
    } else {
      setState(() {
        pin = '';
        busy = false;
        feedback = lockMessage(context, status);
      });
    }
  }

  Future<void> biometric() async {
    setState(() => busy = true);
    final title = context.tr('ورود به کمپس‌لایف', 'Unlock CampusLife');
    final cancel = context.tr('استفاده از پین', 'Use PIN');
    try {
      final opened = await campusPlatform.invokeMethod<bool>(
        'verifyBiometric',
        {'title': title, 'cancel': cancel},
      );
      if (mounted && opened == true) widget.onUnlock();
    } catch (_) {
      if (mounted) setState(() => feedback = lockMessage(context, null));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Image.asset(campusLogo, width: 76, height: 76),
                const SizedBox(height: 8),
                Text(
                  context.tr('ورود به کمپس‌لایف', 'Unlock CampusLife'),
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                Text(
                  context.tr(
                    'پین ۴ رقمی را وارد کنید',
                    'Enter your four-digit PIN',
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  textDirection: TextDirection.ltr,
                  children: [
                    for (var index = 0; index < 4; index++)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 7),
                        child: Icon(
                          pin.length > index
                              ? Icons.circle
                              : Icons.circle_outlined,
                          size: 15,
                          color: scheme.primary,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                if (feedback != null)
                  Text(
                    feedback!,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: scheme.error),
                  ),
                const SizedBox(height: 12),
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: Column(
                    children: [
                      for (final row in [
                        [1, 2, 3],
                        [4, 5, 6],
                        [7, 8, 9],
                        [-2, 0, -1],
                      ])
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              for (final value in row)
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                  ),
                                  child: SizedBox(
                                    width: 62,
                                    height: 56,
                                    child: switch (value) {
                                      -2 => const SizedBox.shrink(),
                                      -1 => IconButton(
                                        tooltip: context.tr(
                                          'پاک کردن رقم',
                                          'Delete digit',
                                        ),
                                        onPressed: busy || pin.isEmpty
                                            ? null
                                            : () => setState(
                                                () => pin = pin.substring(
                                                  0,
                                                  pin.length - 1,
                                                ),
                                              ),
                                        icon: const Icon(
                                          Icons.backspace_outlined,
                                        ),
                                      ),
                                      _ => OutlinedButton(
                                        style: OutlinedButton.styleFrom(
                                          padding: EdgeInsets.zero,
                                          shape: const CircleBorder(),
                                        ),
                                        onPressed: busy
                                            ? null
                                            : () => digit(value),
                                        child: Text(
                                          context.digits(value),
                                          style: const TextStyle(
                                            fontSize: 20,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                    },
                                  ),
                                ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
                if (widget.status.biometric && widget.status.supported)
                  OutlinedButton.icon(
                    onPressed: busy ? null : biometric,
                    icon: const Icon(Icons.fingerprint),
                    label: Text(
                      context.tr('ورود با اثر انگشت', 'Unlock with biometrics'),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class SecuritySettingsPage extends StatefulWidget {
  const SecuritySettingsPage({super.key});

  @override
  State<SecuritySettingsPage> createState() => _SecuritySettingsPageState();
}

class _SecuritySettingsPageState extends State<SecuritySettingsPage> {
  late Future<LockStatus> status = LockStatus.read();

  Future<void> configure(String mode, LockStatus current) async {
    await openCampusForm(
      context,
      PinForm(mode: mode, configured: current.enabled),
    );
    if (mounted) setState(() => status = LockStatus.read());
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: CampusTitle(context.tr('امنیت و ورود', 'App lock and security')),
    ),
    body: FutureBuilder<LockStatus>(
      future: status,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return CampusList(
            children: [CampusEmpty(title: lockMessage(context, null))],
          );
        }
        final current = snapshot.data;
        if (current == null) {
          return const Center(child: CircularProgressIndicator());
        }
        return CampusList(
          children: [
            CampusCard(
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const IconTile(Icons.pin_outlined),
                title: Text(context.tr('قفل با پین', 'PIN lock')),
                subtitle: Text(
                  current.enabled
                      ? context.tr('فعال', 'Enabled')
                      : context.tr('خاموش', 'Off'),
                ),
                trailing: const Icon(Icons.edit_outlined),
                onTap: () => configure('pin', current),
              ),
            ),
            CampusCard(
              child: SwitchListTile(
                contentPadding: EdgeInsets.zero,
                secondary: const IconTile(Icons.fingerprint),
                title: Text(
                  context.tr('ورود با اثر انگشت', 'Biometric unlock'),
                ),
                subtitle: Text(
                  !current.supported
                      ? context.tr(
                          'زیست‌سنجی ثبت‌شده در دستگاه موجود نیست.',
                          'No supported biometrics are enrolled.',
                        )
                      : !current.enabled
                      ? context.tr(
                          'ابتدا یک پین تنظیم کنید.',
                          'Set a PIN first.',
                        )
                      : context.tr(
                          'احراز هویت دستگاه',
                          'Android authentication',
                        ),
                ),
                value: current.biometric && current.supported,
                onChanged: current.enabled && current.supported
                    ? (value) =>
                          configure(value ? 'enable' : 'disable', current)
                    : null,
              ),
            ),
            if (current.enabled)
              OutlinedButton.icon(
                onPressed: () => configure('remove', current),
                icon: const Icon(Icons.lock_open),
                label: Text(
                  context.tr('خاموش کردن قفل محلی', 'Turn off app lock'),
                ),
              ),
          ],
        );
      },
    ),
  );
}

class PinForm extends StatefulWidget {
  const PinForm({required this.mode, required this.configured, super.key});
  final String mode;
  final bool configured;

  @override
  State<PinForm> createState() => _PinFormState();
}

class _PinFormState extends State<PinForm> {
  String current = '';
  String next = '';
  String repeat = '';
  String? error;

  TextFormField field(String label, ValueChanged<String> onSave) =>
      TextFormField(
        decoration: InputDecoration(labelText: label),
        obscureText: true,
        maxLength: 4,
        keyboardType: TextInputType.number,
        validator: (value) =>
            RegExp(r'^[0-9]{4}$').hasMatch(asciiDigits(value ?? ''))
            ? null
            : context.tr('چهار رقم وارد کنید.', 'Enter four digits.'),
        onSaved: (value) => onSave(asciiDigits(value!)),
      );

  @override
  Widget build(BuildContext context) {
    final editing = widget.mode == 'pin';
    final removing = widget.mode == 'remove';
    return CampusForm(
      title: editing
          ? context.tr('تنظیم پین', 'Set PIN')
          : removing
          ? context.tr('خاموش کردن قفل', 'Turn off app lock')
          : context.tr('تأیید پین', 'Confirm your PIN'),
      fields: [
        if (widget.configured)
          field(
            context.tr('پین فعلی', 'Current PIN'),
            (value) => current = value,
          ),
        if (editing) ...[
          field(context.tr('پین جدید', 'New PIN'), (value) => next = value),
          field(
            context.tr('تکرار پین جدید', 'Repeat new PIN'),
            (value) => repeat = value,
          ),
        ],
        if (error != null)
          Text(
            error!,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
      ],
      save: () async {
        if (editing && next != repeat) {
          setState(
            () => error = context.tr(
              'دو پین یکسان نیستند.',
              'The PINs do not match.',
            ),
          );
          return false;
        }
        String? status;
        try {
          status = editing || removing
              ? await campusPlatform.invokeMethod<String>('configurePin', {
                  'current': current,
                  'next': editing ? next : null,
                })
              : await campusPlatform.invokeMethod<String>(
                  'configureBiometrics',
                  {'active': widget.mode == 'enable', 'pin': current},
                );
        } catch (_) {
          status = null;
        }
        if (!mounted) return false;
        if (status == 'ok') return true;
        setState(() => error = lockMessage(context, status));
        return false;
      },
    );
  }
}
