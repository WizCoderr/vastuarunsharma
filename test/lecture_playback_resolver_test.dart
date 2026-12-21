import 'package:flutter_test/flutter_test.dart';
import 'package:vastuarunsharma/core/errors/exceptions.dart';
import 'package:vastuarunsharma/data/datasources/remote/lecture_remote_datasource.dart';
import 'package:vastuarunsharma/data/models/response/stream_url_response.dart';
import 'package:vastuarunsharma/domain/entities/course.dart';
import 'package:vastuarunsharma/presentation/screens/video/lecture_playback_resolver.dart';

Lecture lecture({String videoUrl = ''}) => Lecture(
  id: 'lec-1',
  title: 'Lecture 1',
  videoUrl: videoUrl,
  videoProvider: 'youtube',
);

Future<StreamUrlResponse> Function(String) answers(String url) =>
    (id) async => StreamUrlResponse(lectureId: id, url: url);

Future<StreamUrlResponse> Function(String) throws(Object error) =>
    (_) async => throw error;

void main() {
  group('resolveLecturePlayback', () {
    test(
      'logged in: plays the stream-url URL, not the course detail one',
      () async {
        final requested = <String>[];
        final result = await resolveLecturePlayback(
          lecture: lecture(videoUrl: 'https://detail.example/old'),
          isLoggedIn: true,
          fetchStreamUrl: (id) async {
            requested.add(id);
            return StreamUrlResponse(
              lectureId: id,
              url: 'https://stream.example/v',
            );
          },
        );
        expect(requested, ['lec-1']);
        expect((result as PlayLectureUrl).url, 'https://stream.example/v');
      },
    );

    test(
      'logged out: plays the course detail URL without calling stream-url',
      () async {
        var called = false;
        final result = await resolveLecturePlayback(
          lecture: lecture(videoUrl: 'https://free.example/v'),
          isLoggedIn: false,
          fetchStreamUrl: (id) async {
            called = true;
            return StreamUrlResponse(lectureId: id, url: 'x');
          },
        );
        expect(called, isFalse);
        expect((result as PlayLectureUrl).url, 'https://free.example/v');
      },
    );

    test(
      'refused, no URL from course detail (paid, lapsed): access denied with server reason',
      () async {
        final result = await resolveLecturePlayback(
          lecture: lecture(),
          isLoggedIn: true,
          fetchStreamUrl: throws(
            StreamAccessDeniedException(
              'Access restricted: Payment overdue. Please complete your pending payment.',
            ),
          ),
        );
        expect(result, isA<LectureAccessDenied>());
        expect(
          (result as LectureAccessDenied).message,
          contains('Payment overdue'),
        );
      },
    );

    test(
      'refused, but course detail gave a URL (free course): plays it',
      () async {
        final result = await resolveLecturePlayback(
          lecture: lecture(videoUrl: 'https://free.example/v'),
          isLoggedIn: true,
          fetchStreamUrl: throws(
            StreamAccessDeniedException('You are not enrolled in this course'),
          ),
        );
        expect((result as PlayLectureUrl).url, 'https://free.example/v');
      },
    );

    test(
      'no video on the server: empty URL so the player looks for a live class',
      () async {
        final result = await resolveLecturePlayback(
          lecture: lecture(videoUrl: 'https://detail.example/v'),
          isLoggedIn: true,
          fetchStreamUrl: throws(
            StreamUnavailableException('missing video URL'),
          ),
        );
        expect((result as PlayLectureUrl).url, '');
      },
    );

    test('network error with a course detail URL: falls back to it', () async {
      final result = await resolveLecturePlayback(
        lecture: lecture(videoUrl: 'https://detail.example/v'),
        isLoggedIn: true,
        fetchStreamUrl: throws(NetworkException('offline')),
      );
      expect((result as PlayLectureUrl).url, 'https://detail.example/v');
    });

    test('network error and nothing to fall back to: stream failed', () async {
      final result = await resolveLecturePlayback(
        lecture: lecture(),
        isLoggedIn: true,
        fetchStreamUrl: throws(NetworkException('offline')),
      );
      expect(result, isA<LectureStreamFailed>());
    });

    test('successful answer is used as-is', () async {
      final result = await resolveLecturePlayback(
        lecture: lecture(),
        isLoggedIn: true,
        fetchStreamUrl: answers('https://stream.example/a'),
      );
      expect((result as PlayLectureUrl).url, 'https://stream.example/a');
    });
  });

  group('StreamUrlResponse.fromJson', () {
    test('reads the backend payload { success, url, provider }', () {
      final r = StreamUrlResponse.fromJson({
        'lectureId': 'lec-1',
        'success': true,
        'url': 'https://res.cloudinary.com/x/video/upload/v.mp4',
        'provider': 'cloudinary',
      });
      expect(r.url, 'https://res.cloudinary.com/x/video/upload/v.mp4');
      expect(r.cdnProvider, 'cloudinary');
      expect(r.lectureId, 'lec-1');
    });
  });
}
