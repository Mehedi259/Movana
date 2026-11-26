import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_routes.dart';
import '../../../reservation/services/booking_service.dart';

class BookingDetailsScreen extends StatefulWidget {
  const BookingDetailsScreen({super.key});

  @override
  State<BookingDetailsScreen> createState() => _BookingDetailsScreenState();
}

class _BookingDetailsScreenState extends State<BookingDetailsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _isLoading = true;
  List<dynamic> _upcoming = [];
  List<dynamic> _past = [];
  List<dynamic> _cancelled = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this, initialIndex: 0);
    _fetchBookings();
  }

  Future<void> _fetchBookings() async {
    setState(() => _isLoading = true);
    try {
      final data = await BookingService.getCategorizedBookings();
      if (mounted) {
        setState(() {
          _upcoming = data['upcoming'] ?? [];
          _past = data['past'] ?? [];
          _cancelled = data['cancelled'] ?? [];
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _cancelBooking(int id) async {
    try {
      await BookingService.cancelBooking(id);
      await _fetchBookings();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Booking cancelled'), backgroundColor: Colors.green),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceAll('Exception: ', '')),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Booking Details'),
        centerTitle: true,
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppColors.primary,
          unselectedLabelColor: AppColors.textSecondary,
          indicatorColor: AppColors.primary,
          tabs: const [
            Tab(text: 'Upcoming'),
            Tab(text: 'Past'),
            Tab(text: 'Cancelled'),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tabController,
              children: [
                _buildList(_upcoming, 'Upcoming', canCancel: true),
                _buildList(_past, 'Past', canReview: true),
                _buildList(_cancelled, 'Cancelled'),
              ],
            ),
    );
  }

  Widget _buildList(
    List<dynamic> list,
    String emptyLabel, {
    bool canCancel = false,
    bool canReview = false,
  }) {
    if (list.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.event_busy, size: 72, color: Colors.grey[300]),
            const SizedBox(height: 12),
            Text(
              'No $emptyLabel bookings',
              style: TextStyle(fontSize: 16, color: AppColors.textSecondary),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _fetchBookings,
      child: ListView.separated(
        padding: const EdgeInsets.all(20),
        itemCount: list.length,
        separatorBuilder: (_, __) => const SizedBox(height: 16),
        itemBuilder: (context, index) {
          final item = list[index];
          final cls = item['studio_class'] ?? {};
          final studio = item['studio'] ?? {};
          final status = (item['status'] ?? 'confirmed').toString();
          final credits = item['credits_used'] ?? cls['price'] ?? 0;

          return _BookingCard(
            title: cls['name']?.toString() ?? 'Class',
            studio: studio['name']?.toString() ?? 'Movana Studio',
            date: '${cls['date'] ?? ''} • ${(cls['start_time'] ?? '').toString().padRight(5).substring(0, 5)}',
            instructor: cls['instructor_name']?.toString() ?? 'Instructor',
            credits: int.tryParse(credits.toString()) ?? 0,
            status: status.isEmpty ? 'Confirmed' : '${status[0].toUpperCase()}${status.substring(1)}',
            statusColor: status == 'cancelled' ? AppColors.error : AppColors.success,
            onViewDetails: () {
              final classId = int.tryParse(cls['id']?.toString() ?? '');
              if (classId != null) {
                Navigator.pushNamed(context, AppRoutes.classDetails, arguments: classId);
              }
            },
            onLeaveReview: canReview
                ? () {
                    Navigator.pushNamed(
                      context,
                      AppRoutes.review,
                      arguments: {
                        'classId': cls['id'],
                        'className': cls['name'],
                        'studioName': studio['name'],
                        'instructor': cls['instructor_name'],
                        'date': cls['date'],
                      },
                    );
                  }
                : null,
            onCancel: canCancel ? () => _cancelBooking(item['id']) : null,
          );
        },
      ),
    );
  }
}

class _BookingCard extends StatelessWidget {
  final String title;
  final String studio;
  final String date;
  final String instructor;
  final int credits;
  final String status;
  final Color statusColor;
  final VoidCallback onViewDetails;
  final VoidCallback? onLeaveReview;
  final VoidCallback? onCancel;

  const _BookingCard({
    required this.title,
    required this.studio,
    required this.date,
    required this.instructor,
    required this.credits,
    required this.status,
    required this.statusColor,
    required this.onViewDetails,
    this.onLeaveReview,
    this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  children: [
                    Text(
                      status,
                      style: TextStyle(
                        color: statusColor,
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      status.toLowerCase() == 'cancelled' ? Icons.cancel : Icons.check_circle,
                      size: 16,
                      color: statusColor,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(studio, style: TextStyle(color: AppColors.textSecondary, fontSize: 14)),
          const SizedBox(height: 12),
          Row(
            children: [
              Icon(Icons.calendar_today, size: 16, color: AppColors.textSecondary),
              const SizedBox(width: 8),
              Text(date, style: TextStyle(color: AppColors.textSecondary, fontSize: 14)),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(Icons.person, size: 16, color: AppColors.textSecondary),
              const SizedBox(width: 8),
              Text(instructor, style: TextStyle(color: AppColors.textSecondary, fontSize: 14)),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.amber[50],
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.bolt, size: 16, color: Colors.amber),
                const SizedBox(width: 4),
                Text(
                  '$credits credits',
                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: onViewDetails,
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(color: AppColors.primary),
                    foregroundColor: AppColors.primary,
                  ),
                  child: const Text('View Class >'),
                ),
              ),
              if (onLeaveReview != null) ...[
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: onLeaveReview,
                    icon: const Icon(Icons.star, size: 18, color: Colors.white),
                    label: const Text('Leave Review', style: TextStyle(color: Colors.white)),
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.success),
                  ),
                ),
              ],
              if (onCancel != null) ...[
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: onCancel,
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                    child: const Text('Cancel', style: TextStyle(color: Colors.white)),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
