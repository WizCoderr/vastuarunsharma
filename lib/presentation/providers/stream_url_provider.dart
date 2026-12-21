import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/datasources/remote/lecture_remote_datasource.dart';
import '../../data/models/response/stream_url_response.dart';
import 'course_provider.dart';

/// Authenticated client for lecture stream URLs.
final lectureRemoteDataSourceProvider = FutureProvider<LectureRemoteDataSource>(
  (ref) async {
    final client = await ref.watch(dioClientProvider.future);
    return LectureRemoteDataSource(client);
  },
);

/// Provider to fetch stream URL for a lecture.
/// The video player calls [LectureRemoteDataSource.getStreamUrl] directly instead, so
/// access is re-checked on every play rather than served from this provider's cache.
final streamUrlProvider = FutureProvider.family<StreamUrlResponse, String>((
  ref,
  lectureId,
) async {
  final dataSource = await ref.watch(lectureRemoteDataSourceProvider.future);
  return dataSource.getStreamUrl(lectureId);
});

/// Provider to cache stream URLs to avoid repeated API calls
class StreamUrlCache extends Notifier<Map<String, StreamUrlResponse>> {
  @override
  Map<String, StreamUrlResponse> build() {
    return {};
  }

  void cacheUrl(String lectureId, StreamUrlResponse response) {
    state = {...state, lectureId: response};
  }

  StreamUrlResponse? getUrl(String lectureId) {
    return state[lectureId];
  }

  void clearCache() {
    state = {};
  }
}

final streamUrlCacheProvider =
    NotifierProvider<StreamUrlCache, Map<String, StreamUrlResponse>>(() {
      return StreamUrlCache();
    });

/// Combined provider that checks cache first, then fetches if needed
final cachedStreamUrlProvider =
    FutureProvider.family<StreamUrlResponse, String>((ref, lectureId) async {
      final cache = ref.read(streamUrlCacheProvider.notifier);

      // Check cache first
      final cached = cache.getUrl(lectureId);
      if (cached != null) {
        return cached;
      }

      // Fetch from API
      final response = await ref.read(streamUrlProvider(lectureId).future);

      // Cache the result
      cache.cacheUrl(lectureId, response);

      return response;
    });
