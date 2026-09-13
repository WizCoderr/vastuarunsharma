import 'package:flutter/widgets.dart';
class CloudinaryUrl {
  CloudinaryUrl._();

  static const thumb = 'f_auto,q_auto,c_fill,w_400';
  static const detail = 'f_auto,q_auto,c_limit,w_1200';

  static bool isCloudinary(String? url) =>
      url != null &&
      url.isNotEmpty &&
      (url.contains('res.cloudinary.com') || url.contains('cloudinary.com'));

  static String? withTransform(String? url, String transform) {
    if (url == null || url.isEmpty || transform.isEmpty) return url;
    if (!isCloudinary(url)) return url;
    if (url.contains('/raw/upload/') || url.contains('/video/upload/')) {
      return url;
    }

    const uploadSegment = '/upload/';
    final idx = url.indexOf(uploadSegment);
    if (idx == -1) return url;

    final prefix = url.substring(0, idx + uploadSegment.length);
    var rest = url.substring(idx + uploadSegment.length);

    if (rest.startsWith('$transform/')) return url;

    final parts = rest.split('/');
    var start = 0;
    while (start < parts.length) {
      final part = parts[start];
      if (RegExp(r'^v\d+$').hasMatch(part)) break;
      if (part.contains(',') ||
          RegExp(r'^[a-z]+_', caseSensitive: false).hasMatch(part)) {
        start += 1;
        continue;
      }
      break;
    }
    rest = parts.sublist(start).join('/');
    return '$prefix$transform/$rest';
  }

  static String? thumbUrl(String? url) => withTransform(url, thumb);

  static String? detailUrl(String? url) => withTransform(url, detail);

  /// Decode width for [CachedNetworkImage.memCacheWidth] from logical pixels.
  static int memCacheWidth(BuildContext context, double logicalWidth) {
    final dpr = MediaQuery.devicePixelRatioOf(context);
    return (logicalWidth * dpr).round().clamp(64, 1600);
  }
}
