import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:io';
import 'dart:math';
import 'package:flutter_animate/flutter_animate.dart';

class AddOfferPage extends StatefulWidget {
  const AddOfferPage({super.key});

  @override
  State<AddOfferPage> createState() => _AddOfferPageState();
}

class _AddOfferPageState extends State<AddOfferPage> {
  final _formKey = GlobalKey<FormState>();
  final Color primaryColor = const Color(0xFF5A34A2);
  final Color secondaryColor = Colors.black;
  final Color accentColor = const Color(0xFFFF6EC7);
  final Color lightPurple = const Color(0xFFF9F5FF);
  final Color borderColor = const Color(0xFFCBB8ED);

  // Form fields
  String _placeName = '';
  String _displayName = '';
  String _originalPrice = '';
  String _discountPercentage = '';
  String _offerDetails = '';
  String _pointsRequired = '';
  File? _logoImage;
  bool _isUploading = false;
  String? _userProfileImage;

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;

  @override
  void initState() {
    super.initState();
    _fetchUserProfileImage();
  }

  Future<void> _fetchUserProfileImage() async {
    final user = _auth.currentUser;
    if (user != null) {
      try {
        final userDoc = await _firestore.collection('users').doc(user.uid).get();
        if (userDoc.exists) {
          setState(() {
            _userProfileImage = userDoc.data()?['profileImage'];
          });
        }
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error fetching profile image: $e')),
        );
      }
    }
  }

  List<String> _generatePromoCodes() {
    final random = Random();
    final codes = <String>{};
    
    while (codes.length < 2000) {
      final code = (10000 + random.nextInt(90000)).toString();
      codes.add(code);
    }
    
    return codes.toList();
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);

    if (pickedFile != null) {
      setState(() {
        _logoImage = File(pickedFile.path);
      });
    }
  }

  String? _calculateDiscountedPrice() {
    if (_originalPrice.isEmpty || _discountPercentage.isEmpty) return null;
    
    try {
      final original = double.parse(_originalPrice);
      final discount = double.parse(_discountPercentage);
      final discounted = original * (1 - discount / 100);
      return discounted.round().toString();
    } catch (e) {
      return null;
    }
  }

  Future<void> _uploadOffer() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isUploading = true;
    });

    try {
      final user = _auth.currentUser;
      if (user == null) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('User not authenticated')),
        );
        return;
      }

      final discountedPrice = _calculateDiscountedPrice();
      if (discountedPrice == null) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Invalid price or discount values')),
        );
        return;
      }

      final promoCodes = _generatePromoCodes();
      final offerId = _firestore.collection('offers').doc().id;

      String? imageUrl;
      if (_logoImage != null) {
        final ref = _storage.ref().child('offer_images/$offerId.jpg');
        await ref.putFile(_logoImage!);
        imageUrl = await ref.getDownloadURL();
      }

      // Get user profile image if not already fetched
      if (_userProfileImage == null) {
        await _fetchUserProfileImage();
      }

      await _firestore.collection('offers').doc(offerId).set({
        'userId': user.uid,
        'placeName': _placeName,
        'displayName': _displayName,
        'originalPrice': _originalPrice,
        'discountPercentage': _discountPercentage,
        'discountedPrice': discountedPrice,
        'offerDetails': _offerDetails,
        'pointsRequired': _pointsRequired,
        'logoUrl': imageUrl,
        'profileImage': _userProfileImage, // Add user profile image to offer
        'codes': promoCodes,
        'usedCodes': [],
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Offer uploaded successfully!')),
      );

      _formKey.currentState!.reset();
      setState(() {
        _logoImage = null;
        _pointsRequired = '';
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error uploading offer: $e')),
      );
    } finally {
      setState(() {
        _isUploading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final discountedPrice = _calculateDiscountedPrice();

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.white,
              Color(0xFFF9F5FF),
            ],
          ),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // صورة المكان مع تأثير Blur
                Stack(
                  alignment: Alignment.center,
                  children: [
                    if (_logoImage != null)
                      Container(
                        height: 180,
                        width: double.infinity,
                        decoration: BoxDecoration(
                          image: DecorationImage(
                            image: FileImage(_logoImage!),
                            fit: BoxFit.cover,
                          ),
                        ),
                        child: BackdropFilter(
                          filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                          child: Container(
                            color: Colors.white.withOpacity(0.2),
                          ),
                        ),
                      ),
                    Container(
                      height: 150,
                      width: 150,
                      margin: const EdgeInsets.only(top: 15),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: Colors.white,
                          width: 3,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.1),
                            blurRadius: 15,
                            spreadRadius: 2,
                          ),
                        ],
                        image: _logoImage != null
                            ? DecorationImage(
                                image: FileImage(_logoImage!),
                                fit: BoxFit.cover,
                              )
                            : null,
                      ),
                      child: _logoImage == null
                          ? Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.add_a_photo,
                                  size: 40,
                                  color: primaryColor,
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Add Logo',
                                  style: GoogleFonts.poppins(
                                    color: primaryColor,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            )
                          : null,
                    ),
                    Positioned(
                      bottom: 10,
                      right: 0,
                      child: FloatingActionButton.small(
                        backgroundColor: primaryColor,
                        onPressed: _pickImage,
                        child: const Icon(Icons.edit, color: Colors.white),
                      ),
                    ),
                  ],
                ).animate().fadeIn(duration: 500.ms),

                const SizedBox(height: 30),

                // Place Name
                TextFormField(
                  style: GoogleFonts.poppins(),
                  decoration: InputDecoration(
                    labelText: 'Place Name',
                    labelStyle: GoogleFonts.poppins(
                      fontWeight: FontWeight.w600,
                      color: secondaryColor.withOpacity(0.7),
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(15),
                      borderSide: BorderSide(color: borderColor),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(15),
                      borderSide: BorderSide(color: borderColor),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderSide: BorderSide(color: primaryColor, width: 2),
                      borderRadius: BorderRadius.circular(15),
                    ),
                    prefixIcon: Icon(Icons.place, color: primaryColor),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please enter the place name';
                    }
                    return null;
                  },
                  onSaved: (value) => _placeName = value!.trim(),
                ).animate().fadeIn(delay: 200.ms).slideX(
                      begin: -20,
                      duration: 400.ms,
                      curve: Curves.easeOutQuint,
                    ),

                const SizedBox(height: 20),

                // Display Name
                TextFormField(
                  style: GoogleFonts.poppins(),
                  decoration: InputDecoration(
                    labelText: 'Display Name',
                    labelStyle: GoogleFonts.poppins(
                      fontWeight: FontWeight.w600,
                      color: secondaryColor.withOpacity(0.7),
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(15),
                      borderSide: BorderSide(color: borderColor),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(15),
                      borderSide: BorderSide(color: borderColor),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderSide: BorderSide(color: primaryColor, width: 2),
                      borderRadius: BorderRadius.circular(15),
                    ),
                    prefixIcon: Icon(Icons.text_fields, color: primaryColor),
                    filled: true,
                    fillColor: Colors.white,
                    counterText: '${_displayName.length}/50',
                    counterStyle: GoogleFonts.poppins(
                      fontSize: 12,
                      color: _displayName.length > 50 
                          ? Colors.red 
                          : secondaryColor.withOpacity(0.5),
                    ),
                  ),
                  maxLength: 50,
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please enter the display name';
                    }
                    if (value.length > 50) {
                      return 'Display name must be 50 characters or less';
                    }
                    return null;
                  },
                  onChanged: (value) {
                    setState(() {
                      _displayName = value;
                    });
                  },
                  onSaved: (value) => _displayName = value!.trim(),
                ).animate().fadeIn(delay: 250.ms).slideX(
                      begin: 20,
                      duration: 400.ms,
                      curve: Curves.easeOutQuint,
                    ),

                const SizedBox(height: 20),

                // Original Price
                Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(15),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.purple.withOpacity(0.05),
                        blurRadius: 10,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: TextFormField(
                    style: GoogleFonts.poppins(
                      fontWeight: FontWeight.w500,
                    ),
                    decoration: InputDecoration(
                      labelText: 'Original Price',
                      labelStyle: GoogleFonts.poppins(
                        fontWeight: FontWeight.w600,
                        color: secondaryColor.withOpacity(0.7),
                      ),
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(15),
                        borderSide: BorderSide.none,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(15),
                        borderSide: BorderSide.none,
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderSide: BorderSide(color: primaryColor, width: 2),
                        borderRadius: BorderRadius.circular(15),
                      ),
                      prefixIcon: Icon(Icons.attach_money, color: primaryColor),
                    ),
                    keyboardType: TextInputType.number,
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Please enter the original price';
                      }
                      if (double.tryParse(value) == null) {
                        return 'Please enter a valid number';
                      }
                      return null;
                    },
                    onSaved: (value) => _originalPrice = value!.trim(),
                    onChanged: (value) {
                      setState(() {
                        _originalPrice = value;
                      });
                    },
                  ),
                ).animate().fadeIn(delay: 300.ms).slideX(
                      begin: 20,
                      duration: 400.ms,
                      curve: Curves.easeOutQuint,
                    ),

                const SizedBox(height: 20),

                // Discount Percentage
                Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(15),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.purple.withOpacity(0.05),
                        blurRadius: 10,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: TextFormField(
                    style: GoogleFonts.poppins(
                      fontWeight: FontWeight.w500,
                    ),
                    decoration: InputDecoration(
                      labelText: 'Discount Percentage',
                      labelStyle: GoogleFonts.poppins(
                        fontWeight: FontWeight.w600,
                        color: secondaryColor.withOpacity(0.7),
                      ),
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(15),
                        borderSide: BorderSide.none,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(15),
                        borderSide: BorderSide.none,
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderSide: BorderSide(color: primaryColor, width: 2),
                        borderRadius: BorderRadius.circular(15),
                      ),
                      prefixIcon: Icon(Icons.percent, color: primaryColor),
                      suffixText: '%',
                    ),
                    keyboardType: TextInputType.number,
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Please enter the discount percentage';
                      }
                      if (double.tryParse(value) == null) {
                        return 'Please enter a valid number';
                      }
                      final discount = double.tryParse(value);
                      if (discount == null || discount <= 0 || discount >= 100) {
                        return 'Discount must be between 0 and 100';
                      }
                      return null;
                    },
                    onSaved: (value) => _discountPercentage = value!.trim(),
                    onChanged: (value) {
                      setState(() {
                        _discountPercentage = value;
                      });
                    },
                  ),
                ).animate().fadeIn(delay: 400.ms).slideX(
                      begin: -20,
                      duration: 400.ms,
                      curve: Curves.easeOutQuint,
                    ),

                const SizedBox(height: 20),

                // Points Required
                Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(15),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.purple.withOpacity(0.05),
                        blurRadius: 10,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: TextFormField(
                    style: GoogleFonts.poppins(
                      fontWeight: FontWeight.w500,
                    ),
                    decoration: InputDecoration(
                      labelText: 'Points Required',
                      labelStyle: GoogleFonts.poppins(
                        fontWeight: FontWeight.w600,
                        color: secondaryColor.withOpacity(0.7),
                      ),
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(15),
                        borderSide: BorderSide.none,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(15),
                        borderSide: BorderSide.none,
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderSide: BorderSide(color: primaryColor, width: 2),
                        borderRadius: BorderRadius.circular(15),
                      ),
                      prefixIcon: Icon(Icons.star, color: accentColor),
                      helperText: '1 minute = 1 point',
                      helperStyle: GoogleFonts.poppins(
                        fontSize: 12,
                        color: secondaryColor.withOpacity(0.5),
                      ),
                    ),
                    keyboardType: TextInputType.number,
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Please enter points required';
                      }
                      if (int.tryParse(value) == null) {
                        return 'Please enter a valid number';
                      }
                      return null;
                    },
                    onSaved: (value) => _pointsRequired = value!.trim(),
                  ),
                ).animate().fadeIn(delay: 500.ms).slideX(
                      begin: 20,
                      duration: 400.ms,
                      curve: Curves.easeOutQuint,
                    ),

                const SizedBox(height: 15),

                // Calculated Discounted Price
                if (discountedPrice != null)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8.0),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: primaryColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(15),
                        border: Border.all(
                          color: primaryColor.withOpacity(0.2),
                          width: 1,
                        ),
                      ),
                      child: RichText(
                        text: TextSpan(
                          style: GoogleFonts.poppins(
                            fontSize: 16,
                            color: primaryColor,
                          ),
                          children: [
                            TextSpan(
                              text: 'Discounted Price: ',
                              style: GoogleFonts.poppins(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            TextSpan(
                              text: '$discountedPrice',
                              style: GoogleFonts.poppins(
                                fontWeight: FontWeight.bold,
                                color: accentColor,
                                fontSize: 18,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ).animate().fadeIn(delay: 600.ms).scale(
                        duration: 500.ms,
                        curve: Curves.elasticOut,
                      ),

                const SizedBox(height: 20),

                // Full Offer Details
                Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(15),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.purple.withOpacity(0.05),
                        blurRadius: 10,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: TextFormField(
                    style: GoogleFonts.poppins(),
                    decoration: InputDecoration(
                      labelText: 'Offer Details',
                      labelStyle: GoogleFonts.poppins(
                        fontWeight: FontWeight.w600,
                        color: secondaryColor.withOpacity(0.7),
                      ),
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(15),
                        borderSide: BorderSide.none,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(15),
                        borderSide: BorderSide.none,
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderSide: BorderSide(color: primaryColor, width: 2),
                        borderRadius: BorderRadius.circular(15),
                      ),
                      prefixIcon:
                          Icon(Icons.description, color: primaryColor),
                    ),
                    maxLines: 4,
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Please enter offer details';
                      }
                      return null;
                    },
                    onSaved: (value) => _offerDetails = value!.trim(),
                  ),
                ).animate().fadeIn(delay: 700.ms).slideY(
                      begin: 20,
                      duration: 500.ms,
                      curve: Curves.easeOutBack,
                    ),

                const SizedBox(height: 30),

                // Upload Button
                Container(
                  margin: const EdgeInsets.only(top: 10, bottom: 20),
                  child: Material(
                    borderRadius: BorderRadius.circular(15),
                    elevation: 0,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(15),
                      onTap: _isUploading
                          ? null
                          : () {
                              if (_formKey.currentState!.validate()) {
                                _formKey.currentState!.save();
                                _uploadOffer();
                              }
                            },
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(15),
                          gradient: const LinearGradient(
                            colors: [
                              Color(0xFF6A3BB8),
                              Color(0xFF4C2D90),
                            ],
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: primaryColor.withOpacity(0.3),
                              blurRadius: 10,
                              spreadRadius: 1,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            if (_isUploading)
                              const SizedBox(
                                width: 24,
                                height: 24,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 3,
                                ),
                              )
                            else
                              Row(
                                children: [
                                  Icon(Icons.upload,
                                      size: 22, color: Colors.white),
                                  const SizedBox(width: 10),
                                  Text(
                                    'Upload Offer',
                                    style: GoogleFonts.poppins(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                    ),
                                  ),
                                ],
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                )
                    .animate()
                    .fadeIn(delay: 800.ms)
                    .slideY(
                      begin: 50,
                      duration: 600.ms,
                      curve: Curves.easeOutBack,
                    )
                    .shimmer(
                      delay: 300.ms,
                      duration: 1000.ms,
                      color: Colors.white.withOpacity(0.3),
                    ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}