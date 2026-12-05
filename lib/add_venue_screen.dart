import 'dart:io';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart' as auth;
import 'package:image_picker/image_picker.dart';
import 'services/venue_service.dart';
import 'venue_verification_screen.dart';
import 'models/venue_model.dart';

class AddVenueScreen extends StatefulWidget {
  const AddVenueScreen({super.key});

  @override
  State<AddVenueScreen> createState() => _AddVenueScreenState();
}

class _AddVenueScreenState extends State<AddVenueScreen> {
  final _formKey = GlobalKey<FormState>();
  final _venueNameController = TextEditingController();
  final _addressController = TextEditingController();
  final _cityController = TextEditingController();
  final _priceController = TextEditingController();
  final _descriptionController = TextEditingController();

  String? selectedGameType;
  List<String> selectedAmenities = [];
  String? openingTime;
  String? closingTime;
  File? _selectedImage;
  final ImagePicker _picker = ImagePicker();

  final List<String> gameTypes = [
    'Badminton',
    'Padel Tennis',
    'Swimming',
    'Table Tennis',
    'Indoor Cricket',
  ];

  final List<Map<String, dynamic>> amenities = [
    {'icon': Icons.local_parking, 'name': 'Parking'},
    {'icon': Icons.wifi, 'name': 'Wi-Fi'},
    {'icon': Icons.restaurant, 'name': 'Cafeteria'},
    {'icon': Icons.wc, 'name': 'Restrooms'},
    {'icon': Icons.sports_bar, 'name': 'Locker Room'},
    {'icon': Icons.ac_unit, 'name': 'AC'},
    {'icon': Icons.water_drop, 'name': 'Water'},
    {'icon': Icons.local_hospital, 'name': 'First Aid'},
  ];

  final List<String> timeSlots = [
    '06:00 AM - 08:00 AM',
    '08:00 AM - 10:00 AM',
    '10:00 AM - 12:00 PM',
    '12:00 PM - 02:00 PM',
    '02:00 PM - 04:00 PM',
    '04:00 PM - 06:00 PM',
    '06:00 PM - 08:00 PM',
    '08:00 PM - 10:00 PM',
  ];

  @override
  void dispose() {
    _venueNameController.dispose();
    _addressController.dispose();
    _cityController.dispose();
    _priceController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
    if (image != null) {
      setState(() {
        _selectedImage = File(image.path);
      });
    }
  }

  Future<void> _handleSubmit() async {
    if (_formKey.currentState!.validate()) {
      if (selectedGameType == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please select a game type'),
            backgroundColor: Color(0xFFEF4444),
          ),
        );
        return;
      }

      if (openingTime == null || closingTime == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please select opening and closing hours'),
            backgroundColor: Color(0xFFEF4444),
          ),
        );
        return;
      }

      try {
        // Show loading
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) => const Center(child: CircularProgressIndicator()),
        );

        final venueService = VenueService();
        String? imageUrl;

        // Upload Image if selected
        if (_selectedImage != null) {
          imageUrl = await venueService.uploadVenueImage(_selectedImage!);
        }

        final currentUser = auth.FirebaseAuth.instance.currentUser;
        if (currentUser == null) throw 'User not authenticated';

        // Prepare venue data
        final venueData = {
          'ownerId': currentUser.uid,
          'name': _venueNameController.text.trim(),
          'gameType': selectedGameType!,
          'address': _addressController.text.trim(),
          'city': _cityController.text.trim(),
          'price': double.parse(_priceController.text),
          'description': _descriptionController.text.trim(),
          'amenities': selectedAmenities,
          'timeSlots': <String>[],
          'startTime': openingTime,
          'endTime': closingTime,
          'imageUrl': imageUrl,
          'createdAt': DateTime.now(),
        };

        final docId = await venueService.addVenue(
          name: venueData['name'] as String,
          gameType: venueData['gameType'] as String,
          address: venueData['address'] as String,
          city: venueData['city'] as String,
          price: venueData['price'] as double,
          description: venueData['description'] as String,
          amenities: venueData['amenities'] as List<String>,
          timeSlots: venueData['timeSlots'] as List<String>,
          startTime: venueData['startTime'] as String?,
          endTime: venueData['endTime'] as String?,
          imageUrl: venueData['imageUrl'] as String?,
        );

        // Hide loading
        if (mounted) Navigator.pop(context);

        if (mounted) {
          // Create full venue object for the verification screen
          final newVenue = Venue(
            id: docId,
            ownerId: venueData['ownerId'] as String,
            name: venueData['name'] as String,
            gameType: venueData['gameType'] as String,
            address: venueData['address'] as String,
            city: venueData['city'] as String,
            price: venueData['price'] as double,
            description: venueData['description'] as String,
            amenities: venueData['amenities'] as List<String>,
            timeSlots: venueData['timeSlots'] as List<String>,
            startTime: venueData['startTime'] as String?,
            endTime: venueData['endTime'] as String?,
            imageUrl: venueData['imageUrl'] as String?,
            isVerified: false,
            createdAt: venueData['createdAt'] as DateTime,
          );
          
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (context) => VenueVerificationScreen(venue: newVenue),
            ),
          );
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Venue added! Now let\'s verify it.'),
              backgroundColor: Color(0xFF10B981),
            ),
          );
        }
      } catch (e) {
        // Hide loading
        if (mounted) Navigator.pop(context);

        // Show error
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(e.toString()),
              backgroundColor: const Color(0xFFEF4444),
            ),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0B1221),
      body: SafeArea(
        child: Column(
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
                        color: const Color(0xFF1E293B),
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
                  const Text(
                    'Add New Venue',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),

            // Form
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Image Picker
                      GestureDetector(
                        onTap: _pickImage,
                        child: Container(
                          height: 200,
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: const Color(0xFF1E293B),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: const Color(0xFF334155),
                              width: 2,
                              style: BorderStyle.solid,
                            ),
                            image: _selectedImage != null
                                ? DecorationImage(
                                    image: FileImage(_selectedImage!),
                                    fit: BoxFit.cover,
                                  )
                                : null,
                          ),
                          child: _selectedImage == null
                              ? Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.add_photo_alternate_outlined,
                                      size: 48,
                                      color: Colors.grey[400],
                                    ),
                                    const SizedBox(height: 12),
                                    Text(
                                      'Add Venue Photo',
                                      style: TextStyle(
                                        color: Colors.grey[400],
                                        fontSize: 16,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                )
                              : null,
                        ),
                      ),

                      const SizedBox(height: 24),

                      // Venue Name
                      _buildTextField(
                        controller: _venueNameController,
                        label: 'Venue Name',
                        hint: 'Enter venue name',
                        icon: Icons.store,
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Please enter venue name';
                          }
                          return null;
                        },
                      ),

                      const SizedBox(height: 20),

                      // Game Type
                      _buildSectionTitle('Game Type'),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        children: gameTypes.map((game) {
                          final isSelected = selectedGameType == game;
                          return GestureDetector(
                            onTap: () {
                              setState(() {
                                selectedGameType = game;
                              });
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                                vertical: 12,
                              ),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? const Color(0xFF3B82F6)
                                    : const Color(0xFF1E293B),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: isSelected
                                      ? const Color(0xFF3B82F6)
                                      : const Color(0xFF334155),
                                ),
                              ),
                              child: Text(
                                game,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: isSelected
                                      ? Colors.white
                                      : Colors.grey[400],
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),

                      const SizedBox(height: 24),

                      // Address
                      _buildTextField(
                        controller: _addressController,
                        label: 'Address',
                        hint: 'Enter venue address',
                        icon: Icons.location_on,
                        maxLines: 2,
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Please enter address';
                          }
                          return null;
                        },
                      ),

                      const SizedBox(height: 20),

                      // City
                      _buildTextField(
                        controller: _cityController,
                        label: 'City',
                        hint: 'Enter city',
                        icon: Icons.location_city,
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Please enter city';
                          }
                          return null;
                        },
                      ),

                      const SizedBox(height: 20),

                      // Price
                      _buildTextField(
                        controller: _priceController,
                        label: 'Price per Hour (Rs.)',
                        hint: 'Enter price',
                        icon: Icons.payments_outlined,
                        keyboardType: TextInputType.number,
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Please enter price';
                          }
                          if (double.tryParse(value) == null) {
                            return 'Please enter a valid number';
                          }
                          return null;
                        },
                      ),

                      const SizedBox(height: 20),

                      // Description
                      _buildTextField(
                        controller: _descriptionController,
                        label: 'Description',
                        hint: 'Enter venue description',
                        icon: Icons.description,
                        maxLines: 3,
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Please enter description';
                          }
                          return null;
                        },
                      ),

                      const SizedBox(height: 24),

                      // Amenities
                      _buildSectionTitle('Amenities'),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        children: amenities.map((amenity) {
                          final isSelected = selectedAmenities.contains(amenity['name']);
                          return GestureDetector(
                            onTap: () {
                              setState(() {
                                if (isSelected) {
                                  selectedAmenities.remove(amenity['name']);
                                } else {
                                  selectedAmenities.add(amenity['name']);
                                }
                              });
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? const Color(0xFF3B82F6)
                                    : const Color(0xFF1E293B),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: isSelected
                                      ? const Color(0xFF3B82F6)
                                      : const Color(0xFF334155),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    amenity['icon'],
                                    size: 18,
                                    color: isSelected
                                        ? Colors.white
                                        : Colors.grey[400],
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    amenity['name'],
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: isSelected
                                          ? Colors.white
                                          : Colors.grey[400],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }).toList(),
                      ),

                      const SizedBox(height: 24),

                      // Time Slots
                      _buildSectionTitle('Operating Hours'),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              value: openingTime,
                              decoration: InputDecoration(
                                labelText: 'Opens at',
                                labelStyle: const TextStyle(color: Colors.grey),
                                filled: true,
                                fillColor: const Color(0xFF1E293B),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: const BorderSide(color: Color(0xFF334155)),
                                ),
                              ),
                              dropdownColor: const Color(0xFF1E293B),
                              style: const TextStyle(color: Colors.white),
                              items: timeSlots.map((slot) {
                                return DropdownMenuItem(
                                  value: slot.split(' - ')[0],
                                  child: Text(slot.split(' - ')[0]),
                                );
                               }).toList(),
                              onChanged: (value) {
                                setState(() {
                                  openingTime = value;
                                });
                              },
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              value: closingTime,
                              decoration: InputDecoration(
                                labelText: 'Closes at',
                                labelStyle: const TextStyle(color: Colors.grey),
                                filled: true,
                                fillColor: const Color(0xFF1E293B),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: const BorderSide(color: Color(0xFF334155)),
                                ),
                              ),
                              dropdownColor: const Color(0xFF1E293B),
                              style: const TextStyle(color: Colors.white),
                              items: timeSlots.map((slot) {
                                return DropdownMenuItem(
                                  value: slot.split(' - ')[1],
                                  child: Text(slot.split(' - ')[1]),
                                );
                               }).toList(),
                              onChanged: (value) {
                                setState(() {
                                  closingTime = value;
                                });
                              },
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 32),
                    ],
                  ),
                ),
              ),
            ),

            // Submit Button
            Padding(
              padding: const EdgeInsets.all(24.0),
              child: SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: _handleSubmit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF3B82F6),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 0,
                  ),
                  child: const Text(
                    'Add Venue',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.bold,
        color: Colors.white,
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    TextInputType? keyboardType,
    int maxLines = 1,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          maxLines: maxLines,
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(
              color: Colors.grey[600],
              fontSize: 14,
            ),
            filled: true,
            fillColor: const Color(0xFF1E293B),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                color: Color(0xFF334155),
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                color: Color(0xFF334155),
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                color: Color(0xFF3B82F6),
                width: 2,
              ),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                color: Color(0xFFEF4444),
              ),
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 16,
            ),
            prefixIcon: Icon(
              icon,
              color: Colors.grey[500],
              size: 20,
            ),
          ),
          validator: validator,
        ),
      ],
    );
  }
}