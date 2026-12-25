import 'dart:convert';

import 'package:crypto/crypto.dart' as hashes;
import 'package:cryptography_plus/cryptography_plus.dart';

class UpdateValidationException implements Exception {
  const UpdateValidationException();
}

class UpdateIdentity {
  const UpdateIdentity({
    required this.softwareId,
    required this.applicationId,
    required this.channel,
    required this.versionCode,
    required this.certificateSha256,
    required this.sdk,
    required this.abis,
  });

  final String softwareId;
  final String applicationId;
  final String channel;
  final int versionCode;
  final String certificateSha256;
  final int sdk;
  final List<String> abis;

  String get storageKey =>
      'haoke_updates_v1.$softwareId.$applicationId.$channel.${certificateSha256.substring(0, 12)}';
}

class UpdateRelease {
  UpdateRelease._(
    this.releaseId,
    this.softwareId,
    this.versionCode,
    this.versionName,
    this.publishedAt,
    Map<String, String> notes,
    this.pageUrl,
    this.apkSha256,
    this.certificateSha256,
    this.sizeBytes,
    this.minSdk,
    List<String> abis,
  ) : notes = Map.unmodifiable(notes),
      abis = List.unmodifiable(abis);

  final String releaseId;
  final String softwareId;
  final int versionCode;
  final String versionName;
  final DateTime publishedAt;
  final Map<String, String> notes;
  final Uri pageUrl;
  final String apkSha256;
  final String certificateSha256;
  final int sizeBytes;
  final int minSdk;
  final List<String> abis;

  bool isCompatible(UpdateIdentity identity) =>
      identity.sdk >= minSdk && abis.any(identity.abis.contains);

  List<Object> get _content => [
    releaseId,
    softwareId,
    versionCode,
    versionName,
    publishedAt.toIso8601String(),
    notes['zh']!,
    notes['en']!,
    pageUrl.toString(),
    apkSha256,
    certificateSha256,
    sizeBytes,
    minSdk,
    [...abis]..sort(),
  ];
}

class UpdateManifest {
  UpdateManifest._(this.revision, this.status, this.expiresAt, this.release);

  final int revision;
  final String status;
  final DateTime expiresAt;
  final UpdateRelease? release;

  /// Ignore renewed issuedAt/expiresAt, but forbid different content at one revision.
  String get contentDigest => hashes.sha256
      .convert(utf8.encode(jsonEncode([status, release?._content])))
      .toString();
}

class UpdateManifestVerifier {
  UpdateManifestVerifier(
    Map<String, List<int>> keys, {
    this.expectedSoftwareId = '7a318e019c7da837',
  }) : _keys = Map.unmodifiable(
         keys.map((id, bytes) => MapEntry(id, List<int>.unmodifiable(bytes))),
       );

  final Map<String, List<int>> _keys;
  final String expectedSoftwareId;

  static const maxEnvelopeBytes = 65536;
  static const maxPayloadBytes = 32768;
  static final _slug = RegExp(r'^[A-Za-z0-9][A-Za-z0-9_-]{0,79}$');
  static final _hash = RegExp(r'^[a-f0-9]{64}$');
  static const _abis = {'arm64-v8a', 'armeabi-v7a', 'x86', 'x86_64'};

  Future<UpdateManifest> verify(
    List<int> envelopeBytes, {
    required UpdateIdentity identity,
    required DateTime now,
  }) async {
    try {
      _require(envelopeBytes.length <= maxEnvelopeBytes);
      final envelope = _map(jsonDecode(utf8.decode(envelopeBytes)));
      _require(envelope['algorithm'] == 'Ed25519');
      final key = _keys[envelope['keyId']];
      _require(key != null && key.length == 32);
      final bytes = _base64(envelope['payload'], maxPayloadBytes);
      final signature = _base64(envelope['signature'], 64);
      _require(signature.length == 64);
      final validSig = await Ed25519().verify(
        bytes,
        signature: Signature(
          signature,
          publicKey: SimplePublicKey(key!, type: KeyPairType.ed25519),
        ),
      );
      _require(validSig);

      final p = _map(jsonDecode(utf8.decode(bytes)));
      _require(p['schemaVersion'] == 1 && p['schemaVersion'] is int);
      _require(
        p['applicationId'] == identity.applicationId &&
            p['channel'] == identity.channel,
      );
      _require(
        (identity.applicationId == 'dev.linwood.butterfly.nightly' &&
                identity.channel == 'stable') ||
            (identity.applicationId == 'dev.linwood.butterfly.nightly.qa' &&
                identity.channel == 'qa'),
      );
      final revision = _integer(p['revision']);
      final issued = _date(p['issuedAt']);
      final expires = _date(p['expiresAt']);
      _require(
        !issued.isAfter(now.add(const Duration(minutes: 5))) &&
            expires.isAfter(now) &&
            expires.isAfter(issued) &&
            expires.difference(issued) <= const Duration(hours: 48),
      );
      final status = p['status'];
      _require(
        status == 'published' || status == 'withdrawn' || status == 'none',
      );
      UpdateRelease? release;
      if (status == 'published') {
        _require(revision > 0);
        final r = _map(p['release']);
        final id = _text(r['releaseId'], 80);
        final softwareId = _text(r['softwareId'], 80);
        _require(
          _slug.hasMatch(id) &&
              _slug.hasMatch(softwareId) &&
              softwareId == expectedSoftwareId &&
              softwareId == identity.softwareId,
        );
        final url = Uri.parse(_text(r['pageUrl'], 512));
        _require(
          url.scheme == 'https' &&
              (url.host == 'haoke.org' || url.host == 'www.haoke.org') &&
              !url.hasPort &&
              url.userInfo.isEmpty &&
              !url.hasQuery &&
              !url.hasFragment &&
              url.path == '/software/$softwareId/releases/$id',
        );
        final notes = _map(r['notes']);
        final certificate = _text(r['certificateSha256'], 64).toLowerCase();
        final apkHash = _text(r['apkSha256'], 64).toLowerCase();
        _require(
          _hash.hasMatch(certificate) &&
              _hash.hasMatch(apkHash) &&
              certificate == identity.certificateSha256.toLowerCase(),
        );
        final abis = r['abis'];
        _require(abis is List && abis.isNotEmpty && abis.length <= 4);
        final abiList = (abis as List)
            .map<String>((value) => _text(value, 20))
            .toList();
        _require(
          abiList.every(_abis.contains) &&
              abiList.toSet().length == abiList.length,
        );
        final publishedAt = _date(r['publishedAt']);
        _require(!publishedAt.isAfter(issued.add(const Duration(minutes: 5))));
        release = UpdateRelease._(
          id,
          softwareId,
          _integer(r['versionCode'], min: 1),
          _text(r['versionName'], 80),
          publishedAt,
          {'zh': _text(notes['zh'], 4000), 'en': _text(notes['en'], 4000)},
          url,
          apkHash,
          certificate,
          _integer(r['sizeBytes'], min: 1),
          _integer(r['minSdk'], min: 21),
          abiList,
        );
      } else {
        _require(p['release'] == null);
      }
      return UpdateManifest._(revision, status as String, expires, release);
    } catch (_) {
      // Never propagate response bodies, paths, URLs or crypto exception details.
      throw const UpdateValidationException();
    }
  }

  static void _require(bool valid) {
    if (!valid) throw const UpdateValidationException();
  }

  static Map<String, dynamic> _map(dynamic value) {
    _require(value is Map<String, dynamic>);
    return value as Map<String, dynamic>;
  }

  static String _text(dynamic value, int max) {
    _require(value is String && value.isNotEmpty && value.length <= max);
    return value as String;
  }

  static int _integer(dynamic value, {int min = 0}) {
    _require(value is int && value >= min && value <= 9007199254740991);
    return value as int;
  }

  static DateTime _date(dynamic value) {
    final text = _text(value, 32);
    _require(
      RegExp(
        r'^\d{4}-\d\d-\d\dT\d\d:\d\d:\d\d(?:\.\d{1,6})?Z$',
      ).hasMatch(text),
    );
    final date = DateTime.parse(text);
    // DateTime.parse normalizes out-of-range components; reject those too.
    _require(date.toIso8601String().substring(0, 19) == text.substring(0, 19));
    return date;
  }

  static List<int> _base64(dynamic value, int max) {
    final text = _text(value, ((max + 2) ~/ 3) * 4);
    final bytes = base64Decode(text);
    _require(bytes.length <= max && base64Encode(bytes) == text);
    return bytes;
  }
}
