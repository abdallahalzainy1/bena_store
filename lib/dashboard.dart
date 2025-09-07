import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:firebase_auth/firebase_auth.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  final Color primaryColor = const Color(0xFF5A34A2);
  final Color secondaryColor = Colors.black;
  final Color lightPurple = const Color(0xFFF9F5FF);
  final Color discountColor = const Color(0xFFAB47BC);
  final Color oldPriceColor = const Color(0xFFB0AEB1);
  final Color expiredColor = const Color(0xFFE53935);
  final Color availableColor = const Color(0xFF43A047);

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  String? currentUserId;

  @override
  void initState() {
    super.initState();
    currentUserId = _auth.currentUser?.uid;
  }

  Future<void> _deleteOffer(String offerId) async {
    try {
      await _firestore.collection('offers').doc(offerId).delete();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Offer deleted successfully',
              style: GoogleFonts.poppins()),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to delete offer: ${e.toString()}',
              style: GoogleFonts.poppins()),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: lightPurple,
      appBar: AppBar(
        title: Text(
          'My Offers',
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
        child: currentUserId == null
            ? Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const CircularProgressIndicator(color: Color(0xFF5A34A2)),
                    const SizedBox(height: 20),
                    Text(
                      'Loading user information...',
                      style: GoogleFonts.poppins(
                        color: primaryColor,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
              )
            : StreamBuilder<QuerySnapshot>(
                stream: _firestore
                    .collection('offers')
                    .where('userId', isEqualTo: currentUserId)
                    .snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return Center(child: CircularProgressIndicator(color: primaryColor));
                  }
                  if (snapshot.hasError) {
                    return Center(
                      child: Text('Error loading offers',
                          style: GoogleFonts.poppins(color: Colors.red)),
                    );
                  }
                  if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.local_offer_outlined,
                              size: 60, color: primaryColor.withOpacity(0.3)),
                          const SizedBox(height: 16),
                          Text(
                            'No Offers Available',
                            style: GoogleFonts.poppins(
                                fontSize: 18, color: primaryColor.withOpacity(0.6)),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'You haven\'t created any offers yet',
                            style: GoogleFonts.poppins(
                                fontSize: 14, color: primaryColor.withOpacity(0.4)),
                          ),
                        ],
                      ),
                    );
                  }

                  return ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: snapshot.data!.docs.length,
                    itemBuilder: (context, index) {
                      final doc = snapshot.data!.docs[index];
                      final data = doc.data() as Map<String, dynamic>;
                      final offerId = doc.id;
                      
                      if (data['userId'] != currentUserId) {
                        return const SizedBox.shrink();
                      }

                      final createdAt = (data['createdAt'] as Timestamp).toDate();
                      final now = DateTime.now();
                      final difference = now.difference(createdAt);
                      final isExpired = difference.inHours >= 48;
                      final remainingHours = 48 - difference.inHours;
                      final remainingMinutes = 60 - difference.inMinutes % 60;

                      return Container(
                        margin: const EdgeInsets.only(bottom: 20),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(15),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.1),
                              blurRadius: 20,
                              spreadRadius: 1,
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(15),
                          child: BackdropFilter(
                            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                            child: Container(
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.7),
                                borderRadius: BorderRadius.circular(15),
                                border: Border.all(
                                  color: Colors.white.withOpacity(0.3),
                                  width: 1,
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  // Top offer image
                                  ClipRRect(
                                    borderRadius: const BorderRadius.vertical(
                                        top: Radius.circular(15)),
                                    child: Container(
                                      height: 180,
                                      decoration: BoxDecoration(
                                        image: (data['logoUrl'] ?? '').isNotEmpty
                                            ? DecorationImage(
                                                image: NetworkImage(data['logoUrl']),
                                                fit: BoxFit.cover,
                                              )
                                            : null,
                                      ),
                                      child: (data['logoUrl'] ?? '').isEmpty
                                          ? Center(
                                              child: Icon(
                                                Icons.broken_image,
                                                color: primaryColor,
                                                size: 50,
                                              ),
                                            )
                                          : null,
                                    ),
                                  ),

                                  // Profile image and place name with delete button
                                  Padding(
                                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                                    child: Row(
                                      children: [
                                        Container(
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            border: Border.all(
                                              color: Colors.white.withOpacity(0.8),
                                              width: 2,
                                            ),
                                          ),
                                          child: CircleAvatar(
                                            radius: 20,
                                            backgroundColor:
                                                Colors.white.withOpacity(0.5),
                                            backgroundImage:
                                                (data['profileImage'] ?? '').isNotEmpty
                                                    ? NetworkImage(
                                                        data['profileImage'])
                                                    : null,
                                            child: (data['profileImage'] ?? '').isEmpty
                                                ? Icon(Icons.store, color: primaryColor)
                                                : null,
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Text(
                                            data['placeName'] ?? '',
                                            style: GoogleFonts.poppins(
                                              fontSize: 16,
                                              fontWeight: FontWeight.w600,
                                              color: secondaryColor,
                                            ),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        IconButton(
                                          icon: Icon(Icons.delete, color: Colors.red),
                                          onPressed: () {
                                            _showDeleteDialog(context, offerId);
                                          },
                                        ),
                                      ],
                                    ),
                                  ),

                                  // Offer details
                                  Padding(
                                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        RichText(
                                          text: TextSpan(
                                            style: GoogleFonts.poppins(
                                                fontSize: 16, color: secondaryColor),
                                            children: [
                                              TextSpan(
                                                text:
                                                    '${data['discountPercentage']}% off ',
                                                style: GoogleFonts.poppins(
                                                    fontWeight: FontWeight.bold,
                                                    color: discountColor),
                                              ),
                                              const TextSpan(text: 'on '),
                                              TextSpan(
                                                text: data['displayName'],
                                                style: GoogleFonts.poppins(
                                                    fontWeight: FontWeight.bold),
                                              ),
                                              const TextSpan(text: ' @'),
                                              TextSpan(text: data['placeName']),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(height: 8),

                                        // Price
                                        Row(
                                          children: [
                                            Text(
                                              '${data['originalPrice']} EGP',
                                              style: GoogleFonts.poppins(
                                                fontSize: 14,
                                                color: oldPriceColor,
                                                decoration:
                                                    TextDecoration.lineThrough,
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Text(
                                              '${data['discountedPrice']} EGP',
                                              style: GoogleFonts.poppins(
                                                fontSize: 18,
                                                fontWeight: FontWeight.bold,
                                                color: discountColor,
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 8),

                                        // Description
                                        if ((data['offerDetails'] ?? '').isNotEmpty)
                                          Text(
                                            data['offerDetails'],
                                            style: GoogleFonts.poppins(
                                                fontSize: 14,
                                                color:
                                                    secondaryColor.withOpacity(0.7)),
                                          ),
                                        const SizedBox(height: 8),

                                        // Used codes count
                                        if ((data['usedCodes'] ?? []).isNotEmpty)
                                          Row(
                                            children: [
                                              Icon(Icons.people_outline,
                                                  size: 16,
                                                  color: secondaryColor
                                                      .withOpacity(0.6)),
                                              const SizedBox(width: 4),
                                              Text(
                                                '${data['usedCodes'].length} people used this offer',
                                                style: GoogleFonts.poppins(
                                                  fontSize: 12,
                                                  color:
                                                      secondaryColor.withOpacity(0.6),
                                                ),
                                              ),
                                            ],
                                          ),
                                        const SizedBox(height: 8),

                                        // Expiry status
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 12, vertical: 6),
                                          decoration: BoxDecoration(
                                            color: isExpired
                                                ? expiredColor.withOpacity(0.1)
                                                : availableColor.withOpacity(0.1),
                                            borderRadius: BorderRadius.circular(20),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(
                                                isExpired
                                                    ? Icons.timer_off
                                                    : Icons.timer,
                                                size: 14,
                                                color: isExpired
                                                    ? expiredColor
                                                    : availableColor,
                                              ),
                                              const SizedBox(width: 4),
                                              Text(
                                                isExpired
                                                    ? 'Expired'
                                                    : 'Available ($remainingHours hours ${remainingMinutes}min left)',
                                                style: GoogleFonts.poppins(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w500,
                                                  color: isExpired
                                                      ? expiredColor
                                                      : availableColor,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),

                                  // Button
                                  Padding(
                                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                                    child: ElevatedButton(
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor:
                                            primaryColor.withOpacity(0.9),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(12),
                                        ),
                                        padding: const EdgeInsets.symmetric(
                                            vertical: 14),
                                        elevation: 0,
                                        shadowColor: Colors.transparent,
                                      ),
                                      onPressed: () {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (context) => OfferDetailsPage(
                                              offerId: offerId,
                                              offerData: data,
                                              isExpired: isExpired,
                                              remainingHours: remainingHours,
                                              remainingMinutes: remainingMinutes,
                                            ),
                                          ),
                                        );
                                      },
                                      child: Text(
                                        'View Details',
                                        style: GoogleFonts.poppins(
                                          fontWeight: FontWeight.w600,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
      ),
    );
  }

  Future<void> _showDeleteDialog(BuildContext context, String offerId) async {
    return showDialog<void>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text('Delete Offer', style: GoogleFonts.poppins()),
          content: Text('Are you sure you want to delete this offer?',
              style: GoogleFonts.poppins()),
          actions: <Widget>[
            TextButton(
              child: Text('Cancel', style: GoogleFonts.poppins()),
              onPressed: () {
                Navigator.of(context).pop();
              },
            ),
            TextButton(
              child: Text('Delete', 
                  style: GoogleFonts.poppins(color: Colors.red)),
              onPressed: () {
                _deleteOffer(offerId);
                Navigator.of(context).pop();
              },
            ),
          ],
        );
      },
    );
  }
}

class OfferDetailsPage extends StatelessWidget {
  final String offerId;
  final Map<String, dynamic> offerData;
  final bool isExpired;
  final int remainingHours;
  final int remainingMinutes;

  const OfferDetailsPage({
    super.key,
    required this.offerId,
    required this.offerData,
    required this.isExpired,
    required this.remainingHours,
    required this.remainingMinutes,
  });

  Future<void> _deleteOffer(BuildContext context) async {
    try {
      await FirebaseFirestore.instance.collection('offers').doc(offerId).delete();
      Navigator.pop(context); // Close the details page after deletion
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Offer deleted successfully',
              style: GoogleFonts.poppins()),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to delete offer: ${e.toString()}',
              style: GoogleFonts.poppins()),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final primaryColor = const Color(0xFF5A34A2);
    final secondaryColor = Colors.black;
    final lightPurple = const Color(0xFFF9F5FF);
    final discountColor = const Color(0xFFAB47BC);
    final oldPriceColor = const Color(0xFFB0AEB1);
    final expiredColor = const Color(0xFFE53935);
    final availableColor = const Color(0xFF43A047);

    final createdAt = (offerData['createdAt'] as Timestamp).toDate();
    final formattedDate = DateFormat('MMMM d, y').add_jm().format(createdAt);

    return Scaffold(
      backgroundColor: lightPurple,
      appBar: AppBar(
        title: Text(
          'Offer Details',
          style: GoogleFonts.poppins(
            fontWeight: FontWeight.w600,
            color: primaryColor,
          ),
        ),
        centerTitle: true,
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: IconThemeData(color: primaryColor),
        actions: [
          IconButton(
            icon: Icon(Icons.delete, color: Colors.red),
            onPressed: () {
              _showDeleteDialog(context);
            },
          ),
        ],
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
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Offer image
              ClipRRect(
                borderRadius: BorderRadius.circular(15),
                child: Container(
                  height: 220,
                  decoration: BoxDecoration(
                    image: (offerData['logoUrl'] ?? '').isNotEmpty
                        ? DecorationImage(
                            image: NetworkImage(offerData['logoUrl']),
                            fit: BoxFit.cover,
                          )
                        : null,
                  ),
                  child: (offerData['logoUrl'] ?? '').isEmpty
                      ? Center(
                          child: Icon(
                            Icons.broken_image,
                            color: primaryColor,
                            size: 50,
                          ),
                        )
                      : null,
                ),
              ),
              const SizedBox(height: 20),

              // Offer card
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.7),
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(
                    color: Colors.white.withOpacity(0.3),
                    width: 1,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Place info
                    Row(
                      children: [
                        Container(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Colors.white.withOpacity(0.8),
                              width: 2,
                            ),
                          ),
                          child: CircleAvatar(
                            radius: 24,
                            backgroundColor: Colors.white.withOpacity(0.5),
                            backgroundImage:
                                (offerData['profileImage'] ?? '').isNotEmpty
                                    ? NetworkImage(offerData['profileImage'])
                                    : null,
                            child: (offerData['profileImage'] ?? '').isEmpty
                                ? Icon(Icons.store, color: primaryColor)
                                : null,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            offerData['placeName'] ?? '',
                            style: GoogleFonts.poppins(
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                              color: secondaryColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Offer title
                    RichText(
                      text: TextSpan(
                        style: GoogleFonts.poppins(
                            fontSize: 18, color: secondaryColor),
                        children: [
                          TextSpan(
                            text: '${offerData['discountPercentage']}% off ',
                            style: GoogleFonts.poppins(
                                fontWeight: FontWeight.bold,
                                color: discountColor),
                          ),
                          const TextSpan(text: 'on '),
                          TextSpan(
                            text: offerData['displayName'],
                            style: GoogleFonts.poppins(
                                fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Price
                    Row(
                      children: [
                        Text(
                          '${offerData['originalPrice']} EGP',
                          style: GoogleFonts.poppins(
                            fontSize: 16,
                            color: oldPriceColor,
                            decoration: TextDecoration.lineThrough,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          '${offerData['discountedPrice']} EGP',
                          style: GoogleFonts.poppins(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: discountColor,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Description
                    if ((offerData['offerDetails'] ?? '').isNotEmpty) ...[
                      Text(
                        'Offer Details:',
                        style: GoogleFonts.poppins(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: secondaryColor.withOpacity(0.8),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        offerData['offerDetails'],
                        style: GoogleFonts.poppins(
                            fontSize: 14,
                            color: secondaryColor.withOpacity(0.7)),
                      ),
                      const SizedBox(height: 16),
                    ],

                    // Created at
                    Text(
                      'Created: $formattedDate',
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        color: secondaryColor.withOpacity(0.5),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Used codes count
                    if ((offerData['usedCodes'] ?? []).isNotEmpty)
                      Row(
                        children: [
                          Icon(Icons.people_outline,
                              size: 18,
                              color: secondaryColor.withOpacity(0.6)),
                          const SizedBox(width: 6),
                          Text(
                            '${offerData['usedCodes'].length} people used this offer',
                            style: GoogleFonts.poppins(
                              fontSize: 14,
                              color: secondaryColor.withOpacity(0.6),
                            ),
                          ),
                        ],
                      ),
                    const SizedBox(height: 16),

                    // Expiry status
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 10),
                      decoration: BoxDecoration(
                        color: isExpired
                            ? expiredColor.withOpacity(0.1)
                            : availableColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                isExpired
                                    ? Icons.timer_off
                                    : Icons.timer,
                                size: 20,
                                color: isExpired
                                    ? expiredColor
                                    : availableColor,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                isExpired ? 'Expired' : 'Time Remaining',
                                style: GoogleFonts.poppins(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: isExpired
                                      ? expiredColor
                                      : availableColor,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          if (!isExpired)
                            Text(
                              '$remainingHours hours $remainingMinutes minutes left',
                              style: GoogleFonts.poppins(
                                fontSize: 14,
                                color: availableColor,
                              ),
                            ),
                          if (isExpired)
                            Text(
                              'This offer expired after 48 hours of creation',
                              style: GoogleFonts.poppins(
                                fontSize: 14,
                                color: expiredColor,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Buttons row
              Row(
                children: [
                  // Close button
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primaryColor.withOpacity(0.9),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        elevation: 0,
                        shadowColor: Colors.transparent,
                      ),
                      onPressed: () {
                        Navigator.pop(context);
                      },
                      child: Text(
                        'Close',
                        style: GoogleFonts.poppins(
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  // Delete button
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red.withOpacity(0.9),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        elevation: 0,
                        shadowColor: Colors.transparent,
                      ),
                      onPressed: () {
                        _showDeleteDialog(context);
                      },
                      child: Text(
                        'Delete',
                        style: GoogleFonts.poppins(
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showDeleteDialog(BuildContext context) async {
    return showDialog<void>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text('Delete Offer', style: GoogleFonts.poppins()),
          content: Text('Are you sure you want to delete this offer?',
              style: GoogleFonts.poppins()),
          actions: <Widget>[
            TextButton(
              child: Text('Cancel', style: GoogleFonts.poppins()),
              onPressed: () {
                Navigator.of(context).pop();
              },
            ),
            TextButton(
              child: Text('Delete', 
                  style: GoogleFonts.poppins(color: Colors.red)),
              onPressed: () {
                _deleteOffer(context);
                Navigator.of(context).pop();
              },
            ),
          ],
        );
      },
    );
  }
}