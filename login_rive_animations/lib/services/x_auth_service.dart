import 'dart:convert';
import 'dart:math';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

class XUserProfile {
  final String id;
  final String name;
  final String username;
  final String? photoUrl;

  const XUserProfile({
    required this.id,
    required this.name,
    required this.username,
    this.photoUrl,
  });
}

class XAuthService {
  static const MethodChannel _channel =
      MethodChannel('com.example.login_rive_animations/x_oauth');

  static const String _clientId = 'TnlOd0w4ZVA0R3lkT1VYS0VCUFk6MTpjaQ';
  static const String _redirectUri = 'loginbear://callback';

  static XUserProfile? currentUser;

  static void signOut() {
    currentUser = null;
  }

  static String _randomUrlSafeString(int length) {
    const chars =
        'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~';
    final rand = Random.secure();
    return List.generate(length, (_) => chars[rand.nextInt(chars.length)])
        .join();
  }

  static Future<XUserProfile?> signInWithX() async {
    final state = _randomUrlSafeString(32);
    final codeVerifier = _randomUrlSafeString(64);
    final codeChallenge = await _channel.invokeMethod<String>(
      'sha256Base64Url',
      {'input': codeVerifier},
    );

    if (codeChallenge == null || codeChallenge.isEmpty) {
      throw Exception('No se pudo generar el código PKCE');
    }

    final query = {
      'response_type': 'code',
      'client_id': _clientId,
      'redirect_uri': _redirectUri,
      'scope': 'users.read tweet.read',
      'state': state,
      'code_challenge': codeChallenge,
      'code_challenge_method': 'S256',
    }.entries
        .map((e) => '${Uri.encodeComponent(e.key)}=${Uri.encodeComponent(e.value)}')
        .join('&');

    final authUrl = 'https://x.com/i/oauth2/authorize?$query';

    final callbackUrl = await _channel.invokeMethod<String>(
      'startAuth',
      {'url': authUrl},
    );

    if (callbackUrl == null || callbackUrl.isEmpty) {
      return null;
    }

    final callbackUri = Uri.parse(callbackUrl);
    final error = callbackUri.queryParameters['error'];
    if (error != null) {
      throw Exception(
        callbackUri.queryParameters['error_description'] ?? error,
      );
    }

    final returnedState = callbackUri.queryParameters['state'];
    final code = callbackUri.queryParameters['code'];
    if (returnedState != state || code == null || code.isEmpty) {
      throw Exception('Respuesta de autorización de X inválida');
    }

    final tokenResponse = await http.post(
      Uri.parse('https://api.x.com/2/oauth2/token'),
      headers: {'Content-Type': 'application/x-www-form-urlencoded'},
      body: {
        'grant_type': 'authorization_code',
        'code': code,
        'client_id': _clientId,
        'redirect_uri': _redirectUri,
        'code_verifier': codeVerifier,
      },
    );

    if (tokenResponse.statusCode != 200) {
      throw Exception(
        'Error al obtener token de X (${tokenResponse.statusCode}): ${tokenResponse.body}',
      );
    }

    final tokenData = jsonDecode(tokenResponse.body) as Map<String, dynamic>;
    final accessToken = tokenData['access_token']?.toString();
    if (accessToken == null || accessToken.isEmpty) {
      throw Exception('X no devolvió un token de acceso válido');
    }

    XUserProfile profile = XUserProfile(
      id: accessToken.length > 10 ? accessToken.substring(0, 10) : accessToken,
      name: 'Usuario de X',
      username: 'Cuenta verificada de X',
    );

    try {
      final meResponse = await http.get(
        Uri.parse('https://api.x.com/2/users/me?user.fields=profile_image_url'),
        headers: {'Authorization': 'Bearer $accessToken'},
      );
      if (meResponse.statusCode == 200) {
        final body = jsonDecode(meResponse.body) as Map<String, dynamic>;
        final data = body['data'] as Map<String, dynamic>?;
        if (data != null) {
          profile = XUserProfile(
            id: data['id']?.toString() ?? profile.id,
            name: data['name']?.toString() ?? profile.name,
            username: data['username'] != null
                ? '@${data['username']}'
                : profile.username,
            photoUrl: data['profile_image_url']?.toString(),
          );
        }
      }
    } catch (_) {}

    currentUser = profile;
    return profile;
  }
}
