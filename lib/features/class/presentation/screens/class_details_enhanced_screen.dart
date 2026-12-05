import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../core/constants/api_constants.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_routes.dart';
import '../../../../shared/widgets/movana_sheets.dart';
import '../../../home/services/home_service.dart';
import '../../../studio/services/studio_service.dart';
import '../../../favorites/services/favorites_service.dart';

class ClassDetailsEnhancedScreen extends StatefulWidget {
  final int? classId;

  const ClassDetailsEnhancedScreen({super.key, this.classId});

  @override
  State<ClassDetailsEnhancedScreen> createState() => _ClassDetailsEnhancedScreenState();
}

class _ClassDetailsEnhancedScreenState extends State<ClassDetailsEnhancedScreen> {
  bool _isFavorite = false;
  int _currentImageIndex = 0;
  
  bool _isLoading = true;
  bool _isBooked = false;
  String? _error;
  Map<String, dynamic>? _classData;
  Map<String, dynamic> _creditStatus = {};

  @override
  void initState() {
    super.initState();
    _fetchClassDetails();
  }

  Future<void> _fetchClassDetails() async {
    if (widget.classId == null) {
      setState(() {
        _error = 'No class ID provided';
        _isLoading = false;
      });
      return;
    }

    try {
      setState(() {
        _isLoading = true;
        _error = null;
      });
      final results = await Future.wait([
        StudioService.getClassDetails(widget.classId!),
        HomeService.getCreditStatus().catchError((_) => <String, dynamic>{}),
      ]);
      final data = results[0];
      if (!mounted) return;
      setState(() {
        _classData = data;
        _creditStatus = results[1];
        _isFavorite = data['is_favorite'] ?? false;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
      );
    }

    if (_error != null || _classData == null) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Error', style: TextStyle(color: Colors.black)),
          backgroundColor: Colors.white,
          iconTheme: const IconThemeData(color: Colors.black),
          elevation: 0,
        ),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(_error ?? 'Class not found', style: const TextStyle(color: Colors.red)),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _fetchClassDetails,
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    final images = _classData!['images'] as List? ?? [];
    final totalImages = images.isNotEmpty ? images.length : 1;
    final name = _classData!['name']?.toString() ?? 'Class Details';
    final studioName = _classData!['studio_name']?.toString() ?? 'Studio';
    
    // Formatting Date & Time
    final dateStr = _classData!['date']?.toString();
    final timeStr = _classData!['start_time']?.toString();
    final duration = int.tryParse(_classData!['duration_minutes']?.toString() ?? '60') ?? 60;
    
    String displayDate = 'Date TBA';
    String displayTime = 'Time TBA';
    
    if (dateStr != null) {
      try {
        final parsedDate = DateTime.parse(dateStr);
        displayDate = DateFormat('EEE, MMM d').format(parsedDate);
      } catch (_) {}
    }
    
    if (timeStr != null && timeStr.length > 5) {
      try {
        final parsedTime = DateFormat('HH:mm:ss').parse(timeStr);
        final endTime = parsedTime.add(Duration(minutes: duration));
        displayTime = '${DateFormat('h:mm a').format(parsedTime)} - ${DateFormat('h:mm a').format(endTime)} ($duration min)';
      } catch (_) {}
    }
    
    final instructorName = _classData!['instructor_name']?.toString() ?? 'Instructor';
    final instructorDesignation = _classData!['instructor_designation']?.toString();
    final instructorImage = _classData!['instructor_image']?.toString();
    
    final description = _classData!['description']?.toString() ?? 'No description available.';
    final price = double.tryParse(_classData!['price']?.toString() ?? '0') ?? 0;
    
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          // App Bar with Image
          SliverAppBar(
            expandedHeight: 250,
            pinned: true,
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  PageView.builder(
                    itemCount: totalImages,
                    onPageChanged: (index) {
                      setState(() {
                        _currentImageIndex = index;
                      });
                    },
                    itemBuilder: (context, index) {
                      if (images.isNotEmpty && images[index]['image'] != null) {
                         return Image.network(
                           ApiConstants.resolveMediaUrl(images[index]['image'].toString()),
                           fit: BoxFit.cover,
                           errorBuilder: (context, error, stackTrace) => Container(
                             color: Colors.grey[300],
                             child: const Center(
                               child: Icon(Icons.fitness_center, size: 80, color: Colors.white54),
                             ),
                           ),
                         );
                      }
                      return Container(
                        color: Colors.grey[300],
                        child: const Center(
                          child: Icon(Icons.fitness_center, size: 80, color: Colors.white54),
                        ),
                      );
                    },
                  ),
                  Positioned(
                    bottom: 16,
                    right: 16,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.black54,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '${_currentImageIndex + 1} / $totalImages',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.share, color: Colors.black),
                onPressed: () {},
              ),
            ],
          ),
          // Content
          SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Class Title and Rating
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              name,
                              style: const TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          GestureDetector(
                            onTap: () async {
                              if (widget.classId == null) return;
                              
                              final previousState = _isFavorite;
                              setState(() => _isFavorite = !_isFavorite);
                              
                              try {
                                final newState = await FavoritesService.toggleFavoriteClass(widget.classId!);
                                if (mounted) {
                                  setState(() => _isFavorite = newState);
                                }
                              } catch (e) {
                                if (mounted) {
                                  setState(() => _isFavorite = previousState);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(content: Text('Failed to update favorite status')),
                                  );
                                }
                              }
                            },
                            child: Container(
                              width: 36,
                              height: 36,
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF2F4F0),
                                borderRadius: BorderRadius.circular(9999),
                              ),
                              child: Icon(
                                _isFavorite ? Icons.favorite : Icons.favorite_border,
                                size: 20,
                                color: _isFavorite ? Colors.red : const Color(0xFF404943),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.amber[50],
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Row(
                              children: [
                                Icon(Icons.star, size: 16, color: Colors.amber),
                                SizedBox(width: 4),
                                Text(
                                  '4.8',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: Wrap(
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                GestureDetector(
                                  onTap: () {
                                     // Ensure we have studio_id to navigate if needed
                                  },
                                  child: Text(
                                    studioName,
                                    style: TextStyle(
                                      color: AppColors.primary,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      // Date and Time
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.grey[50],
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.grey[200]!),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.calendar_today, size: 20, color: AppColors.textSecondary),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    displayDate,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 15,
                                    ),
                                  ),
                                  Text(
                                    displayTime,
                                    style: TextStyle(
                                      color: AppColors.textSecondary,
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            TextButton(
                              onPressed: () {},
                              style: TextButton.styleFrom(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                              ),
                              child: Text(
                                'Add to\ncalendar',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: AppColors.primary,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      // Instructor
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.grey[50],
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.grey[200]!),
                        ),
                        child: Row(
                          children: [
                            if (instructorImage != null && instructorImage.isNotEmpty)
                              CircleAvatar(
                                radius: 24,
                                backgroundImage: NetworkImage(ApiConstants.resolveMediaUrl(instructorImage)),
                                backgroundColor: Colors.grey[300],
                              )
                            else
                              CircleAvatar(
                                radius: 24,
                                backgroundColor: Colors.grey[300],
                                child: const Icon(Icons.person),
                              ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    instructorName,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 15,
                                    ),
                                  ),
                                  Text(
                                    instructorDesignation ?? 'Instructor',
                                    style: TextStyle(
                                      color: AppColors.textSecondary,
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                // Details Section
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Details',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        description,
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 14,
                          height: 1.6,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 32),
                // Bottom Info and Reserve Button
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.1),
                        blurRadius: 10,
                        offset: const Offset(0, -2),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${price.toInt()} credits',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: AppColors.primary,
                              ),
                            ),
                            Text(
                              'Cancellation policy applies',
                              style: TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: Builder(
                          builder: (context) {
                            final isActiveSub = _creditStatus['is_active'] == true;
                            final hasPrevSub = _creditStatus['has_previous_subscription'] == true;
                            final totalCr = int.tryParse('${_creditStatus['total_available'] ?? 0}') ?? 0;
                            final neededCr = price.toInt();
                            final hasEnoughCr = totalCr >= neededCr;
                            final canBookNow = !_isBooked && isActiveSub && hasEnoughCr;

                            String btnLabel;
                            if (_isBooked) {
                              btnLabel = 'Reserved';
                            } else if (!isActiveSub) {
                              btnLabel = hasPrevSub ? 'Resubscribe to book' : 'Subscribe to book';
                            } else if (!hasEnoughCr) {
                              btnLabel = 'Upgrade plan to book';
                            } else {
                              btnLabel = 'Reserve';
                            }

                            return ElevatedButton(
                              onPressed: _isBooked
                                  ? null
                                  : canBookNow
                                      ? () async {
                                          final res = await Navigator.pushNamed(
                                            context,
                                            AppRoutes.reservation,
                                            arguments: widget.classId,
                                          );
                                          if (res == true && mounted) {
                                            setState(() {
                                              _isBooked = true;
                                            });
                                            _fetchClassDetails();
                                          }
                                        }
                                      : () => showUpgradePlanSheet(
                                            context,
                                            creditStatus: _creditStatus,
                                            onSuccess: _fetchClassDetails,
                                          ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: canBookNow ? AppColors.primary : const Color(0xFFE2E3DF),
                                padding: const EdgeInsets.symmetric(vertical: 16),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: Text(
                                btnLabel,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: canBookNow ? 16 : 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: canBookNow ? Colors.white : const Color(0xFF5B675E),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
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
