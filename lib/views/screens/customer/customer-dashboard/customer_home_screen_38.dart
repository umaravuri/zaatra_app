import 'package:flutter/material.dart';
import '../../../../services/customer_payment_request_service.dart';
import '../../../../services/ride_socket_service.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/navigation/app_navigator.dart';
import '../../../../models/customer_dashboard_models.dart';
import '../../../../models/hotel_model.dart';
import '../../../../models/stay/stay_filters.dart';
import '../../../../models/stay/stay_search_query.dart';
import '../../../../models/heritage_place_model.dart';
import '../../../../services/auth_service.dart';
import '../../../../services/customer_dashboard_service.dart';
import '../../../../services/customer_location_tracking_service.dart';
import '../../../../services/customer_notification_service.dart';
import '../../../../services/google_maps_service.dart';
import '../../../../services/heritage_service.dart';
import '../../../../services/ride_service.dart';
import '../../../../services/ride_socket_service.dart';
import '../customer-stay/property_detail_screen_62.dart';
import '../customer-ride/ride_search_map_screen_44.dart';
import '../customer-stay/stay_search_results_screen_45.dart';
import '../customer-stay/stay_ride_search_screen_41.dart';
import '../customer-common/my_wishlist_screen.dart';
import '../customer-stay-updated/customer_my_bookings_screen_updated.dart';
import '../customer-common/customer_profile_screen_44.dart';
import '../customer-common/customer_messages_screen.dart';
import '../customer-common/notifications_screen_52.dart';
import '../customer-stay/heritage_places_screen.dart';
import '../customer-stay/heritage_detail_screen.dart';
import '../customer-stay/city_detail_screen.dart';
import '../customer-event/event_search_results_screen.dart';
import '../customer-event/event_search_screen.dart';
import '../../../widgets/customer_location_sharing_banner.dart';
import '../../../widgets/customer_name_popup.dart';

class CustomerHomeScreen extends StatefulWidget {
  static const String routeName = AppRoutes.customerHome;
  final String? userName;

  const CustomerHomeScreen({
    super.key,
    this.userName,
  });

  @override
  State<CustomerHomeScreen> createState() => _CustomerHomeScreenState();
}

class _CustomerHomeScreenState extends State<CustomerHomeScreen> {
  int _currentNavIndex = 0;
  final Set<String> _favoriteIds = {};
  late String _displayName;
  String _currentLocation = '';
  HeritagePlace? _featuredHeritagePlace;
  List<HeritagePlace> _famousHeritagePlaces = [];
  bool _hasUnreadNotifications = true;
  bool _isLocationBannerVisible = false;
  CustomerDashboardResponse? _dashboard;

  Future<void> _loadDashboard() async {
    try {
      final res = await CustomerDashboardService.getDashboard();
      if (mounted) {
        setState(() => _dashboard = res);
      }
    } catch (_) {}
  }

  List<Hotel> get mockHotels => List.generate(
        5,
        (i) => Hotel(
          id: 'stay_$i',
          name: 'Zaatra Stay ${i + 1}',
          location: 'Hyderabad',
          pricePerNight: 2500,
          rating: 4.5,
          imageUrl: '',
        ),
      );

  @override
  void initState() {
    super.initState();
    _displayName = (widget.userName != null && widget.userName!.trim().isNotEmpty)
        ? widget.userName!.trim()
        : '';
    _loadUserName();
    _checkCustomerNameStatus();
    _connectCustomerLocationSocket();
    _loadFeaturedHeritagePlace();
    _initCurrentLocation();
    _checkUnreadNotifications();
    _loadDashboard();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      CustomerPaymentRequestService.instance.checkPendingRequests();
    });
    RideSocketService.socket?.on('booking:payment_requested', _onPaymentRequested);
  }

  void _onPaymentRequested(dynamic data) {
    if (!mounted || data is! Map) return;
    CustomerPaymentRequestService.instance.handleIncomingRequest(
      Map<String, dynamic>.from(data),
      context: context,
    );
  }

  bool _isLocationPopupOpen = false;

  void _connectCustomerLocationSocket() {
    RideSocketService.connectAndJoinRide(
      rideId: '',
      onLocationRequested: (payload) {
        if (!mounted || _isLocationPopupOpen) return;
        _isLocationPopupOpen = true;
        final title = (payload['title'] ?? 'Live Location Request').toString();
        final message = (payload['message'] ??
                'Your driver is requesting your live location to find your pickup point. Would you like to share your live location?')
            .toString();
        final reqBookingId = (payload['bookingId'] ?? '').toString().replaceAll('#', '').trim();
        if (reqBookingId.isEmpty) {
          _isLocationPopupOpen = false;
          return;
        }
        showDialog<void>(
          context: context,
          barrierDismissible: false,
          builder: (ctx) => AlertDialog(
            title: Text(title),
            content: Text(message),
            actions: [
              TextButton(
                onPressed: () async {
                  Navigator.of(ctx).pop();
                  _isLocationPopupOpen = false;
                  await RideService.respondToLocationRequest(reqBookingId, accept: false);
                },
                child: const Text('Decline'),
              ),
              ElevatedButton(
                onPressed: () async {
                  Navigator.of(ctx).pop();
                  _isLocationPopupOpen = false;
                  final res = await RideService.respondToLocationRequest(reqBookingId, accept: true);
                  if (mounted && res['success'] == true) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Live location sharing enabled.'),
                        backgroundColor: Color(0xFF2E7D32),
                      ),
                    );
                  }
                },
                child: const Text('Accept'),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _checkCustomerNameStatus() async {
    try {
      final status = await AuthService.getCustomerNameStatus();
      if (!mounted) return;
      final bool needsPopup =
          status['needsNamePopup'] == true || status['requiresName'] == true;
      if (needsPopup) {
        WidgetsBinding.instance.addPostFrameCallback((_) async {
          if (!mounted) return;
          final savedName = await showCustomerNamePopup(
            context,
            initialMessage: status['namePopupMessage']?.toString(),
            phone: status['phone']?.toString(),
            userId: status['userId']?.toString(),
          );
          if (mounted && savedName != null && savedName.isNotEmpty) {
            setState(() {
              _displayName = savedName;
            });
          }
        });
      }
    } catch (_) {}
  }

  Future<void> _checkUnreadNotifications() async {
    try {
      final count = await CustomerNotificationService.getUnreadCount();
      if (mounted) {
        setState(() {
          _hasUnreadNotifications = count > 0;
        });
      }
    } catch (_) {}
  }

  Future<void> _initCurrentLocation() async {
    // 1. Instant cached location display
    try {
      final prefs = await SharedPreferences.getInstance();
      final cachedAddress = prefs.getString('user_current_address');
      if (mounted && cachedAddress != null && cachedAddress.isNotEmpty) {
        setState(() {
          _currentLocation = cachedAddress;
        });
      }
    } catch (_) {}

    // 2. Request and acquire live GPS location using default system dialog
    try {
      final hasPermission = await GoogleMapsService.requestSystemLocationPermission();
      if (hasPermission) {
        final loc = await GoogleMapsService.getCurrentLocation();
        if (mounted && loc != null && loc.formattedAddress.isNotEmpty) {
          setState(() {
            _currentLocation = loc.formattedAddress;
          });
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString('user_current_address', loc.formattedAddress);
          await prefs.setDouble('user_current_lat', loc.latitude);
          await prefs.setDouble('user_current_lng', loc.longitude);
        }
      }
    } catch (e) {
      debugPrint('Location acquisition error: $e');
    } finally {
      CustomerLocationTrackingService.instance.refreshBanner();
    }
  }

  Future<void> _loadUserName() async {
    final name = await AuthService.getUserName(defaultFallback: '');
    if (mounted) {
      setState(() {
        _displayName = name;
      });
    }
  }

  Future<void> _loadFeaturedHeritagePlace() async {
    try {
      final famous = await HeritageService.getFamousPlaces();
      if (mounted && famous.isNotEmpty) {
        setState(() {
          _famousHeritagePlaces = famous;
          _featuredHeritagePlace = famous.first;
        });
      }
    } catch (_) {}
  }

  void _toggleFavorite(String id) {
    setState(() {
      if (_favoriteIds.contains(id)) {
        _favoriteIds.remove(id);
      } else {
        _favoriteIds.add(id);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return AppNavigator.buildRootExitGuard(
      context: context,
      homeName: 'Customer Home',
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light.copyWith(
          statusBarColor: Colors.transparent,
        ),
        child: Scaffold(
          backgroundColor: const Color(0xFFFBFBFE),
          body: SafeArea(
            top: false,
            child: Column(
            children: [
              CustomerLocationSharingBanner(
                showWhenPermissionMissing: true,
                onVisibilityChanged: (visible) {
                  if (_isLocationBannerVisible != visible && mounted) {
                    setState(() => _isLocationBannerVisible = visible);
                  }
                },
              ),
              Expanded(
                child: Stack(
                  children: [
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      child: IgnorePointer(
                        child: Image.asset(
                          'assets/images/image 31.png',
                          width: double.infinity,
                          fit: BoxFit.fitWidth,
                          alignment: Alignment.bottomCenter,
                          errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                        ),
                      ),
                    ),
                    RefreshIndicator(
                      onRefresh: _loadDashboard,
                      child: SingleChildScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // 1. Top Purple Header Section with 3 Hero Cards matching 38.png
                      _buildTopHeader(),

                      // 2. Explore Your Next Destination Promo Banner matching 38.png
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                        child: _buildPromoBanner(),
                      ),

                      // 3. Main Sections Content
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 20),

                            // Section 1: Recent Search
                            if ((_dashboard?.recentSearches ?? []).isNotEmpty) ...[
                              _buildSectionHeader(
                                'Recent Search',
                                onViewAll: () => _navigateToStayResults('Recent Search'),
                              ),
                              const SizedBox(height: 6),
                              _buildPropertyCarousel(
                                items: _getRecentSearchItems(),
                                carouselHeight: 250,
                              ),
                            ],

                            const SizedBox(height: 6),

                            // Section 2: Recent Cities
                            if ((_dashboard?.recentCities ?? []).isNotEmpty) ...[
                              _buildSectionHeader(
                                'Recent Cities',
                                onViewAll: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => const CityDetailScreen(city: 'Hyderabad'),
                                    ),
                                  );
                                },
                              ),
                            ],
                            const SizedBox(height: 6),
                            _buildRecentCitiesCarousel(),

                            const SizedBox(height: 6),

                            // Section 3: Hotels
                            if ((_dashboard?.hotels ?? []).isNotEmpty) ...[
                              _buildSectionHeader(
                                'Hotels',
                                onViewAll: () => _navigateToStayResults('Hotels'),
                              ),
                              const SizedBox(height: 6),
                              _buildPropertyCarousel(
                                items: _getHotelItems(),
                                carouselHeight: 250,
                              ),
                              const SizedBox(height: 6),
                            ],

                            const SizedBox(height: 6),

                            // Section 4: Resorts
                            if ((_dashboard?.resorts ?? []).isNotEmpty) ...[
                              _buildSectionHeader(
                                'Resorts',
                                onViewAll: () => _navigateToStayResults('Resorts'),
                              ),
                              const SizedBox(height: 6),
                              _buildPropertyCarousel(
                                items: _getResortItems(),
                                carouselHeight: 250,
                              ),
                              const SizedBox(height: 6),
                            ],

                            const SizedBox(height: 6),

                            // Section 5: Banquet Halls
                            if ((_dashboard?.banquetHalls ?? []).isNotEmpty) ...[
                              _buildSectionHeader(
                                'Banquet Halls',
                                onViewAll: () => _navigateToStayResults('Banquet Halls'),
                              ),
                              const SizedBox(height: 6),
                              _buildPropertyCarousel(
                                items: _getBanquetHallItems(),
                                carouselHeight: 250,
                              ),
                              const SizedBox(height: 6),
                            ],

                            const SizedBox(height: 6),

                            // Section 6: Farms Stays
                            if ((_dashboard?.farmStays ?? []).isNotEmpty) ...[
                              _buildSectionHeader(
                                'Farms Stays',
                                onViewAll: () => _navigateToStayResults('Farms Stays'),
                              ),
                              const SizedBox(height: 6),
                              _buildPropertyCarousel(
                                items: _getFarmStayItems(),
                                carouselHeight: 250,
                              ),
                            ],

                            const SizedBox(height: 6),

                            // Section 7: Heritage & Historic
                            if ((_dashboard?.heritagePlaces ?? []).isNotEmpty) ...[
                              _buildSectionHeader(
                                'Heritage & Historic',
                                onViewAll: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(builder: (context) => const HeritagePlacesScreen()),
                                  );
                                },
                              ),
                            ],
                            const SizedBox(height: 6),
                            _buildHeritageCarousel(),

                            const SizedBox(height: 6),

                            // Section 8: Reviews
                            if ((_dashboard?.reviews ?? []).isNotEmpty) ...[
                              _buildSectionHeader(
                                'Reviews',
                                onViewAll: () => _navigateToStayResults('Reviews'),
                              ),
                              const SizedBox(height: 6),
                              _buildReviewsCarousel(),
                              const SizedBox(height: 6),
                            ],

                            const SizedBox(height: 18),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                    ),
                  ],
                ),
              ),

              // Bottom Navigation Bar
              _buildBottomNavigationBar(),
            ],
          ),
        ),
      ),
    ),
    );
  }

  void _navigateToStayResults(String category) {
    final normalized = category.trim().toLowerCase();
    if (normalized == 'banquet halls') {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const EventSearchResultsScreen()),
      );
      return;
    }

    final StaySearchQuery query;
    final StayFilters filters;
    switch (normalized) {
      case 'hotels':
        query = const StaySearchQuery();
        filters = const StayFilters(propertyType: 'Hotel');
        break;
      case 'resorts':
        query = const StaySearchQuery();
        filters = const StayFilters(propertyType: 'Resort');
        break;
      case 'farms stays':
      case 'farm stays':
        query = const StaySearchQuery();
        filters = const StayFilters(propertyType: 'Farm');
        break;
      case 'recent search':
        query = const StaySearchQuery();
        filters = const StayFilters();
        break;
      default:
        query = StaySearchQuery(destination: category);
        filters = const StayFilters();
        break;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => StaySearchResultsScreen(
          query: query,
          initialFilters: filters,
        ),
      ),
    );
  }

  // 1. Top Purple Header Section matching 38.png
  Widget _buildTopHeader() {
    return Stack(
      children: [
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          bottom: 72,
          child: Container(
            width: double.infinity,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF6B3EE8), Color(0xFF5328B8)],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
              borderRadius: BorderRadius.only(
                bottomLeft: Radius.circular(28),
                bottomRight: Radius.circular(28),
              ),
            ),
          ),
        ),
        SafeArea(
          top: !_isLocationBannerVisible,
          bottom: false,
          child: Padding(
            padding: EdgeInsets.fromLTRB(16, _isLocationBannerVisible ? 10 : 12, 16, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Greeting & Profile Row
              Row(
                children: [
                  ClipOval(
                    child: Container(
                      width: 46,
                      height: 46,
                      color: Colors.white.withValues(alpha: 0.2),
                      child: Image.asset(
                        'assets/images/customer_avatar_38.png',
                        width: 46,
                        height: 46,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const Icon(
                          Icons.person_rounded,
                          color: Colors.white,
                          size: 26,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                _displayName.isNotEmpty ? 'Hello, $_displayName' : 'Hello',
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Image.asset(
                              'assets/images/waving_hand_38.png',
                              width: 18,
                              height: 18,
                              fit: BoxFit.contain,
                              errorBuilder: (_, __, ___) =>
                                  const Text('👋', style: TextStyle(fontSize: 16)),
                            ),
                          ],
                        ),
                        if (_currentLocation.trim().isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            _currentLocation,
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.white.withValues(alpha: 0.92),
                              fontWeight: FontWeight.w400,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const CustomerNotificationsScreen()),
                      );
                      _checkUnreadNotifications();
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          const Icon(Icons.notifications_rounded, color: Colors.white, size: 24),
                          if (_hasUnreadNotifications)
                            Positioned(
                              right: 0,
                              top: 0,
                              child: Container(
                                width: 8,
                                height: 8,
                                decoration: const BoxDecoration(
                                  color: Color(0xFFFF3B30),
                                  shape: BoxShape.circle,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 18),

              // 3 Hero Cards (Stay, Event Halls, Ride) in a row matching 38.png
              Row(
                children: [
                  Expanded(
                    child: _buildHeroCard(
                      title: 'Stay',
                      subtitle: 'Find a comfortable place to stay that feels relaxing',
                      iconAsset: 'assets/images/hero_stay_3d_icon.png',
                      fallbackIcon: Icons.home_rounded,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (context) => const StayRideSearchScreen()),
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _buildHeroCard(
                      title: 'Event Halls',
                      subtitle: 'Find the perfect venue for your special occasion',
                      iconAsset: 'assets/images/hero_event_3d_icon.png',
                      fallbackIcon: Icons.celebration_rounded,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const EventSearchScreen(),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _buildHeroCard(
                      title: 'Ride',
                      subtitle: 'Find convenient rides to your destinations',
                      iconAsset: 'assets/images/hero_ride_3d_icon.png',
                      fallbackIcon: Icons.directions_car_rounded,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (context) => const RideSearchMapScreen()),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
      ],
    );
  }

  Widget _buildHeroCard({
    required String title,
    required String subtitle,
    required String iconAsset,
    required IconData fallbackIcon,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 148,
        padding: const EdgeInsets.fromLTRB(10, 12, 10, 10),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF7B4EF2), Color(0xFF5A2EC6)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.white.withValues(alpha: 0.22), width: 1),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.12),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 9.5,
                    color: Colors.white.withValues(alpha: 0.88),
                    height: 1.25,
                  ),
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Image.asset(
                  iconAsset,
                  width: 42,
                  height: 42,
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => Icon(
                    fallbackIcon,
                    color: Colors.white,
                    size: 28,
                  ),
                ),
                Image.asset(
                  'assets/images/hero_chevron_right_badge.png',
                  width: 26,
                  height: 26,
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => Container(
                    width: 26,
                    height: 26,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.22),
                      shape: BoxShape.circle,
                    ),
                    child: const Center(
                      child: Icon(Icons.chevron_right_rounded, color: Colors.white, size: 18),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // 2. Explore Your Next Destination Promo Banner matching 38.png
  Widget _buildPromoBanner() {
    return Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Image.asset(
            'assets/images/customer_promo_banner_38.png',
            width: double.infinity,
            fit: BoxFit.fitWidth,
            errorBuilder: (_, __, ___) => Container(
              height: 140,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFE8DEF8), Color(0xFFD0BCFF)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'EXPLORE\nYour Next Destination',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.primary),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Discover amazing places and travel with ease.',
                          style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.flight_takeoff_rounded, size: 48, color: AppColors.primary),
                ],
              ),
            ),
          ),
        ),
    );
  }

  // 3. Section Header with View All -> matching 38.png
  Widget _buildSectionHeader(String title, {VoidCallback? onViewAll}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),
        GestureDetector(
          onTap: onViewAll ?? () => _navigateToStayResults(title),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'View All',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF673AB7),
                ),
              ),
              SizedBox(width: 4),
              Icon(Icons.arrow_forward_rounded, size: 14, color: Color(0xFF673AB7)),
            ],
          ),
        ),
      ],
    );
  }

  // 4. Reusable Horizontal Property Carousel matching 38.png
  Widget _buildPropertyCarousel({
    required List<DashboardPropertyData> items,
    double carouselHeight = 250,
  }) {
    return SizedBox(
      height: carouselHeight,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: items.length,
        separatorBuilder: (_, __) => const SizedBox(width: 14),
        itemBuilder: (context, index) {
          final item = items[index];
          final isFav = _favoriteIds.contains(item.id);
          return _buildPropertyCard(item, isFav);
        },
      ),
    );
  }

  Widget _buildPropertyCard(DashboardPropertyData item, bool isFav) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => PropertyDetailScreen(
              propertyId: item.id,
              query: const StaySearchQuery(),
            ),
          ),
        );
      },
      child: Container(
        width: 172,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border.withValues(alpha: 0.6)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Image with Heart Icon
            Stack(
              children: [
                ClipRRect(
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(16),
                    topRight: Radius.circular(16),
                  ),
                  child: _buildCardImage(item.imageAsset),
                ),
                Positioned(
                  top: 8,
                  right: 8,
                  child: GestureDetector(
                    onTap: () => _toggleFavorite(item.id),
                    child: Container(
                      padding: const EdgeInsets.all(5),
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(color: Colors.black12, blurRadius: 4),
                        ],
                      ),
                      child: Icon(
                        isFav ? Icons.favorite_rounded : Icons.favorite_outline_rounded,
                        color: const Color(0xFFFF5252),
                        size: 15,
                      ),
                    ),
                  ),
                ),
              ],
            ),

            // Card Body Info
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),

                  // Location and Pricing Row
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            const Icon(Icons.location_on_outlined, size: 11, color: Color(0xFFFF5252)),
                            const SizedBox(width: 2),
                            Expanded(
                              child: Text(
                                item.location,
                                style: const TextStyle(fontSize: 10, color: AppColors.textSecondary),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 4),
                      if (item.hasPlatePricing)
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            _buildPlatePriceRow(
                              const Color(0xFF2E7D32),
                              item.vegPrice ?? '₹ 600 / Plate',
                            ),
                            const SizedBox(height: 2),
                            _buildPlatePriceRow(
                              const Color(0xFFD32F2F),
                              item.nonVegPrice ?? '₹ 900 / Plate',
                            ),
                          ],
                        )
                      else if (item.priceUnit.trim() == 'Per Event')
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              item.priceAmount,
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF673AB7),
                              ),
                            ),
                            Text(
                              item.priceUnit.trim(),
                              style: const TextStyle(
                                fontSize: 8.5,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        )
                      else
                        RichText(
                          text: TextSpan(
                            children: [
                              TextSpan(
                                text: item.priceAmount,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF673AB7),
                                ),
                              ),
                              TextSpan(
                                text: item.priceUnit,
                                style: const TextStyle(
                                  fontSize: 9,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),

                  const SizedBox(height: 5),

                  // Rating and Distance Row
                  Row(
                    children: [
                      const Icon(Icons.star_rounded, size: 12, color: Color(0xFFFF9800)),
                      const SizedBox(width: 2),
                      Text(
                        item.rating.toStringAsFixed(1),
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFFE65100),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        item.distance,
                        style: const TextStyle(fontSize: 10, color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlatePriceRow(Color indicatorColor, String priceLabel) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(
            border: Border.all(color: indicatorColor, width: 1),
            borderRadius: BorderRadius.circular(2),
          ),
          child: Center(
            child: Container(
              width: 4.5,
              height: 4.5,
              decoration: BoxDecoration(
                color: indicatorColor,
                shape: BoxShape.circle,
              ),
            ),
          ),
        ),
        const SizedBox(width: 3),
        Text(
          priceLabel,
          style: const TextStyle(
            fontSize: 8.5,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),
      ],
    );
  }

  // 5. Recent Cities Carousel matching 38.png
  Widget _buildRecentCitiesCarousel() {
    final cities = _dashboard?.recentCities ?? [];
    if (cities.isEmpty) return const SizedBox.shrink();
    return SizedBox(
      height: 110,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: cities.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (context, index) {
          final c = cities[index];
          return GestureDetector(
            onTap: () => _navigateToStayResults(c.city),
            child: Column(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: c.image.startsWith('http')
                      ? Image.network(
                          c.image,
                          width: 78,
                          height: 78,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => _cityPlaceholder(),
                        )
                      : c.image.startsWith('assets/')
                          ? Image.asset(
                              c.image,
                              width: 78,
                              height: 78,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => _cityPlaceholder(),
                            )
                          : _cityPlaceholder(),
                ),
                const SizedBox(height: 6),
                Text(c.city, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
              ],
            ),
          );
        },
      ),
    );
  }
  Widget _buildHeritageCarousel() {
    final items = _dashboard?.heritagePlaces ?? [];
    if (items.isEmpty) return const SizedBox.shrink();
    return _buildPropertyCarousel(
      items: _mapDashboardCards(items),
      carouselHeight: 250,
    );
  }
  Widget _buildReviewsCarousel() {
    final revs = _dashboard?.reviews ?? [];
    if (revs.isEmpty) return const SizedBox.shrink();
    return SizedBox(
      height: 170,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: revs.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (context, index) {
          final r = revs[index];
          return Container(
            width: 260,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFEAE6F2)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.star_rounded, color: Color(0xFFFFB800), size: 16),
                    const SizedBox(width: 4),
                    Text('${r.rating}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5)),
                    const Spacer(),
                    Text(r.reviewerCity, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                  ],
                ),
                const SizedBox(height: 6),
                Text(r.targetTitle, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14), maxLines: 1, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 4),
                Expanded(child: Text(r.comment, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary), maxLines: 3, overflow: TextOverflow.ellipsis)),
                Text(r.reviewerName, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600)),
              ],
            ),
          );
        },
      ),
    );
  }
  Widget _buildCardImage(String src) {
    Widget placeholder() => Container(
          height: 128,
          width: double.infinity,
          color: const Color(0xFFF3EDF7),
          child: const Center(
            child: Icon(Icons.villa_rounded, size: 36, color: AppColors.primary),
          ),
        );
    if (src.startsWith('http://') || src.startsWith('https://')) {
      return Image.network(
        src,
        height: 128,
        width: double.infinity,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => placeholder(),
      );
    }
    if (src.startsWith('assets/')) {
      return Image.asset(
        src,
        height: 128,
        width: double.infinity,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => placeholder(),
      );
    }
    return placeholder();
  }

  Widget _cityPlaceholder() => Container(
        width: 78,
        height: 78,
        color: const Color(0xFFF3EDF7),
        child: const Icon(Icons.location_city, size: 36, color: AppColors.primary),
      );

  List<DashboardPropertyData> _mapDashboardCards(List<DashboardCardItem> items) {
    return items
        .map((c) => DashboardPropertyData(
              id: c.propertyId.isNotEmpty ? c.propertyId : c.id,
              title: c.title,
              location: c.location.isNotEmpty ? c.location : c.city,
              priceAmount: '₹${c.pricePerNight.toStringAsFixed(0)}',
              priceUnit: 'Night',
              rating: c.rating,
              distance: c.distanceText,
              imageAsset: c.image,
            ))
        .toList();
  }

  List<DashboardPropertyData> _getRecentSearchItems() =>
      _mapDashboardCards(_dashboard?.recentSearches ?? []);

  List<DashboardPropertyData> _getHotelItems() =>
      _mapDashboardCards(_dashboard?.hotels ?? []);

  List<DashboardPropertyData> _getResortItems() =>
      _mapDashboardCards(_dashboard?.resorts ?? []);

  List<DashboardPropertyData> _getBanquetHallItems() =>
      _mapDashboardCards(_dashboard?.banquetHalls ?? []);

  List<DashboardPropertyData> _getFarmStayItems() =>
      _mapDashboardCards(_dashboard?.farmStays ?? []);

  Widget _buildBottomNavigationBar() {
    return BottomNavigationBar(
      currentIndex: _currentNavIndex,
      onTap: (idx) {
        if (idx == 0) {
          setState(() => _currentNavIndex = 0);
          return;
        }
        final Widget? target = switch (idx) {
          1 => const MyWishlistScreen(),
          2 => const CustomerMyBookingsScreenUpdated(),
          3 => const CustomerMessagesScreen(),
          4 => const CustomerProfileScreen(),
          _ => null,
        };
        if (target != null) {
          Navigator.push(context, MaterialPageRoute(builder: (_) => target));
        }
      },
      type: BottomNavigationBarType.fixed,
      selectedItemColor: AppColors.primary,
      unselectedItemColor: AppColors.textSecondary,
      items: const [
        BottomNavigationBarItem(icon: Icon(Icons.home_rounded), label: 'Home'),
        BottomNavigationBarItem(icon: Icon(Icons.favorite_border_rounded), label: 'Wishlist'),
        BottomNavigationBarItem(icon: Icon(Icons.calendar_today_outlined), label: 'Booking'),
        BottomNavigationBarItem(icon: Icon(Icons.chat_bubble_outline_rounded), label: 'Message'),
        BottomNavigationBarItem(icon: Icon(Icons.person_outline_rounded), label: 'Profile'),
      ],
    );
  }
}

class DashboardPropertyData {
  final String id;
  final String title;
  final String location;
  final String priceAmount;
  final String priceUnit;
  final bool hasPlatePricing;
  final String? vegPrice;
  final String? nonVegPrice;
  final double rating;
  final String distance;
  final String imageAsset;
  final Hotel? hotelRef;

  const DashboardPropertyData({
    required this.id,
    required this.title,
    required this.location,
    required this.priceAmount,
    required this.priceUnit,
    this.hasPlatePricing = false,
    this.vegPrice,
    this.nonVegPrice,
    required this.rating,
    required this.distance,
    required this.imageAsset,
    this.hotelRef,
  });
}