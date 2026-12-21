import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:image/image.dart' as img;

import '../network/resilient_api_client.dart';
import '../services/supabase_service.dart';

/// The person's full profile. Other people only ever see the name, picture and
/// university, and only on a mentor's replies.
class ProfileDetails {
  final String? displayName;
  final String? email;
  final String? phone;
  final String? whatsapp;
  final String? avatarUrl;
  final String? university;
  final List<String> subjects;
  final String? dateOfBirth;
  final String? studentId;
  final String? address;

  /// Fields still empty, by their server name.
  final List<String> missing;

  const ProfileDetails({
    this.displayName,
    this.email,
    this.phone,
    this.whatsapp,
    this.avatarUrl,
    this.university,
    this.subjects = const [],
    this.dateOfBirth,
    this.studentId,
    this.address,
    this.missing = const [],
  });

  static List<String> _strings(Object? raw) =>
      (raw as List? ?? const []).map((e) => e.toString()).toList();

  factory ProfileDetails.fromJson(Map<String, dynamic> json) => ProfileDetails(
        displayName: json['displayName'] as String?,
        email: json['email'] as String?,
        phone: json['phone'] as String?,
        whatsapp: json['whatsapp'] as String?,
        avatarUrl: json['avatarUrl'] as String?,
        university: json['university'] as String?,
        subjects: _strings(json['subjects']),
        dateOfBirth: json['dateOfBirth'] as String?,
        studentId: json['studentId'] as String?,
        address: json['address'] as String?,
        missing: _strings(json['missing']),
      );
}

class ProfileApiException implements Exception {
  final String message;
  const ProfileApiException(this.message);

  @override
  String toString() => message;
}

/// Turns any phone photo into a small square JPEG, or null if it isn't a picture.
Uint8List? squareProfileJpeg(Uint8List bytes, {int size = 320}) {
  img.Image? decoded;
  try {
    decoded = img.decodeImage(bytes);
  } catch (_) {}
  if (decoded == null) return null;
  // Phones store the rotation separately, and it is lost with the metadata.
  final square = img.copyResizeCropSquare(img.bakeOrientation(decoded),
      size: size, interpolation: img.Interpolation.average);
  // JPEG has no transparency: see-through parts would turn black.
  final flat = img.Image(width: size, height: size)
    ..clear(img.ColorRgb8(255, 255, 255));
  return img.encodeJpg(img.compositeImage(flat, square), quality: 85);
}

class ProfileDetailsRepository {
  const ProfileDetailsRepository();

  static const _path = '/api/v2/me/details';

  Map<String, String> _headers([String type = 'application/json']) {
    final token = SupabaseService().currentAccessToken;
    return {
      'Content-Type': type,
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
  }

  Map<String, dynamic> _ok(http.Response? res) {
    if (res == null) {
      throw const ProfileApiException(
          'You seem to be offline. Check your connection and try again.');
    }
    Map<String, dynamic> data = const {};
    try {
      data = jsonDecode(res.body) as Map<String, dynamic>;
    } catch (_) {}
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw ProfileApiException(data['message']?.toString() ??
          'Something went wrong. Please try again.');
    }
    return data;
  }

  Future<ProfileDetails> fetch() async {
    final res = await ResilientApiClient().getWithFallback(_path,
        headers: _headers(), timeout: const Duration(seconds: 8));
    return ProfileDetails.fromJson(_ok(res));
  }

  /// Changes only the fields sent; null empties one.
  Future<ProfileDetails> save(Map<String, Object?> changes) async {
    final res = await ResilientApiClient().putWithFallback(_path,
        headers: _headers(),
        timeout: const Duration(seconds: 10),
        body: jsonEncode(changes));
    return ProfileDetails.fromJson(_ok(res));
  }

  Future<String> savePhoto(Uint8List jpeg) async {
    final res = await ResilientApiClient().putWithFallback('/api/v2/me/avatar',
        headers: _headers('image/jpeg'),
        timeout: const Duration(seconds: 20),
        body: jpeg);
    return _ok(res)['avatarUrl'].toString();
  }
}
