import 'package:flutter/material.dart';
import 'models/venue_model.dart';
import 'models/user_model.dart' as app;
import 'services/user_service.dart';
import 'services/auth_service.dart';
import 'services/venue_service.dart';
import 'utils/constants.dart';
import 'widgets/venue_card.dart';
import 'widgets/empty_state_widget.dart';

class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key});

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  final UserService _userService = UserService();
  final AuthService _authService = AuthService();
  final VenueService _venueService = VenueService();

  @override
  Widget build(BuildContext context) {
    final currentUser = _authService.currentFirebaseUser;

    if (currentUser == null) {
      return const Scaffold(
        backgroundColor: AppColors.background,
        body: Center(child: Text('Please login to see favorites')),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(
          'My Favorites',
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
        ),
        backgroundColor: AppColors.background,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: StreamBuilder<app.User?>(
        stream: _userService.getUserStream(currentUser.uid),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: AppColors.primary));
          }

          if (!snapshot.hasData || snapshot.data == null) {
            return const EmptyStateWidget(
              icon: Icons.favorite_border,
              title: 'No Favorites Yet',
              message: 'Start adding venues to your wishlist!',
            );
          }

          final user = snapshot.data!;
          final favoriteIds = user.favorites;

          if (favoriteIds.isEmpty) {
            return const EmptyStateWidget(
              icon: Icons.favorite_border,
              title: 'Empty Wishlist',
              message: 'Venues you heart will appear here.',
            );
          }

          return StreamBuilder<List<Venue>>(
            stream: _venueService.getVenuesByIds(favoriteIds),
            builder: (context, venueSnapshot) {
              if (venueSnapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator(color: AppColors.primary));
              }

              final favoriteVenues = venueSnapshot.data
                      ?.where((v) => favoriteIds.contains(v.id))
                      .toList() ??
                  [];

              if (favoriteVenues.isEmpty) {
                return const EmptyStateWidget(
                  icon: Icons.favorite_border,
                  title: 'Venues Not Found',
                  message: 'The venues in your wishlist may have been removed.',
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.all(24),
                itemCount: favoriteVenues.length,
                itemBuilder: (context, index) {
                  final venue = favoriteVenues[index];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: VenueCard(
                      venue: venue,
                      isFavorite: true,
                      onFavoriteToggle: () {
                        _userService.toggleFavorite(user.uid, venue.id);
                      },
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}
