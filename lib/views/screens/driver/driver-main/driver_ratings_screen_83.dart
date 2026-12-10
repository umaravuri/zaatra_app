import 'package:flutter/material.dart';
import 'driver_ratings_reviews_screen_113.dart';

typedef DriverRatingsScreen = RatingsScreen83;

class RatingsScreen83 extends StatelessWidget {
  final String? rideId;
  final String? driverId;

  const RatingsScreen83({Key? key, this.rideId, this.driverId}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return DriverRatingsReviewsScreen(
      rideId: rideId,
      driverId: driverId,
    );
  }
}
