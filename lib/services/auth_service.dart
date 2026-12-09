import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

class AuthService {
  static final GoogleSignIn _googleSignIn = GoogleSignIn.instance;
  static final Future<void> _googleInicializado = _googleSignIn.initialize();

  bool get _isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  FirebaseAuth get _auth => FirebaseAuth.instance;
  Stream<User?> get usuarios => _auth.userChanges();

  Future<void> entrar(String email, String senha) async {
    await _auth.signInWithEmailAndPassword(email: email.trim(), password: senha);
  }
  Future<void> cadastrar(String nome, String email, String senha) async {
    final cred = await _auth.createUserWithEmailAndPassword(
      email: email.trim(), password: senha,
    );
    await cred.user!.updateDisplayName(nome.trim());
  }
  Future<void> recuperar(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (e) {
      if (e.code != 'user-not-found') rethrow;
    }
  }
  Future<void> entrarGoogle() async {
    final provider = GoogleAuthProvider();
    if (kIsWeb) {
      await _auth.signInWithPopup(provider);
      return;
    }

    if (_isAndroid) {
      await _googleInicializado;
      try {
        final conta = await _googleSignIn.authenticate();
        final idToken = conta.authentication.idToken;
        if (idToken == null) {
          throw FirebaseAuthException(
            code: 'missing-id-token',
            message: 'Não foi possível autenticar com Google.',
          );
        }
        final credential = GoogleAuthProvider.credential(idToken: idToken);
        await _auth.signInWithCredential(credential);
      } on GoogleSignInException catch (e) {
        if (e.code == GoogleSignInExceptionCode.canceled) return;
        rethrow;
      }
      return;
    }

    await _auth.signInWithProvider(provider);
  }

  Future<void> sair() async {
    try {
      if (_isAndroid &&
          (_auth.currentUser?.providerData.any(
                (provider) => provider.providerId == 'google.com',
              ) ??
              false)) {
        await _googleInicializado;
        await _googleSignIn.signOut();
      }
    } finally {
      await _auth.signOut();
    }
  }
}
