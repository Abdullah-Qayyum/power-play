import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'models/venue_model.dart';
import 'services/verification_service.dart';
import 'utils/constants.dart';

class VenueVerificationScreen extends StatefulWidget {
  final Venue venue;

  const VenueVerificationScreen({super.key, required this.venue});

  @override
  State<VenueVerificationScreen> createState() => _VenueVerificationScreenState();
}

class _VenueVerificationScreenState extends State<VenueVerificationScreen> {
  final VerificationService _verificationService = VerificationService();
  final ImagePicker _picker = ImagePicker();

  File? _businessId;
  File? _cnicFront;
  File? _utilityBill;
  bool _isUploading = false;

  Future<void> _pickImage(String type) async {
    final XFile? image = await _picker.pickImage(source: ImageSource.gallery, imageQuality: 70);
    if (image != null) {
      setState(() {
        if (type == 'business') _businessId = File(image.path);
        if (type == 'cnic') _cnicFront = File(image.path);
        if (type == 'utility') _utilityBill = File(image.path);
      });
    }
  }

  Future<void> _handleSubmit() async {
    if (_businessId == null || _cnicFront == null || _utilityBill == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please upload all required documents')),
      );
      return;
    }

    setState(() => _isUploading = true);

    try {
      final List<String> urls = [];
      
      // Upload Business ID
      final businessUrl = await _verificationService.uploadDocument(
        file: _businessId!,
        venueId: widget.venue.id,
        documentType: 'business_registration',
      );
      urls.add(businessUrl);

      // Upload CNIC
      final cnicUrl = await _verificationService.uploadDocument(
        file: _cnicFront!,
        venueId: widget.venue.id,
        documentType: 'cnic_verification',
      );
      urls.add(cnicUrl);

      // Upload Utility Bill
      final utilityUrl = await _verificationService.uploadDocument(
        file: _utilityBill!,
        venueId: widget.venue.id,
        documentType: 'utility_bill',
      );
      urls.add(utilityUrl);

      await _verificationService.submitVerificationRequest(
        venueId: widget.venue.id,
        documentUrls: urls,
      );

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Verification request submitted successfully!')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Submission failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final status = widget.venue.verificationStatus;
    final isPending = status == VerificationStatus.pending;
    final isApproved = status == VerificationStatus.approved;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Venue Verification',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildStatusHeader(status),
            const SizedBox(height: 32),
            if (widget.venue.adminNotes != null && !isApproved) ...[
              _buildAdminNotes(widget.venue.adminNotes!),
              const SizedBox(height: 32),
            ],
            const Text(
              'Required Documents',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Upload clear photos of the following documents to verify your venue.',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 14),
            ),
            const SizedBox(height: 24),
            _buildUploadCard(
              title: 'Business Registration',
              subtitle: 'Certificate of incorporation or business permit',
              icon: Icons.business_center_outlined,
              file: _businessId,
              onTap: isPending || isApproved ? null : () => _pickImage('business'),
            ),
            const SizedBox(height: 16),
            _buildUploadCard(
              title: 'Owner Identification',
              subtitle: 'Clear photo of CNIC or National ID',
              icon: Icons.badge_outlined,
              file: _cnicFront,
              onTap: isPending || isApproved ? null : () => _pickImage('cnic'),
            ),
            const SizedBox(height: 16),
            _buildUploadCard(
              title: 'Proof of Address',
              subtitle: 'Electricity, gas, or water bill (last 3 months)',
              icon: Icons.location_on_outlined,
              file: _utilityBill,
              onTap: isPending || isApproved ? null : () => _pickImage('utility'),
            ),
            const SizedBox(height: 48),
            if (!isPending && !isApproved)
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: _isUploading ? null : _handleSubmit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: _isUploading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Text(
                          'Submit for Verification',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusHeader(VerificationStatus status) {
    Color color;
    IconData icon;
    String text;

    switch (status) {
      case VerificationStatus.approved:
        color = AppColors.success;
        icon = Icons.verified;
        text = 'Verified';
        break;
      case VerificationStatus.pending:
        color = AppColors.accent;
        icon = Icons.hourglass_empty;
        text = 'Pending Review';
        break;
      case VerificationStatus.rejected:
        color = AppColors.error;
        icon = Icons.error_outline;
        text = 'Rejected';
        break;
      default:
        color = AppColors.textSecondary;
        icon = Icons.info_outline;
        text = 'Not Verified';
    }

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 48),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  text,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
                Text(
                  'Venue ID: ${widget.venue.id.substring(0, 8).toUpperCase()}',
                  style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAdminNotes(String notes) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.error.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.error.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.feedback_outlined, color: AppColors.error, size: 18),
              SizedBox(width: 8),
              Text(
                'Admin Feedback',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: AppColors.error,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            notes,
            style: const TextStyle(color: Colors.white70, fontSize: 14),
          ),
        ],
      ),
    );
  }

  Widget _buildUploadCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required File? file,
    required VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: file != null ? AppColors.primary : AppColors.surfaceLight,
            width: file != null ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                file != null ? Icons.check_circle : icon,
                color: file != null ? AppColors.success : AppColors.primary,
                size: 24,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  Text(
                    file != null ? 'Document uploaded' : subtitle,
                    style: TextStyle(
                      color: file != null ? AppColors.success : AppColors.textSecondary,
                      fontSize: 12,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            if (onTap != null)
               Icon(Icons.add_a_photo_outlined, color: AppColors.textTertiary, size: 20),
          ],
        ),
      ),
    );
  }
}
