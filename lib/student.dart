import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class StudentsPage extends StatelessWidget {
  const StudentsPage({super.key});

  // دالة لجلب عدد الطلاب في كل مرحلة
  Future<Map<String, int>> getStudentsCount() async {
    Map<String, int> counts = {
      'first': 0,
      'second': 0,
      'third': 0,
      'fourth': 0,
      'unknown': 0, // أضفنا فئة للقيم غير المعروفة
    };

    try {
      QuerySnapshot querySnapshot = await FirebaseFirestore.instance
          .collection('users')
          .get();

      for (var doc in querySnapshot.docs) {
        // محاولة قراءة حقل grade بطرق مختلفة
        String grade = '';
        
        // الطريقة الأولى: إذا كان الحقل موجودًا كسلسلة نصية
        if (doc.data().toString().contains('grade') && doc['grade'] != null) {
          grade = doc['grade'].toString();
        } 
        // الطريقة الثانية: البحث في بيانات المستند بأكملها
        else {
          String docData = doc.data().toString();
          // محاولة استخراج قيمة grade من البيانات
          if (docData.contains('grade')) {
            // هذه محاولة بسيطة لاستخراج القيمة، قد تحتاج إلى تعديل
            int startIndex = docData.indexOf('grade') + 6;
            int endIndex = docData.indexOf(',', startIndex);
            if (endIndex == -1) endIndex = docData.length - 1;
            grade = docData.substring(startIndex, endIndex).trim();
          }
        }

        // تصنيف المرحلة الدراسية
        if ([
          'الصف الأول الابتدائي',
          'الصف الثاني الابتدائي',
          'الصف الثالث الابتدائي',
          'mail.di' // هذه القيمة موجودة في بياناتك كمثال
        ].contains(grade)) {
          counts['first'] = counts['first']! + 1;
        } else if ([
          'الصف الرابع الابتدائي',
          'الصف الخامس الابتدائي',
          'الصف السادس الابتدائي'
        ].contains(grade)) {
          counts['second'] = counts['second']! + 1;
        } else if ([
          'الصف الأول الإعدادي',
          'الصف الثاني الإعدادي',
          'الصف الثالث الإعدادي'
        ].contains(grade)) {
          counts['third'] = counts['third']! + 1;
        } else if ([
          'الصف الأول الثانوي',
          'الصف الثاني الثانوي',
          'الصف الثالث الثانوي'
        ].contains(grade)) {
          counts['fourth'] = counts['fourth']! + 1;
        } else {
          // إذا لم تكن القيمة معروفة، نضيفها إلى فئة unknown
          counts['unknown'] = counts['unknown']! + 1;
          print('قيمة غير معروفة لـ grade: $grade في المستند: ${doc.id}');
        }
      }
    } catch (e) {
      print('Error fetching data: $e');
    }

    return counts;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('عدد الطلاب'),
      ),
      body: FutureBuilder<Map<String, int>>(
        future: getStudentsCount(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('حدث خطأ في جلب البيانات'),
                  const SizedBox(height: 20),
                  ElevatedButton(
                    onPressed: () {
                      // إعادة تحميل البيانات
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const StudentsPage(),
                        ),
                      );
                    },
                    child: const Text('إعادة المحاولة'),
                  ),
                ],
              ),
            );
          }

          final counts = snapshot.data ?? {
            'first': 0,
            'second': 0,
            'third': 0,
            'fourth': 0,
            'unknown': 0,
          };

          return Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                // الصف الأول: مرحلتين
                Row(
                  children: [
                    Expanded(
                      child: _buildStageBox(
                        context,
                        'المرحلة الأولى',
                        counts['first']!,
                        Colors.blue,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: _buildStageBox(
                        context,
                        'المرحلة الثانية',
                        counts['second']!,
                        Colors.green,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                // الصف الثاني: مرحلتين
                Row(
                  children: [
                    Expanded(
                      child: _buildStageBox(
                        context,
                        'المرحلة الثالثة',
                        counts['third']!,
                        Colors.orange,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: _buildStageBox(
                        context,
                        'المرحلة الرابعة',
                        counts['fourth']!,
                        Colors.purple,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                // عرض الطلاب ذوي القيم غير المعروفة
                if (counts['unknown']! > 0)
                  _buildStageBox(
                    context,
                    'قيم غير معروفة',
                    counts['unknown']!,
                    Colors.grey,
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  // دالة لبناء مربع المرحلة
  Widget _buildStageBox(
      BuildContext context, String title, int count, Color color) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Container(
        height: 150,
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color, width: 2),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              title,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              '$count',
              style: TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              'طالب',
              style: TextStyle(
                fontSize: 16,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}