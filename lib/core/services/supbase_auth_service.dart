import 'dart:developer';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../errors/exceptions.dart';

class SupabaseAuthService {
  final _auth = Supabase.instance.client.auth;

  User? get currentUser => _auth.currentUser;

  Future<User> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _auth.signInWithPassword(
        email: email,
        password: password,
      );
      return response.user!;
    } on AuthException catch (e) {
      log('AuthException in signInWithEmailAndPassword: ${e.message}');
      if (e.message.contains('Invalid login credentials')) {
        throw CustomException(
          message:
              'لا يوجد حساب بهذا البريد الإلكتروني أو كلمة المرور غير صحيحة',
        );
      } else if (e.message.contains('network')) {
        throw CustomException(
          message:
              'لا يوجد اتصال بالإنترنت. يرجى التحقق من اتصالك والمحاولة مرة أخرى',
        );
      } else {
        throw CustomException(
          message:
              ' حدث خطأ غير متوقع أثناء تسجيل الدخول. يرجى المحاولة مرة أخرى',
        );
      }
    } catch (e) {
      log('Exception in signInWithEmailAndPassword: ${e.toString()}');
      throw CustomException(
        message: 'حدث خطأ غير متوقع أثناء تسجيل الدخول. يرجى المحاولة مرة أخرى',
      );
    }
  }

  bool isUserLoggedIn() {
    return currentUser != null;
  }

  Future<void> resetPasswordForEmail(String email) async {
    try {
      await _auth.resetPasswordForEmail(email);
    } on AuthException catch (e) {
      log(
        'AuthException in resetPasswordForEmail',
        error:
            'code=${e.code}, statusCode=${e.statusCode}, message=${e.message}',
      );
      final message = switch (e.code) {
        'over_email_send_rate_limit' =>
          'تم طلب روابط كثيرة مؤخرًا. انتظر قليلًا ثم حاول مرة أخرى.',
        'email_provider_disabled' =>
          'إرسال البريد معطّل في إعدادات Supabase Auth.',
        'captcha_failed' =>
          'تعذر التحقق الأمني لطلب إرسال البريد. راجع إعداد CAPTCHA في Supabase.',
        _ =>
          'رفض Supabase إرسال الرابط: ${e.message}'
              '${e.code == null ? '' : ' (${e.code})'}',
      };
      throw CustomException(message: message);
    } catch (e) {
      log('Exception in resetPasswordForEmail', error: e);
      throw CustomException(
        message: 'تعذر الاتصال بـ Supabase لإرسال الرابط: $e',
      );
    }
  }

  Future<void> signOut() async {
    try {
      await _auth.signOut();
    } catch (e) {
      log('Exception in signOut: ${e.toString()}');
      throw CustomException(message: 'SIGN_OUT_ERROR');
    }
  }
}
