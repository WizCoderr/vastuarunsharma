import 'package:dio/dio.dart';
import '../../../core/api/api_endpoints.dart';
import '../../../core/api/dio_client.dart';
import '../../../core/errors/exceptions.dart';
import '../../models/response/stream_url_response.dart';

/// The server refused the stream: not enrolled, access expired, payment overdue or
/// course ended. [message] is the server's reason, worded for the student.
class StreamAccessDeniedException extends AppException {
  StreamAccessDeniedException(super.message);
}

/// The lecture has no playable video on the server (404 or 422).
class StreamUnavailableException extends AppException {
  StreamUnavailableException(super.message);
}

class LectureRemoteDataSource {
  final DioClient client;
  LectureRemoteDataSource(this.client);

  /// Asks the server for the lecture's playable URL. The server checks access on
  /// every call, so this is the source of truth for whether the student may watch.
  Future<StreamUrlResponse> getStreamUrl(String lectureId) async {
    final Response resp;
    try {
      resp = await client.get(ApiEndpoints.lectureStreamUrl(lectureId));
    } on DioException catch (e) {
      // ApiInterceptor wraps HTTP errors as ServerException carrying the body's `error`.
      final error = e.error;
      if (error is ServerException) {
        if (error.statusCode == 403) {
          throw StreamAccessDeniedException(error.message);
        }
        if (error.statusCode == 404 || error.statusCode == 422) {
          throw StreamUnavailableException(error.message);
        }
      }
      rethrow;
    }

    if (resp.statusCode == 401) throw AuthException('Unauthorized');

    final body = resp.data;
    if (body is! Map<String, dynamic> || body['success'] != true) {
      final reason = body is Map ? body['error'] ?? body['message'] : null;
      throw AppException(reason?.toString() ?? 'Failed to fetch stream url');
    }

    // stream-url answers { success, url, provider } at the top level; accept a
    // { data: { ... } } wrapper too.
    final payload = body['data'] is Map<String, dynamic>
        ? body['data'] as Map<String, dynamic>
        : body;
    final stream = StreamUrlResponse.fromJson({
      'lectureId': lectureId,
      ...payload,
    });
    if (stream.url.isEmpty) {
      throw StreamUnavailableException('No video URL for this lecture');
    }
    return stream;
  }
}
