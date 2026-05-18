import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import 'package:cmsc23/providers/auth_provider.dart' as ap;

final _cloudinaryCloudName = dotenv.env['CLOUDINARY_CLOUD_NAME'] ?? '';
final _cloudinaryUploadPreset = dotenv.env['CLOUDINARY_UPLOAD_PRESET'] ?? '';

class EditProfileScreen extends StatefulWidget {
  final Map<String, dynamic> userInfo;

  const EditProfileScreen({super.key, required this.userInfo});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  late TextEditingController _usernameController;
  late TextEditingController _locationController;

  String? _profileImageUrl;
  File? _pickedImage;
  bool _isUploadingImage = false;
  bool _isSaving = false;

  // Location
  final MapController _mapController = MapController();
  late LatLng _pickedLocation;
  bool _isLoadingLocation = true;
  String _resolvedAddress = '';

  // Food preferences
  final List<String> _allTags = [
    'Plant-based',
    'Keto Friendly',
    'Paleo',
    'Dairy-free',
    'Pescatarian',
    'Nut-free',
    'Raw Food',
    'Halal',
    'Kosher',
  ];
  late List<String> _selectedTags;

  // Notification settings
  late bool _notifySuggestions;
  late bool _notifyRequests;
  late bool _notifyPickup;

  @override
  void initState() {
    super.initState();
    final info = widget.userInfo;
    _usernameController = TextEditingController(text: info['username'] ?? '');
    _profileImageUrl = info['profileImageUrl'] ?? '';
    _selectedTags = List<String>.from(info['preferences'] ?? []);
    _resolvedAddress = info['locationAddress'] ?? '';
    _locationController = TextEditingController(text: _resolvedAddress);

    // Initialize map location from stored user data or fallback
    final lat = info['latitude']?.toDouble();
    final lng = info['longitude']?.toDouble();
    _pickedLocation = (lat != null && lng != null)
        ? LatLng(lat, lng)
        : const LatLng(14.1674, 121.2413); // UPLB default

    // Notification defaults (true if not set)
    _notifySuggestions = info['notifySuggestions'] ?? true;
    _notifyRequests = info['notifyRequests'] ?? true;
    _notifyPickup = info['notifyPickup'] ?? true;

    _initLocation();
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  // ── Location helpers ──────────────────────────────────────────────

  Future<void> _initLocation() async {
    // If user already has a stored location, use it; otherwise detect GPS
    final lat = widget.userInfo['latitude']?.toDouble();
    final lng = widget.userInfo['longitude']?.toDouble();
    if (lat != null && lng != null) {
      setState(() => _isLoadingLocation = false);
      // Reverse geocode the stored position if no address stored
      if (_resolvedAddress.isEmpty) {
        _reverseGeocode(_pickedLocation);
      }
    } else {
      await _determinePosition();
    }
  }

  Future<void> _determinePosition() async {
    setState(() => _isLoadingLocation = true);

    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      if (mounted) setState(() => _isLoadingLocation = false);
      return;
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        if (mounted) setState(() => _isLoadingLocation = false);
        return;
      }
    }
    if (permission == LocationPermission.deniedForever) {
      if (mounted) setState(() => _isLoadingLocation = false);
      return;
    }

    try {
      final position = await Geolocator.getCurrentPosition();
      if (mounted) {
        setState(() {
          _pickedLocation = LatLng(position.latitude, position.longitude);
          _isLoadingLocation = false;
        });
        _mapController.move(_pickedLocation, 15.0);
        _reverseGeocode(_pickedLocation);
      }
    } catch (e) {
      if (mounted) setState(() => _isLoadingLocation = false);
    }
  }

  Future<void> _reverseGeocode(LatLng pos) async {
    try {
      final url = Uri.parse(
        'https://nominatim.openstreetmap.org/reverse'
        '?lat=${pos.latitude}&lon=${pos.longitude}&format=json',
      );
      final response = await http.get(
        url,
        headers: {'User-Agent': 'cmsc23-palayok-app'},
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final address = data['address'] as Map<String, dynamic>?;
        if (address != null && mounted) {
          // Build a concise address
          final parts = <String>[
            if (address['road'] != null) address['road'],
            if (address['suburb'] != null) address['suburb'],
            if (address['city'] ??
                address['town'] ??
                address['municipality'] != null)
              address['city'] ??
                  address['town'] ??
                  address['municipality'] ??
                  '',
            if (address['state'] != null) address['state'],
          ].where((s) => s.isNotEmpty).toList();
          setState(() {
            _resolvedAddress = parts.join(', ');
            _locationController.text = _resolvedAddress;
          });
        }
      }
    } catch (_) {
      // Silently fail — user can still save lat/lng
    }
  }

  // ── Image picking & uploading ──────────────────────────────────────

  Future<void> _pickAndUploadImage() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 40,
    );
    if (picked == null) return;

    setState(() {
      _pickedImage = File(picked.path);
      _isUploadingImage = true;
    });

    try {
      final uri = Uri.parse(
        'https://api.cloudinary.com/v1_1/$_cloudinaryCloudName/image/upload',
      );
      final request = http.MultipartRequest('POST', uri)
        ..fields['upload_preset'] = _cloudinaryUploadPreset
        ..files.add(await http.MultipartFile.fromPath('file', picked.path));

      final response = await request.send();
      final body = await response.stream.bytesToString();
      final json = jsonDecode(body) as Map<String, dynamic>;

      if (response.statusCode == 200) {
        setState(() => _profileImageUrl = json['secure_url'] as String);
      } else {
        _showSnack(
          'Upload failed: ${json['error']?['message'] ?? 'Unknown error'}',
        );
        setState(() => _pickedImage = null);
      }
    } catch (e) {
      _showSnack('Upload error: $e');
      setState(() => _pickedImage = null);
    } finally {
      setState(() => _isUploadingImage = false);
    }
  }

  // ── Tag toggling ───────────────────────────────────────────────────

  void _toggleTag(String tag) {
    setState(() {
      _selectedTags.contains(tag)
          ? _selectedTags.remove(tag)
          : _selectedTags.add(tag);
    });
  }

  // ── Save ────────────────────────────────────────────────────────────

  Future<void> _save() async {
    final username = _usernameController.text.trim();
    if (username.isEmpty) {
      _showSnack('Username cannot be empty');
      return;
    }

    setState(() => _isSaving = true);

    final data = <String, dynamic>{
      'username': username,
      'locationAddress': _locationController.text.trim(),
      'latitude': _pickedLocation.latitude,
      'longitude': _pickedLocation.longitude,
      'preferences': _selectedTags,
      'profileImageUrl': _profileImageUrl ?? '',
      'notifySuggestions': _notifySuggestions,
      'notifyRequests': _notifyRequests,
      'notifyPickup': _notifyPickup,
    };

    final error = await context.read<ap.AuthProvider>().updateProfile(data);

    if (!mounted) return;
    setState(() => _isSaving = false);

    if (error != null) {
      _showSnack('Failed to save: $error');
    } else {
      _showSnack('Profile updated!');
      Navigator.pop(context, true); // true = changed
    }
  }

  void _showSnack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  // ── UI helpers ─────────────────────────────────────────────────────

  Widget _sectionTitle(String text, BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 28, bottom: 12),
    child: Text(
      text,
      style: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w800,
        letterSpacing: 1.2,
        color: Theme.of(context).colorScheme.secondary,
      ),
    ),
  );

  Widget _fieldLabel(String text, BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Text(
      text,
      style: TextStyle(
        fontSize: 10,
        fontWeight: FontWeight.bold,
        color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6),
        letterSpacing: 1,
      ),
    ),
  );

  // ── Build ──────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final email = widget.userInfo['email'] ?? '';
    final green = Theme.of(context).colorScheme.secondary;
    final greenLight = Theme.of(
      context,
    ).colorScheme.primary.withValues(alpha: 0.15);
    final fillColor = Theme.of(context).colorScheme.surfaceContainerHighest;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: green),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Edit Profile',
          style: TextStyle(
            color: green,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ── Profile picture ────────────────────────────────────
            Center(
              child: GestureDetector(
                onTap: _isUploadingImage ? null : _pickAndUploadImage,
                child: Column(
                  children: [
                    Stack(
                      children: [
                        CircleAvatar(
                          radius: 52,
                          backgroundColor: Colors.grey.shade200,
                          backgroundImage: _pickedImage != null
                              ? FileImage(_pickedImage!)
                              : (_profileImageUrl != null &&
                                        _profileImageUrl!.isNotEmpty
                                    ? NetworkImage(_profileImageUrl!)
                                          as ImageProvider
                                    : null),
                          child:
                              (_pickedImage == null &&
                                  (_profileImageUrl == null ||
                                      _profileImageUrl!.isEmpty))
                              ? const Icon(
                                  Icons.person,
                                  size: 48,
                                  color: Colors.grey,
                                )
                              : null,
                        ),
                        // Camera badge
                        Positioned(
                          bottom: 0,
                          right: 0,
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: green,
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 2),
                            ),
                            child: _isUploadingImage
                                ? const SizedBox(
                                    width: 14,
                                    height: 14,
                                    child: CircularProgressIndicator(
                                      color: Colors.white,
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(
                                    Icons.camera_alt,
                                    size: 14,
                                    color: Colors.white,
                                  ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Update Picture',
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey.shade600,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // ── Personal Details ───────────────────────────────────
            _sectionTitle('PERSONAL DETAILS', context),

            _fieldLabel('USERNAME', context),
            TextField(
              controller: _usernameController,
              style: const TextStyle(fontSize: 14),
              decoration: InputDecoration(
                prefixIcon: Icon(Icons.person_outline, color: green, size: 20),
                filled: true,
                fillColor: fillColor,
                contentPadding: const EdgeInsets.symmetric(vertical: 14),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 16),

            _fieldLabel('EMAIL ADDRESS', context),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
              decoration: BoxDecoration(
                color: fillColor,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Icon(Icons.mail_outline, color: green, size: 20),
                  const SizedBox(width: 12),
                  Text(
                    email,
                    style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            _fieldLabel('LOCATION', context),
            // Interactive map picker
            Container(
              height: 200,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 10,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Stack(
                  children: [
                    FlutterMap(
                      mapController: _mapController,
                      options: MapOptions(
                        initialCenter: _pickedLocation,
                        initialZoom: 15.0,
                        onPositionChanged: (position, hasGesture) {
                          if (hasGesture) {
                            setState(() => _pickedLocation = position.center);
                          }
                        },
                        onMapEvent: (event) {
                          // Reverse geocode when user stops dragging
                          if (event is MapEventMoveEnd) {
                            _reverseGeocode(_pickedLocation);
                          }
                        },
                      ),
                      children: [
                        TileLayer(
                          urlTemplate:
                              'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                          userAgentPackageName: 'com.cmsc23.elbites',
                        ),
                      ],
                    ),
                    // Fixed center pin
                    _isLoadingLocation
                        ? Center(child: CircularProgressIndicator(color: green))
                        : Center(
                            child: Icon(
                              Icons.location_on,
                              color: green,
                              size: 44,
                            ),
                          ),
                    // Recenter button
                    Positioned(
                      bottom: 10,
                      right: 10,
                      child: FloatingActionButton.small(
                        backgroundColor: Colors.white,
                        onPressed: _determinePosition,
                        child: Icon(Icons.my_location, color: green),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            // Editable address field (auto-filled from map, manually editable)
            TextField(
              controller: _locationController,
              style: const TextStyle(fontSize: 13),
              decoration: InputDecoration(
                prefixIcon: Icon(
                  Icons.location_on_outlined,
                  color: green,
                  size: 20,
                ),
                hintText: 'Address (auto-filled from map)',
                hintStyle: TextStyle(
                  color: Theme.of(
                    context,
                  ).colorScheme.onSurface.withValues(alpha: 0.4),
                ),
                filled: true,
                fillColor: fillColor,
                contentPadding: const EdgeInsets.symmetric(vertical: 14),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide.none,
                ),
              ),
            ),

            // ── Food Preferences ───────────────────────────────────
            _sectionTitle('FOOD PREFERENCES', context),
            Wrap(
              spacing: 10,
              runSpacing: 12,
              children: _allTags.map((tag) {
                final isSelected = _selectedTags.contains(tag);
                return GestureDetector(
                  onTap: () => _toggleTag(tag),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? greenLight
                          : Theme.of(context).colorScheme.surface,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: isSelected
                            ? green.withValues(alpha: 0.5)
                            : Colors.grey.shade300,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          tag,
                          style: TextStyle(
                            fontSize: 13,
                            color: isSelected
                                ? green
                                : Theme.of(context).colorScheme.onSurface
                                      .withValues(alpha: 0.6),
                            fontWeight: isSelected
                                ? FontWeight.bold
                                : FontWeight.normal,
                          ),
                        ),
                        if (isSelected) ...[
                          const SizedBox(width: 4),
                          Icon(Icons.check, size: 14, color: green),
                        ] else ...[
                          const SizedBox(width: 4),
                          Icon(
                            Icons.add,
                            size: 14,
                            color: Colors.grey.shade400,
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),

            // ── Notification Settings ──────────────────────────────
            _sectionTitle('NOTIFICATION SETTINGS', context),
            _buildSwitch('Suggestions', _notifySuggestions, (v) {
              setState(() => _notifySuggestions = v);
            }, context),
            const Divider(height: 1),
            _buildSwitch('Requests', _notifyRequests, (v) {
              setState(() => _notifyRequests = v);
            }, context),
            const Divider(height: 1),
            _buildSwitch('Pickup', _notifyPickup, (v) {
              setState(() => _notifyPickup = v);
            }, context),

            const SizedBox(height: 32),

            // ── Save button ────────────────────────────────────────
            ElevatedButton(
              onPressed: (_isSaving || _isUploadingImage) ? null : _save,
              style: ElevatedButton.styleFrom(
                backgroundColor: green,
                disabledBackgroundColor: Colors.grey[300],
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                elevation: 0,
              ),
              child: _isSaving
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                  : const Text(
                      'Update Profile',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
            ),

            const SizedBox(height: 12),

            // ── Cancel button ──────────────────────────────────────
            OutlinedButton(
              onPressed: () => Navigator.pop(context),
              style: OutlinedButton.styleFrom(
                foregroundColor: Theme.of(context).colorScheme.onSurface,
                padding: const EdgeInsets.symmetric(vertical: 16),
                side: BorderSide(color: Colors.grey.shade400),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: const Text(
                'Cancel Changes',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
              ),
            ),

            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _buildSwitch(
    String label,
    bool value,
    ValueChanged<bool> onChanged,
    BuildContext context,
  ) {
    final green = Theme.of(context).colorScheme.secondary;
    final greenLight = Theme.of(
      context,
    ).colorScheme.primary.withValues(alpha: 0.15);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 15,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeThumbColor: green,
            activeTrackColor: greenLight,
          ),
        ],
      ),
    );
  }
}
