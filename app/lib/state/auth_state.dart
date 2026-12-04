import 'package:flutter/foundation.dart';
import 'package:mhk_source/mhk_source.dart';

import '../storage/library_store.dart';

/// 站内账号登录态：保存 cookie 与昵称，供「我的」页展示。
/// 登录走 manhuaku.com.cn 真实接口（邮箱 + 密码 + 算术验证码）。
class AuthState extends ChangeNotifier {
  AuthState({required ManhuakuExtras api, required LibraryStore store})
      : _api = api,
        _store = store;

  final ManhuakuExtras _api;
  final LibraryStore _store;

  bool ready = false;
  String? email;
  String? nickname;
  String? _cookie;

  bool get isLoggedIn => _cookie != null && _cookie!.isNotEmpty;

  Future<void> init() async {
    final session = await _store.loadSession();
    if (session != null) {
      email = session['email'];
      nickname = session['nickname'];
      _cookie = session['cookie'];
    }
    ready = true;
    notifyListeners();
  }

  Future<LoginResult> login({
    required String email,
    required String password,
    required String captchaId,
    required String captcha,
  }) async {
    final result = await _api.login(
      email: email,
      password: password,
      captchaId: captchaId,
      captcha: captcha,
    );
    if (result.success) {
      final nick = email.split('@').first;
      this.email = email;
      nickname = nick;
      _cookie = result.cookies;
      await _store.saveSession({
        'email': email,
        'nickname': nick,
        'cookie': result.cookies,
      });
      notifyListeners();
    }
    return result;
  }

  Future<void> logout() async {
    _cookie = null;
    email = null;
    nickname = null;
    await _store.clearSession();
    notifyListeners();
  }

  Future<Captcha> fetchCaptcha() => _api.captcha();

  /// 注册：成功不自动登录，由 UI 提示后切回登录表单。
  Future<LoginResult> register({
    required String nickname,
    required String email,
    required String password,
  }) =>
      _api.register(nickname: nickname, email: email, password: password);
}
