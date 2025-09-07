import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';

class OffersPage extends StatefulWidget {
  const OffersPage({super.key});

  @override
  State<OffersPage> createState() => _OffersPageState();
}

class _OffersPageState extends State<OffersPage> {
  final Color primaryColor = const Color(0xFF5A34A2);
  final Color secondaryColor = Colors.black;
  final Color lightPurple = const Color(0xFFF9F5FF);
  final Color discountColor = const Color(0xFFAB47BC);
  final Color oldPriceColor = const Color(0xFFB0AEB1);

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: lightPurple,
      appBar: AppBar(
        title: Text(
          'Available Offers',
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
        child: StreamBuilder<QuerySnapshot>(
          stream: _firestore.collection('offers').snapshots(),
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
                    Icon(Icons.local_offer_outlined, size: 60, color: primaryColor.withOpacity(0.3)),
                    const SizedBox(height: 16),
                    Text(
                      'No Offers Available',
                      style: GoogleFonts.poppins(fontSize: 18, color: primaryColor.withOpacity(0.6)),
                 ) ],
                ),
              );
            }

            return ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: snapshot.data!.docs.length,
              itemBuilder: (context, index) {
                final data = snapshot.data!.docs[index].data() as Map<String, dynamic>;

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
                              borderRadius: const BorderRadius.vertical(top: Radius.circular(15)),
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

                            // Profile image and place name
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
                                      backgroundColor: Colors.white.withOpacity(0.5),
                                      backgroundImage: (data['profileImage'] ?? '').isNotEmpty
                                          ? NetworkImage(data['profileImage'])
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
                                      style: GoogleFonts.poppins(fontSize: 16, color: secondaryColor),
                                      children: [
                                        TextSpan(
                                          text: '${data['discountPercentage']}% off ',
                                          style: GoogleFonts.poppins(
                                              fontWeight: FontWeight.bold, color: discountColor),
                                        ),
                                        const TextSpan(text: 'on '),
                                        TextSpan(
                                          text: data['displayName'],
                                          style: GoogleFonts.poppins(fontWeight: FontWeight.bold),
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
                                          decoration: TextDecoration.lineThrough,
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
                                          fontSize: 14, color: secondaryColor.withOpacity(0.7)),
                                    ),
                                ],
                              ),
                            ),

                            // Button
                            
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
}