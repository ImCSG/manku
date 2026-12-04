import 'package:flutter/material.dart';
import 'package:mhk_source/mhk_source.dart';
import 'package:provider/provider.dart';

import '../../state/auth_state.dart';
import '../../widgets/error_view.dart';

/// 登录页：邮箱 + 密码 + 算术验证码，走站点真实登录接口。
///
/// 登录成功后 pop(true)；「我的」页可据此刷新展示。
class AuthPage extends StatefulWidget {
  const AuthPage({super.key});

  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  late final AuthState _auth;

  final TextEditingController _email = TextEditingController();
  final TextEditingController _password = TextEditingController();
  final TextEditingController _captchaInput = TextEditingController();

  Captcha? _captcha;
  bool _captchaLoading = false;
  bool _obscurePassword = true;
  bool _submitting = false;
  String? _error;

  String? get _captchaHint {
    if (_captchaLoading) return '加载中…';
    final captcha = _captcha;
    return captcha == null ? '验证码加载失败' : captcha.text;
  }

  @override
  void initState() {
    super.initState();
    _auth = context.read<AuthState>();
    _email.text = _auth.email ?? '';
    _loadCaptcha();
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _captchaInput.dispose();
    super.dispose();
  }

  Future<void> _loadCaptcha() async {
    setState(() {
      _captchaLoading = true;
      _captchaInput.clear();
    });
    try {
      final captcha = await _auth.fetchCaptcha();
      if (!mounted) return;
      setState(() {
        _captcha = captcha;
        _captchaLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _captchaLoading = false;
        _error = describeError(error);
      });
    }
  }

  void _autoSolve() {
    final answer = _captcha?.solve();
    if (answer == null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('这道验证码算不出来，请手动输入')),
        );
      return;
    }
    setState(() => _captchaInput.text = '$answer');
  }

  Future<void> _submit() async {
    if (_submitting) return;
    FocusScope.of(context).unfocus();
    final email = _email.text.trim();
    final password = _password.text;
    final captcha = _captcha;
    final captchaInput = _captchaInput.text.trim();
    if (email.isEmpty) {
      _showError('请输入邮箱');
      return;
    }
    if (password.isEmpty) {
      _showError('请输入密码');
      return;
    }
    if (captcha == null) {
      _showError('验证码还没加载好，请稍后重试');
      return;
    }
    if (captchaInput.isEmpty) {
      _showError('请输入验证码');
      return;
    }

    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final result = await _auth.login(
        email: email,
        password: password,
        captchaId: captcha.id,
        captcha: captchaInput,
      );
      if (!mounted) return;
      if (result.success) {
        setState(() => _submitting = false);
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(
                '登录成功${_auth.nickname == null ? '' : '，欢迎 ${_auth.nickname}'}',
              ),
            ),
          );
        Navigator.of(context).pop(true);
        return;
      }
      setState(() {
        _submitting = false;
        _error = result.message.isEmpty
            ? '登录失败，请检查邮箱、密码和验证码'
            : result.message;
      });
      _loadCaptcha();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _error = describeError(error);
      });
      _loadCaptcha();
    }
  }

  void _showError(String message) {
    setState(() => _error = message);
  }

  void _showRegisterHint() {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('还没有账号？'),
        content: const Text(
          '漫库目前使用 manhuaku.com.cn 的站内账号。\n'
          '请用浏览器打开 manhuaku.com.cn 注册，注册成功后回到这里登录。',
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('知道了'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('登录')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        children: [
          const SizedBox(height: 8),
          Icon(
            Icons.account_circle_outlined,
            size: 56,
            color: scheme.primary,
          ),
          const SizedBox(height: 8),
          Text(
            '登录漫库',
            textAlign: TextAlign.center,
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '使用 manhuaku.com.cn 账号登录',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 24),
          if (_error != null) ...[
            _ErrorBanner(message: _error!),
            const SizedBox(height: 12),
          ],
          TextField(
            key: const Key('auth_email'),
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: '邮箱',
              hintText: 'you@example.com',
              prefixIcon: Icon(Icons.mail_outline),
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            key: const Key('auth_password'),
            controller: _password,
            obscureText: _obscurePassword,
            autofillHints: const [AutofillHints.password],
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              labelText: '密码',
              prefixIcon: const Icon(Icons.lock_outline),
              border: const OutlineInputBorder(),
              suffixIcon: IconButton(
                tooltip: _obscurePassword ? '显示密码' : '隐藏密码',
                icon: Icon(
                  _obscurePassword
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
                onPressed: () => setState(
                  () => _obscurePassword = !_obscurePassword,
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(child: _buildCaptchaBox(scheme, theme)),
              const SizedBox(width: 8),
              IconButton.outlined(
                tooltip: '换一道验证码',
                onPressed: _captchaLoading ? null : _loadCaptcha,
                icon: const Icon(Icons.refresh, size: 20),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextField(
                  key: const Key('auth_captcha'),
                  controller: _captchaInput,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _submit(),
                  decoration: const InputDecoration(
                    labelText: '验证码',
                    hintText: '输入计算结果',
                    prefixIcon: Icon(Icons.verified_outlined),
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton(
                onPressed: _captchaLoading ? null : _autoSolve,
                child: const Text('自动计算'),
              ),
            ],
          ),
          const SizedBox(height: 24),
          FilledButton(
            key: const Key('auth_submit'),
            onPressed: _submitting ? null : _submit,
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
            ),
            child: _submitting
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2.2),
                  )
                : const Text('登录'),
          ),
          const SizedBox(height: 10),
          Center(
            child: TextButton(
              onPressed: _submitting ? null : _showRegisterHint,
              child: const Text('还没有账号？去注册'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCaptchaBox(ColorScheme scheme, ThemeData theme) {
    return Container(
      height: 52,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest,
        borderRadius: const BorderRadius.all(Radius.circular(12)),
      ),
      child: _captchaLoading
          ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : Text(
              _captchaHint ?? '',
              style: theme.textTheme.titleMedium?.copyWith(
                letterSpacing: 2,
                fontWeight: FontWeight.w600,
                color: _captcha == null ? scheme.error : scheme.onSurface,
              ),
            ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: scheme.errorContainer,
        borderRadius: const BorderRadius.all(Radius.circular(10)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.error_outline, size: 18, color: scheme.onErrorContainer),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                fontSize: 13,
                height: 1.4,
                color: scheme.onErrorContainer,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
