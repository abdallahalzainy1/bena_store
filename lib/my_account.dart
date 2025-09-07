import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'dart:io';
import 'package:bena_srtoe/create_account.dart';



class MyAccountPage extends StatefulWidget {
  const MyAccountPage({super.key});

  @override
  State<MyAccountPage> createState() => _MyAccountPageState();
}

class _MyAccountPageState extends State<MyAccountPage> {
  final Color primaryColor = const Color(0xFF5A34A2);
  final Color secondaryColor = Colors.black;
  final Color lightPurple = const Color(0xFFF9F5FF);
  
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;
  final ImagePicker _picker = ImagePicker();
  
  Map<String, dynamic>? userData;
  bool isLoading = true;
  String? errorMessage;
  TextEditingController? _nameController;
  TextEditingController? _phoneController;

  @override
  void initState() {
    super.initState();
    _fetchUserData();
  }

  Future<void> _fetchUserData() async {
    try {
      final currentUser = _auth.currentUser;
      if (currentUser == null) {
        setState(() {
          errorMessage = 'No user logged in';
          isLoading = false;
        });
        return;
      }

      final doc = await _firestore.collection('users').doc(currentUser.uid).get();
      if (doc.exists) {
        setState(() {
          userData = doc.data()!;
          _nameController = TextEditingController(text: userData?['name'] ?? '');
          _phoneController = TextEditingController(text: userData?['phone'] ?? '');
          isLoading = false;
        });
      } else {
        setState(() {
          errorMessage = 'User data not found';
          isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        errorMessage = 'Error fetching user data: ${e.toString()}';
        isLoading = false;
      });
    }
  }

  Future<void> _updateProfile() async {
    try {
      final currentUser = _auth.currentUser;
      if (currentUser == null) return;

      setState(() {
        isLoading = true;
      });

      await _firestore.collection('users').doc(currentUser.uid).update({
        'name': _nameController?.text.trim(),
        'phone': _phoneController?.text.trim(),
      });

      // Refresh data
      await _fetchUserData();

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Profile updated successfully', style: GoogleFonts.poppins()),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error updating profile: ${e.toString()}', style: GoogleFonts.poppins()),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  Future<void> _changeProfileImage() async {
    if (!mounted) return;
    
    showModalBottomSheet(
      context: context,
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.photo_library),
                title: Text('Choose from gallery', style: GoogleFonts.poppins()),
                onTap: () {
                  Navigator.pop(context);
                  _pickImage(ImageSource.gallery);
                },
              ),
              ListTile(
                leading: const Icon(Icons.camera_alt),
                title: Text('Take a photo', style: GoogleFonts.poppins()),
                onTap: () {
                  Navigator.pop(context);
                  _pickImage(ImageSource.camera);
                },
              ),
              if (userData?['profileImage'] != null && userData!['profileImage'].isNotEmpty)
                ListTile(
                  leading: const Icon(Icons.delete, color: Colors.red),
                  title: Text('Remove current photo', style: GoogleFonts.poppins(color: Colors.red)),
                  onTap: () {
                    Navigator.pop(context);
                    _deleteProfileImage();
                  },
                ),
              ListTile(
                leading: const Icon(Icons.close),
                title: Text('Cancel', style: GoogleFonts.poppins()),
                onTap: () => Navigator.pop(context),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final pickedFile = await _picker.pickImage(source: source);
      if (pickedFile == null) return;

      setState(() {
        isLoading = true;
      });

      final currentUser = _auth.currentUser;
      if (currentUser == null) return;

      // Delete old image if exists
      if (userData?['profileImage'] != null && userData!['profileImage'].isNotEmpty) {
        try {
          await _storage.refFromURL(userData!['profileImage']).delete();
        } catch (e) {
          debugPrint('Error deleting old image: $e');
        }
      }

      // Upload new image
      final file = File(pickedFile.path);
      final ref = _storage.ref().child('profile_images/${currentUser.uid}');
      final uploadTask = ref.putFile(file);
      final snapshot = await uploadTask.whenComplete(() {});
      final downloadUrl = await snapshot.ref.getDownloadURL();

      // Update user data
      await _firestore.collection('users').doc(currentUser.uid).update({
        'profileImage': downloadUrl,
      });

      // Refresh data
      await _fetchUserData();

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Profile image updated', style: GoogleFonts.poppins()),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error updating image: ${e.toString()}', style: GoogleFonts.poppins()),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  Future<void> _deleteProfileImage() async {
    try {
      setState(() {
        isLoading = true;
      });

      final currentUser = _auth.currentUser;
      if (currentUser == null) return;

      // Delete from storage
      if (userData?['profileImage'] != null && userData!['profileImage'].isNotEmpty) {
        await _storage.refFromURL(userData!['profileImage']).delete();
      }

      // Update user data
      await _firestore.collection('users').doc(currentUser.uid).update({
        'profileImage': FieldValue.delete(),
      });

      // Refresh data
      await _fetchUserData();

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Profile image removed', style: GoogleFonts.poppins()),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error removing image: ${e.toString()}', style: GoogleFonts.poppins()),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  void _showEditProfileDialog() {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text('Edit Profile', style: GoogleFonts.poppins(color: primaryColor)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: _nameController,
                  decoration: InputDecoration(
                    labelText: 'Name',
                    labelStyle: GoogleFonts.poppins(),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  style: GoogleFonts.poppins(),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _phoneController,
                  decoration: InputDecoration(
                    labelText: 'Phone',
                    labelStyle: GoogleFonts.poppins(),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  style: GoogleFonts.poppins(),
                  keyboardType: TextInputType.phone,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text('Cancel', style: GoogleFonts.poppins(color: Colors.grey)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryColor,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: () async {
                Navigator.pop(context);
                await _updateProfile();
              },
              child: Text('Save', style: GoogleFonts.poppins(color: Colors.white)),
            ),
          ],
        );
      },
    );
  }

  void _showImageDialog() {
    if (userData?['profileImage'] == null || userData!['profileImage'].isEmpty) return;
    
    showDialog(
      context: context,
      builder: (context) {
        return Dialog(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Text(
                  'Profile Image',
                  style: GoogleFonts.poppins(fontSize: 18),
                ),
              ),
              CachedNetworkImage(
                imageUrl: userData!['profileImage'],
                fit: BoxFit.contain,
                placeholder: (context, url) => Center(
                  child: CircularProgressIndicator(color: primaryColor),
                ),
                errorWidget: (context, url, error) => Icon(Icons.error, color: Colors.red),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(
                  'Close',
                  style: GoogleFonts.poppins(color: primaryColor),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  void dispose() {
    _nameController?.dispose();
    _phoneController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: lightPurple,
      appBar: AppBar(
        title: Text(
          'My Account',
          style: GoogleFonts.poppins(
            fontWeight: FontWeight.w600,
            color: primaryColor,
          ),
        ),
        centerTitle: true,
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: IconThemeData(color: primaryColor),
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              lightPurple.withOpacity(0.8),
              lightPurple.withOpacity(0.95),
            ],
          ),
        ),
        child: isLoading
            ? Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const CircularProgressIndicator(color: Color(0xFF5A34A2)),
                    const SizedBox(height: 20),
                    Text(
                      'Loading your profile...',
                      style: GoogleFonts.poppins(
                        color: primaryColor,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
              )
            : errorMessage != null
                ? Center(
                    child: Text(
                      errorMessage!,
                      style: GoogleFonts.poppins(
                        color: Colors.red,
                        fontSize: 16,
                      ),
                    ),
                  )
                : SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        // Profile Card - تم تعديل العرض ليكون بنفس عرض مربع التفاصيل
                        ConstrainedBox(
                          constraints: BoxConstraints(
  maxWidth: MediaQuery.of(context).size.width * 0.9999, // أو استخدم .size.width فقط

),
child: Container(
  padding: const EdgeInsets.all(20),
  decoration: BoxDecoration(
    color: Colors.white.withOpacity(0.7),
    borderRadius: BorderRadius.circular(20),
    boxShadow: [
      BoxShadow(
        color: Colors.black.withOpacity(0.1),
        blurRadius: 20,
        spreadRadius: 1,
      ),
    ],
  ),

                            child: Column(
                              children: [
                                // Profile Image with tap to view/change
                                GestureDetector(
                                  onTap: () => _showImageDialog(),
                                  onLongPress: () => _changeProfileImage(),
                                  child: Container(
                                    width: 120,
                                    height: 120,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: Colors.white,
                                        width: 4,
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withOpacity(0.1),
                                          blurRadius: 10,
                                          spreadRadius: 2,
                                        ),
                                      ],
                                    ),
                                    child: ClipOval(
                                      child: userData?['profileImage'] != null &&
                                              userData!['profileImage'].isNotEmpty
                                          ? CachedNetworkImage(
                                              imageUrl: userData!['profileImage'],
                                              fit: BoxFit.cover,
                                              placeholder: (context, url) =>
                                                  Center(
                                                child: CircularProgressIndicator(
                                                  color: primaryColor,
                                                ),
                                              ),
                                              errorWidget: (context, url, error) =>
                                                  Icon(
                                                Icons.person,
                                                color: primaryColor,
                                                size: 50,
                                              ),
                                            )
                                          : Icon(
                                              Icons.person,
                                              color: primaryColor,
                                              size: 50,
                                            ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 20),
                                
                                // User Name
                                Text(
                                  userData?['name'] ?? 'No Name',
                                  style: GoogleFonts.poppins(
                                    fontSize: 24,
                                    fontWeight: FontWeight.w600,
                                    color: secondaryColor,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                
                                // Email
                                Text(
                                  userData?['email'] ?? 'No Email',
                                  style: GoogleFonts.poppins(
                                    fontSize: 16,
                                    color: secondaryColor.withOpacity(0.7),
                                  ),
                                ),
                                const SizedBox(height: 20),
                                
                                // Edit Profile Button
                                ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: primaryColor,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 24, vertical: 12),
                                    elevation: 0,
                                  ),
                                  onPressed: _showEditProfileDialog,
                                  child: Text(
                                    'Edit Profile',
                                    style: GoogleFonts.poppins(
                                      fontWeight: FontWeight.w500,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 30),
                        
                        // Account Details Section
                        ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth: MediaQuery.of(context).size.width * 0.9,
                          ),
                          child: Container(
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.7),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Account Details',
                                  style: GoogleFonts.poppins(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w600,
                                    color: primaryColor,
                                  ),
                                ),
                                const SizedBox(height: 15),
                                
                                // Email
                                _buildAccountInfoItem(
                                  icon: Icons.email_outlined,
                                  title: 'Email',
                                  value: userData?['email'] ?? 'N/A',
                                ),
                                const Divider(height: 30),
                                
                                // Phone
                                _buildAccountInfoItem(
                                  icon: Icons.phone_outlined,
                                  title: 'Phone',
                                  value: userData?['phone'] ?? 'Not provided',
                                ),
                                const Divider(height: 30),
                                
                                // Member since
                                _buildAccountInfoItem(
                                  icon: Icons.calendar_today_outlined,
                                  title: 'Member since',
                                  value: _auth.currentUser?.metadata.creationTime
                                      ?.toLocal()
                                      .toString()
                                      .split(' ')[0] ?? 'N/A',
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 30),
                        
                        // Actions Section
                        ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth: MediaQuery.of(context).size.width * 0.9,
                          ),
                          child: Container(
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.7),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Actions',
                                  style: GoogleFonts.poppins(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w600,
                                    color: primaryColor,
                                  ),
                                ),
                                const SizedBox(height: 15),
                                
                                // Logout Button
                                ListTile(
                                  leading: Icon(
                                    Icons.logout,
                                    color: Colors.red.shade400,
                                  ),
                                  title: Text(
                                    'Logout',
                                    style: GoogleFonts.poppins(
                                      color: Colors.red.shade400,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  onTap: () async {
                                    await _auth.signOut();
                                    if (!mounted) return;
                                    Navigator.pushAndRemoveUntil(
                                      context,
                                      MaterialPageRoute(builder: (context) => const SignUpPage()),
                                      (route) => false,
                                    );
                                  },
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
      ),
    );
  }

  Widget _buildAccountInfoItem({
    required IconData icon,
    required String title,
    required String value,
  }) {
    return Row(
      children: [
        Icon(
          icon,
          color: primaryColor.withOpacity(0.7),
          size: 24,
        ),
        const SizedBox(width: 15),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  color: secondaryColor.withOpacity(0.5),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  color: secondaryColor,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}