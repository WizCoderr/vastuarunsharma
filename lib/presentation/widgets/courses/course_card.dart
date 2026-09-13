import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:vastuarunsharma/core/utils/cloudinary_url.dart';
import '../../../domain/entities/course.dart';

class CourseCard extends StatelessWidget {
  final Course course;
  final bool isEnrolled;
  final VoidCallback onCardTap;
  final VoidCallback onActionTap;

  const CourseCard({
    super.key,
    required this.course,
    required this.isEnrolled,
    required this.onCardTap,
    required this.onActionTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onCardTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 18),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(.05),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Thumbnail
            Container(
              height: 150,
              decoration: BoxDecoration(
                color: Colors.grey[200],
                borderRadius: BorderRadius.circular(16),
              ),
              clipBehavior: Clip.antiAlias,
              child: course.thumbnail.isNotEmpty
                  ? CachedNetworkImage(
                      imageUrl:
                          CloudinaryUrl.thumbUrl(course.thumbnail) ??
                          course.thumbnail,
                      fit: BoxFit.cover,
                      width: double.infinity,
                      height: 150,
                      memCacheWidth: CloudinaryUrl.memCacheWidth(context, 400),
                      memCacheHeight: CloudinaryUrl.memCacheWidth(context, 150),
                      errorWidget: (context, url, error) => const Center(
                        child: Icon(Icons.image, size: 50, color: Colors.grey),
                      ),
                    )
                  : const Center(
                      child: Icon(Icons.image, size: 50, color: Colors.grey),
                    ),
            ),
            const SizedBox(height: 14),
            Text(
              course.title,
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              course.description,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Colors.black54, height: 1.4),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                const Icon(
                  Icons.play_circle_fill,
                  size: 18,
                  color: Colors.grey,
                ),
                const SizedBox(width: 5),
                Text(
                  "${course.sections.fold<int>(0, (sum, section) => sum + section.lectures.length)} Lessons",
                  style: const TextStyle(color: Colors.black54),
                ),
              ],
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: onActionTap,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Theme.of(context).colorScheme.primary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30),
                  ),
                  elevation: 0,
                ),
                child: Text(
                  isEnrolled
                      ? "Start Learning"
                      : "Enroll for ₹${course.price.toStringAsFixed(0)}",
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                    fontSize: 16,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
