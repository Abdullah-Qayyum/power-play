import 'package:flutter/material.dart';
import 'services/venue_service.dart';
import 'widgets/venue_card.dart' as common;
import 'services/user_service.dart';
import 'services/auth_service.dart';
import 'models/user_model.dart' as app;
import 'models/venue_model.dart';
import 'utils/constants.dart';

class GameVenuesScreen extends StatefulWidget {
  final String gameName;
  final String gamePrice;

  const GameVenuesScreen({
    super.key,
    required this.gameName,
    required this.gamePrice,
  });

  @override
  State<GameVenuesScreen> createState() => _GameVenuesScreenState();
}

class _GameVenuesScreenState extends State<GameVenuesScreen> {
  final VenueService _venueService = VenueService();
  final UserService _userService = UserService();
  final AuthService _authService = AuthService();
  String _selectedFilter = 'All';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.all(24.0),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.arrow_back_ios_new,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.gameName,
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Filter Chips
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24.0),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    FilterChip(
                      label: 'All',
                      isSelected: _selectedFilter == 'All',
                      onTap: () {
                        setState(() {
                          _selectedFilter = 'All';
                        });
                      },
                    ),
                    const SizedBox(width: 12),
                    FilterChip(
                      label: 'Top Rated',
                      isSelected: _selectedFilter == 'Top Rated',
                      onTap: () {
                        setState(() {
                          _selectedFilter = 'Top Rated';
                        });
                      },
                    ),
                    const SizedBox(width: 12),
                    FilterChip(
                      label: 'Active',
                      isSelected: _selectedFilter == 'Active',
                      onTap: () {
                        setState(() {
                          _selectedFilter = 'Active';
                        });
                      },
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 24),

            // Venues List with StreamBuilder
            Expanded(
              child: StreamBuilder<List<Venue>>(
                stream: _venueService.getVenuesByGameType(widget.gameName),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(
                      child: CircularProgressIndicator(
                        color: AppColors.primary,
                      ),
                    );
                  }

                  if (snapshot.hasError) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.error_outline,
                            size: 64,
                            color: AppColors.error,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Error loading venues',
                            style: TextStyle(
                              fontSize: 18,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            snapshot.error.toString(),
                            style: TextStyle(
                              fontSize: 14,
                              color: AppColors.textTertiary,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    );
                  }

                  final venues = snapshot.data ?? [];

                  if (venues.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.sports_outlined,
                            size: 64,
                            color: AppColors.textSecondary,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'No venues available',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Check back later for ${widget.gameName} venues',
                            style: TextStyle(
                              fontSize: 14,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    );
                  }

                  return StreamBuilder<app.User?>(
                    stream: _authService.currentFirebaseUser != null
                        ? _userService.getUserStream(_authService.currentFirebaseUser!.uid)
                        : Stream.value(null),
                    builder: (context, userSnapshot) {
                      final user = userSnapshot.data;
                      
                      return ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 24.0),
                        itemCount: venues.length,
                        itemBuilder: (context, index) {
                          final venue = venues[index];
                          final isFavorite = user?.favorites.contains(venue.id) ?? false;

                          return Padding(
                            padding: const EdgeInsets.only(bottom: 16.0),
                            child: common.VenueCard(
                              venue: venue,
                              isFavorite: isFavorite,
                              onFavoriteToggle: () {
                                if (user != null) {
                                  _userService.toggleFavorite(user.uid, venue.id);
                                } else {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(content: Text('Please login to add favorites')),
                                  );
                                }
                              },
                            ),
                          );
                        },
                      );
                    }
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Filter Chip Widget
class FilterChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const FilterChip({
    super.key,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? AppColors.primary : Colors.transparent,
            width: 1,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: isSelected ? Colors.white : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}

// Venue Card Widget removed, using d:\PowerPlay\lib\widgets\venue_card.dart instead