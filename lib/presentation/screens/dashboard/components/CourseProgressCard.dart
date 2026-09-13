import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:vastuarunsharma/core/utils/cloudinary_url.dart';
import '../../../../core/constants/route_constants.dart';
import '../../../providers/course_provider.dart';
import '../../../../domain/entities/course.dart';
import '../DashboardColors.dart';
import '../../../widgets/glass_container.dart';

class CourseProgressCard extends ConsumerWidget {
  final Course course;

  const CourseProgressCard({super.key, required this.course});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final curriculumAsync = ref.watch(courseCurriculumProvider(course.id));
    final progress = curriculumAsync.asData?.value.progress ?? 0.0;
    final percent = (progress * 100).toInt();

    return GlassContainer(
      padding: EdgeInsets.zero,
      borderRadius: 24,
      opacity: 0,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            children: [
              SizedBox(
                height: 150,
                width: double.infinity,
                child: course.thumbnail.isNotEmpty
                    ? CachedNetworkImage(
                        imageUrl:
                            CloudinaryUrl.thumbUrl(course.thumbnail) ??
                            course.thumbnail,
                        fit: BoxFit.cover,
                        width: double.infinity,
                        height: 150,
                        memCacheWidth:
                            CloudinaryUrl.memCacheWidth(context, 400),
                        memCacheHeight:
                            CloudinaryUrl.memCacheWidth(context, 150),
                        errorWidget: (_, _, _) => Container(
                          color: DashboardColors.background,
                          child: const Center(
                            child: Icon(
                              Icons.image,
                              size: 48,
                              color: Colors.grey,
                            ),
                          ),
                        ),
                      )
                    : Container(
                        color: DashboardColors.background,
                        child: const Center(
                          child: Icon(Icons.image, size: 48, color: Colors.grey),
                        ),
                      ),
              ),
              Positioned(
                top: 12,
                right: 12,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: DashboardColors.accentGoldLight.withOpacity(0.9),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    course.price == 0 ? 'FREE' : 'PAID',
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFFB38F00),
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  course.title,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: DashboardColors.textPrimary,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  course.description.isNotEmpty
                      ? course.description
                      : 'Start Learning',
                  style: const TextStyle(
                    fontSize: 14,
                    color: DashboardColors.textSecondary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Progress',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF555555),
                      ),
                    ),
                    Text(
                      '$percent%',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFFDCA000),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: progress,
                    backgroundColor: Colors.grey[200],
                    color: const Color(0xFFDCA000),
                    minHeight: 6,
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      context.push(RouteConstants.courseDetailsPath(course.id));
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFDCA000),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 0,
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.play_arrow_rounded, size: 24),
                        SizedBox(width: 4),
                        Text(
                          'Continue Learning',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
