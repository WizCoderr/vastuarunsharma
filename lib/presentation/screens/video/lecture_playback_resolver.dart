import '../../../data/datasources/remote/lecture_remote_datasource.dart';
import '../../../data/models/response/stream_url_response.dart';
import '../../../domain/entities/course.dart';

/// What the video player should do for a lecture.
sealed class LecturePlayback {
  const LecturePlayback();
}

/// Play this URL. An empty URL means the lecture has no video (the player then
/// looks for a live class instead).
class PlayLectureUrl extends LecturePlayback {
  final String url;
  const PlayLectureUrl(this.url);
}

/// The server refused access; show [message] (the server's reason) instead of a player.
class LectureAccessDenied extends LecturePlayback {
  final String message;
  const LectureAccessDenied(this.message);
}

/// The stream URL could not be fetched (network or server error) and there is
/// nothing to fall back to.
class LectureStreamFailed extends LecturePlayback {
  final String message;
  const LectureStreamFailed(this.message);
}

/// Decides how to play [lecture]. Logged-in students get their URL from the
/// server's stream-url endpoint, which checks enrollment, expiry, overdue payment
/// and course end on every play.
///
/// The lecture's own videoUrl (from the course detail) is used only as a fallback:
/// - logged out: stream-url needs a login, and the course detail only includes
///   videoUrl for free courses;
/// - stream-url refuses but videoUrl is set: the course detail only includes it when
///   the caller may watch, i.e. a free course (stream-url itself has no free-course
///   exception);
/// - stream-url fails for another reason (e.g. no network) and videoUrl is set.
Future<LecturePlayback> resolveLecturePlayback({
  required Lecture lecture,
  required bool isLoggedIn,
  required Future<StreamUrlResponse> Function(String lectureId) fetchStreamUrl,
}) async {
  final fallback = lecture.videoUrl;
  if (!isLoggedIn) return PlayLectureUrl(fallback);

  try {
    final stream = await fetchStreamUrl(lecture.id);
    return PlayLectureUrl(stream.url);
  } on StreamAccessDeniedException catch (e) {
    if (fallback.isNotEmpty) return PlayLectureUrl(fallback);
    return LectureAccessDenied(e.message);
  } on StreamUnavailableException {
    return const PlayLectureUrl('');
  } catch (_) {
    if (fallback.isNotEmpty) return PlayLectureUrl(fallback);
    return const LectureStreamFailed(
      "Couldn't load this video. Check your connection and try again.",
    );
  }
}
