import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class SpecialStudentsPage extends StatelessWidget {
  const SpecialStudentsPage({super.key});

  // دالة لجلب بيانات الطلاب المتميزين
  Future<List<Map<String, dynamic>>> _getSpecialStudents() async {
    List<Map<String, dynamic>> specialStudents = [];

    try {
      // جلب جميع المستخدمين
      QuerySnapshot usersSnapshot = await FirebaseFirestore.instance.collection('users').get();
      
      for (var userDoc in usersSnapshot.docs) {
        // جلب جميع الكتب لكل مستخدم
        QuerySnapshot booksSnapshot = await userDoc.reference.collection('books').get();
        
        // التحقق إذا كان عدد الكتب 50 أو أكثر
        if (booksSnapshot.docs.length >= 50) {
          // إضافة بيانات الطالب المتميز إلى القائمة مع التحقق من وجود كل حقل
          specialStudents.add({
            'name': _getFieldValue(userDoc, 'name'),
            'phoneNumber': _getFieldValue(userDoc, 'phoneNumber'),
            'governorate': _getFieldValue(userDoc, 'governorate'),
            'department': _getFieldValue(userDoc, 'department'),
            'school': _getFieldValue(userDoc, 'school'),
            'grade': _getFieldValue(userDoc, 'grade'),
            'booksCount': booksSnapshot.docs.length,
          });
        }
      }
      
      // ترتيب الطلاب تنازلياً حسب عدد الكتب المقروءة
      specialStudents.sort((a, b) => b['booksCount'].compareTo(a['booksCount']));
    } catch (e) {
      print('Error fetching special students: $e');
    }
    
    return specialStudents;
  }

  // دالة مساعدة للتحقق من وجود الحقل وإرجاع قيمته أو رسالة أن الحقل غير متوفر
  String _getFieldValue(DocumentSnapshot userDoc, String fieldName) {
    if (userDoc.exists && userDoc.data() != null) {
      final data = userDoc.data() as Map<String, dynamic>;
      if (data.containsKey(fieldName) && data[fieldName] != null) {
        return data[fieldName].toString();
      }
    }
    return 'غير متوفر';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('الطلاب المتميزين'),
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _getSpecialStudents(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          
          if (snapshot.hasError) {
            return Center(child: Text('حدث خطأ: ${snapshot.error}'));
          }
          
          final students = snapshot.data ?? [];
          
          if (students.isEmpty) {
            return const Center(
              child: Text(
                'لا يوجد طلاب متميزين بعد',
                style: TextStyle(fontSize: 18, color: Colors.grey),
              ),
            );
          }
          
          return ListView.builder(
            padding: const EdgeInsets.all(16.0),
            itemCount: students.length,
            itemBuilder: (context, index) {
              final student = students[index];
              return _buildStudentCard(student);
            },
          );
        },
      ),
    );
  }

  // دالة مساعدة لبناء بطاقة الطالب
  Widget _buildStudentCard(Map<String, dynamic> student) {
    return Card(
      elevation: 4,
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // الاسم
            Text(
              student['name'],
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: student['name'] == 'غير متوفر' ? Colors.grey : Colors.blueGrey,
              ),
            ),
            const SizedBox(height: 12),
            
            // المحافظة والإدارة
            Row(
              children: [
                Expanded(
                  child: Text(
                    'المحافظة: ${student['governorate']}',
                    style: TextStyle(
                      fontSize: 14,
                      color: student['governorate'] == 'غير متوفر' ? Colors.grey : Colors.black,
                    ),
                  ),
                ),
                Expanded(
                  child: Text(
                    'الإدارة: ${student['department']}',
                    style: TextStyle(
                      fontSize: 14,
                      color: student['department'] == 'غير متوفر' ? Colors.grey : Colors.black,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            
            // المدرسة ورقم الهاتف
            Row(
              children: [
                Expanded(
                  child: Text(
                    'المدرسة: ${student['school']}',
                    style: TextStyle(
                      fontSize: 14,
                      color: student['school'] == 'غير متوفر' ? Colors.grey : Colors.black,
                    ),
                  ),
                ),
                Expanded(
                  child: Text(
                    'الهاتف: ${student['phoneNumber']}',
                    style: TextStyle(
                      fontSize: 14,
                      color: student['phoneNumber'] == 'غير متوفر' ? Colors.grey : Colors.black,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            
            // عدد الكتب والصف الدراسي
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'عدد الكتب المقروءة: ${student['booksCount']}',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.green,
                  ),
                ),
                Text(
                  'الصف: ${student['grade']}',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: student['grade'] == 'غير متوفر' ? Colors.grey : Colors.blue,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}