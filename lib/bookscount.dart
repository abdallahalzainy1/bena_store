import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class BooksCountPage extends StatelessWidget {
  const BooksCountPage({super.key});

  // دالة لجلب عدد الكتب لكل نوع
  Future<Map<String, int>> _getBooksCount() async {
    Map<String, int> counts = {
      'ma3arf 3ama': 0,
      'falsafa': 0,
      'dianat': 0,
      'history': 0,
      'arts': 0,
      'mecanica': 0,  // تم التصحيح من micanica إلى mecanica
      'lang': 0,      // تم التصحيح من languages إلى lang
      'bahta': 0,
      'social': 0,    // تم التصحيح من social science إلى social
      'adap': 0,
    };

    try {
      // جلب جميع المستخدمين
      QuerySnapshot usersSnapshot = await FirebaseFirestore.instance.collection('users').get();
      
      for (var userDoc in usersSnapshot.docs) {
        // جلب جميع الكتب لكل مستخدم
        QuerySnapshot booksSnapshot = await userDoc.reference.collection('books').get();
        
        for (var bookDoc in booksSnapshot.docs) {
          String type = bookDoc['type'] ?? '';
          if (counts.containsKey(type)) {
            counts[type] = counts[type]! + 1;
          }
        }
      }
    } catch (e) {
      print('Error fetching books count: $e');
    }
    
    return counts;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('إحصائية الكتب'),
      ),
      body: FutureBuilder<Map<String, int>>(
        future: _getBooksCount(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          
          if (snapshot.hasError) {
            return Center(child: Text('حدث خطأ: ${snapshot.error}'));
          }
          
          final booksCount = snapshot.data ?? {};
          
          return SingleChildScrollView(  // إضافة التمرير
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                // الصف الأول: الفلسفة وعلم النفس --- معارف عامة
                _buildRow(
                  context,
                  title1: 'الفلسفة وعلم النفس',
                  count1: booksCount['falsafa'] ?? 0,
                  title2: 'معارف عامة',
                  count2: booksCount['ma3arf 3ama'] ?? 0,  // تم التصحيح من ma3arf 3ama إلى 3ama
                ),
                const SizedBox(height: 16),
                
                // الصف الثاني: ديانات --- التاريخ والجغرافيا
                _buildRow(
                  context,
                  title1: 'ديانات',
                  count1: booksCount['dianat'] ?? 0,
                  title2: 'التاريخ والجغرافيا',
                  count2: booksCount['history'] ?? 0,
                ),
                const SizedBox(height: 16),
                
                // الصف الثالث: العلوم التطبيقية --- الفنون والرياضة
                _buildRow(
                  context,
                  title1: 'العلوم التطبيقية',
                  count1: booksCount['mecanica'] ?? 0,
                  title2: 'الفنون والرياضة',
                  count2: booksCount['arts'] ?? 0,
                ),
                const SizedBox(height: 16),
                
                // الصف الرابع: العلوم البحتة --- اللغات
                _buildRow(
                  context,
                  title1: 'العلوم البحتة',
                  count1: booksCount['bahta'] ?? 0,
                  title2: 'اللغات',
                  count2: booksCount['lang'] ?? 0,
                ),
                const SizedBox(height: 16),
                
                // الصف الخامس: الأدب --- العلوم الاجتماعية
                _buildRow(
                  context,
                  title1: 'الأدب',
                  count1: booksCount['adap'] ?? 0,
                  title2: 'العلوم الاجتماعية',
                  count2: booksCount['social'] ?? 0,
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  // دالة مساعدة لبناء صف يحتوي على صندوقين
  Widget _buildRow(
    BuildContext context, {
    required String title1,
    required int count1,
    required String title2,
    required int count2,
  }) {
    return Row(
      children: [
        Expanded(
          child: _buildBookBox(title: title1, count: count1),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _buildBookBox(title: title2, count: count2),
        ),
      ],
    );
  }

  // دالة مساعدة لبناء صندوق الكتاب
  Widget _buildBookBox({required String title, required int count}) {
    return Container(
      height: 120,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.3),
            spreadRadius: 2,
            blurRadius: 5,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.blueGrey,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            '$count',
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Colors.blue,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'كتاب',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey,
            ),
          ),
        ],
      ),
    );
  }
}