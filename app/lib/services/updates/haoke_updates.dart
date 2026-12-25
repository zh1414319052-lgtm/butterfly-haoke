import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'update_manifest.dart';
import 'update_service.dart';

class _PreferenceStore implements UpdateStore {
  _PreferenceStore(this.preferences);
  final SharedPreferences preferences;

  @override
  String? read(String key) => preferences.getString(key);

  @override
  Future<void> write(String key, String value) async {
    if (!await preferences.setString(key, value)) {
      throw StateError('Update state unavailable');
    }
  }
}

class HaokeUpdates {
  HaokeUpdates._();
  static final instance = HaokeUpdates._();

  static const softwareId = '7a318e019c7da837';
  static const stableApplicationId = 'dev.linwood.butterfly.nightly';
  static const qaApplicationId = 'dev.linwood.butterfly.nightly.qa';
  static const stableCertificate =
      '2634cbd6f8e2b791b666fef1cde457f95662387ea292320c69f9a56dfc33dc01';
  static const keyId = 'haoke-updates-000ef7a45a5a58d5';
  static const publicKey = '+8cSV1C+t+6GipgPi3a2zjZ4T3W/Z+tZDKzzO4tQXOY=';
  static const _channel = MethodChannel('linwood.dev/butterfly');

  Future<UpdateService?>? _service;

  static bool get enabled => !kIsWeb && Platform.isAndroid;

  Future<UpdateService?> service() async {
    final pending = _service ??= _create();
    final result = await pending;
    // A transient platform initialization failure must not disable checking
    // until the next process restart.
    if (result == null && identical(_service, pending)) _service = null;
    return result;
  }

  Future<UpdateService?> _create() async {
    if (!enabled) return null;
    try {
      String applicationId = '';
      int? versionCode;
      String certificate = '';
      int? sdk;
      List<String> abis = const [];

      try {
        final native = await _channel.invokeMapMethod<String, dynamic>(
          'getHaokeUpdateIdentity',
        );
        if (native != null) {
          applicationId = (native['applicationId'] as String?) ?? '';
          versionCode = native['versionCode'] as int?;
          certificate = ((native['certificateSha256'] as String?) ?? '')
              .toLowerCase();
          sdk = native['sdk'] as int?;
          final rawAbis = native['abis'];
          if (rawAbis is List) {
            abis = rawAbis.whereType<String>().toList();
          }
        }
      } catch (_) {
        // Fallback to Flutter plugins if native bridge is unavailable.
      }

      if (applicationId.isEmpty ||
          versionCode == null ||
          certificate.isEmpty ||
          sdk == null ||
          abis.isEmpty) {
        final package = await PackageInfo.fromPlatform();
        final device = await DeviceInfoPlugin().androidInfo;
        applicationId = applicationId.isEmpty
            ? package.packageName
            : applicationId;
        versionCode ??= int.tryParse(package.buildNumber);
        certificate = certificate.isEmpty
            ? package.buildSignature.toLowerCase()
            : certificate;
        sdk ??= device.version.sdkInt;
        if (abis.isEmpty) abis = device.supportedAbis;
      }

      final channel = switch (applicationId) {
        stableApplicationId => 'stable',
        qaApplicationId => 'qa',
        _ => null,
      };
      if (channel == null ||
          versionCode == null ||
          versionCode <= 0 ||
          !RegExp(r'^[a-f0-9]{64}$').hasMatch(certificate) ||
          (channel == 'stable' && certificate != stableCertificate)) {
        return null;
      }

      final prefs = await SharedPreferences.getInstance();
      final identity = UpdateIdentity(
        softwareId: softwareId,
        applicationId: applicationId,
        channel: channel,
        versionCode: versionCode,
        certificateSha256: certificate,
        sdk: sdk,
        abis: abis,
      );
      return UpdateService(
        identity: identity,
        verifier: UpdateManifestVerifier(
          {keyId: base64Decode(publicKey)},
          expectedSoftwareId: softwareId,
        ),
        store: _PreferenceStore(prefs),
        fetch: (token) => fetchManifest(identity, token),
      );
    } catch (_) {
      return null;
    }
  }

  static Future<List<int>> fetchManifest(
    UpdateIdentity identity,
    UpdateCancellation token,
  ) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
    token.onCancel = () => client.close(force: true);
    if (token.isCancelled) {
      client.close(force: true);
      throw const HttpException('Cancelled');
    }
    final timeout = Timer(
      const Duration(seconds: 12),
      () => client.close(force: true),
    );
    try {
      final url = Uri.https(
        'haoke.org',
        '/api/client-updates/v1/${identity.applicationId}/${identity.channel}',
      );
      final request = await client.getUrl(url);
      request.followRedirects = false;
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      // No user/device identifier, account token or document metadata is sent.
      final response = await request.close();
      if (response.statusCode != 200 ||
          response.contentLength > UpdateManifestVerifier.maxEnvelopeBytes ||
          response.headers.contentType?.mimeType != 'application/json') {
        throw const HttpException('Update service unavailable');
      }
      final bytes = <int>[];
      await for (final chunk in response) {
        if (token.isCancelled ||
            bytes.length + chunk.length >
                UpdateManifestVerifier.maxEnvelopeBytes) {
          throw const HttpException('Update response rejected');
        }
        bytes.addAll(chunk);
      }
      return bytes;
    } finally {
      timeout.cancel();
      token.onCancel = null;
      client.close(force: true);
    }
  }
}
