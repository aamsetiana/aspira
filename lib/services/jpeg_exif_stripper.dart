// ============================================================================
// ASPIRA — Detektor & Penghapus Metadata EXIF/GPS pada JPEG (Pure Dart)
// ----------------------------------------------------------------------------
// Rujukan: RANCANGAN.md §9.3, §10.2
//
// Berjalan pure-Dart (tanpa akses berkas OS) agar aman di Android, iOS, macOS, Windows, Linux,
// dan Web. Menghapus segmen APP1 (EXIF/GPS/XMP), APP2 non-ICC, APP3..APP15
// (termasuk IPTC APP13), serta COM (komentar JPEG) sambil mempertahankan
// struktur gambar (APP0/JFIF, ICC_PROFILE, DQT, DHT, SOF*, DRI, SOS..EOI).
// ============================================================================

import 'dart:typed_data';

const List<int> _iccProfileSignature = <int>[
  0x49, 0x43, 0x43, 0x5F, 0x50, 0x52, 0x4F, 0x46, 0x49, 0x4C, 0x45, 0x00,
];

/// True bila [bytes] diawali tanda SOI JPEG (`FF D8`).
bool isJpegBytes(Uint8List bytes) {
  return bytes.length >= 4 && bytes[0] == 0xFF && bytes[1] == 0xD8;
}

bool _isIccProfilePayload(Uint8List bytes, int start, int length) {
  if (length < _iccProfileSignature.length) return false;
  for (var i = 0; i < _iccProfileSignature.length; i++) {
    if (bytes[start + i] != _iccProfileSignature[i]) return false;
  }
  return true;
}

bool _isMetadataMarker(
  int marker,
  Uint8List bytes,
  int payloadStart,
  int payloadLength,
) {
  if (marker == 0xE1) return true; // APP1: EXIF / GPS / XMP
  if (marker == 0xE2) {
    // APP2: simpan profil warna ICC, hapus payload metadata lainnya (mis. FlashPix)
    return !_isIccProfilePayload(bytes, payloadStart, payloadLength);
  }
  if (marker >= 0xE3 && marker <= 0xEF) return true; // APP3..APP15 (incl. IPTC)
  if (marker == 0xFE) return true; // COM: komentar teks
  return false;
}

bool _isStandaloneMarker(int marker) {
  return marker == 0x01 || (marker >= 0xD0 && marker <= 0xD8);
}

/// True bila JPEG mengandung segmen metadata sensitif (EXIF/GPS/XMP/IPTC/COM)
/// atau APP2 non-ICC sebelum data piksel (`SOS`).
bool hasExifOrMetadata(Uint8List bytes) {
  if (!isJpegBytes(bytes)) return false;

  var i = 2;
  while (i < bytes.length) {
    if (bytes[i] != 0xFF) break;
    while (i < bytes.length && bytes[i] == 0xFF) {
      i++;
    }
    if (i >= bytes.length) break;

    final marker = bytes[i++];
    if (marker == 0xDA || marker == 0xD9) return false;
    if (_isStandaloneMarker(marker)) continue;

    if (i + 2 > bytes.length) break;
    final segLen = (bytes[i] << 8) | bytes[i + 1];
    final segEnd = i + segLen;
    if (segLen < 2 || segEnd > bytes.length) break;

    final payloadStart = i + 2;
    final payloadLength = segLen - 2;
    if (_isMetadataMarker(marker, bytes, payloadStart, payloadLength)) {
      return true;
    }
    i = segEnd;
  }
  return false;
}

/// Menghapus seluruh segmen EXIF/GPS/XMP/IPTC/COM dan APP2 non-ICC dari [bytes]
/// JPEG tanpa menyentuh data gambar terkompresi.
///
/// Melempar [FormatException] bila [bytes] bukan JPEG valid atau terpotong.
Uint8List stripJpegExif(Uint8List bytes) {
  if (!isJpegBytes(bytes)) {
    throw const FormatException('Berkas bukan JPEG yang valid.');
  }

  final builder = BytesBuilder(copy: false)
    ..addByte(0xFF)
    ..addByte(0xD8);

  var i = 2;
  while (i < bytes.length) {
    if (bytes[i] != 0xFF) {
      throw const FormatException('Struktur penanda JPEG tidak valid.');
    }

    final markerStart = i;
    while (i < bytes.length && bytes[i] == 0xFF) {
      i++;
    }
    if (i >= bytes.length) {
      throw const FormatException('Penanda JPEG terpotong.');
    }

    final marker = bytes[i++];
    if (marker == 0xDA || marker == 0xD9) {
      builder.add(bytes.sublist(markerStart));
      return builder.toBytes();
    }

    if (_isStandaloneMarker(marker)) {
      builder.add(bytes.sublist(markerStart, i));
      continue;
    }

    if (i + 2 > bytes.length) {
      throw const FormatException('Panjang segmen JPEG terpotong.');
    }
    final segLen = (bytes[i] << 8) | bytes[i + 1];
    final segEnd = i + segLen;
    if (segLen < 2 || segEnd > bytes.length) {
      throw const FormatException('Panjang segmen JPEG tidak valid.');
    }

    final payloadStart = i + 2;
    final payloadLength = segLen - 2;
    if (!_isMetadataMarker(marker, bytes, payloadStart, payloadLength)) {
      builder.add(bytes.sublist(markerStart, segEnd));
    }
    i = segEnd;
  }

  return builder.toBytes();
}
