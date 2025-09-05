import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:proft/bookscount.dart';
import 'package:proft/special.dart';
import 'package:proft/student.dart';
import 'package:syncfusion_flutter_xlsio/xlsio.dart' as xlsio;
import 'package:path_provider/path_provider.dart';
import 'dart:io';
import 'package:open_filex/open_filex.dart';
import 'package:process_run/shell.dart';
import 'package:syncfusion_flutter_xlsio/xlsio.dart' hide Column, Row;

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'نظام الإحصاء التعليمي',
      theme: ThemeData(
        textTheme: GoogleFonts.tajawalTextTheme(
          Theme.of(context).textTheme,
        ),
        colorScheme: ColorScheme.light(
          primary: Color(0xfffdca3f),
          secondary: Color(0xff2c3e50),
        ),
      ),
      home: const DashboardPage(),
      debugShowCheckedModeBanner: false,
    );
  }
}

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  int _totalStudents = 0;
  int _totalBooks = 0;
  int _studentsWith50Books = 0;

  Future<void> _loadStatistics() async {
    final usersCollection = FirebaseFirestore.instance.collection('users');
    final querySnapshot = await usersCollection.get();
    
    // حساب عدد الطلاب الكلي
    _totalStudents = querySnapshot.size;
    
    // حساب عدد الكتب الكلي والطلاب الذين قرأوا 50 كتاب أو أكثر
    _totalBooks = 0;
    _studentsWith50Books = 0;
    
    for (final doc in querySnapshot.docs) {
      try {
        final booksSnapshot = await FirebaseFirestore.instance
            .collection('users')
            .doc(doc.id)
            .collection('books')
            .get();
        
        _totalBooks += booksSnapshot.size;
        
        if (booksSnapshot.size >= 50) {
          _studentsWith50Books++;
        }
      } catch (e) {
        debugPrint('خطأ في جلب بيانات الكتب للمستخدم ${doc.id}: $e');
      }
    }
    
    setState(() {});
  }

  Future<void> openFileCrossPlatform(String path) async {
    try {
      if (Platform.isAndroid || Platform.isIOS || Platform.isMacOS) {
        // للموبايل أو ماك
        await OpenFilex.open(path);
      } else if (Platform.isWindows) {
        // للويندوز
        final shell = Shell();
        await shell.run('start "" "$path"');
      } else if (Platform.isLinux) {
        await Process.run('xdg-open', [path]);
      } else {
        throw 'النظام غير مدعوم';
      }
    } catch (e) {
      debugPrint('خطأ في فتح الملف: $e');
      rethrow;
    }
  }

  Future<void> _exportToExcel() async {
    try {
      // إنشاء مصنف Excel جديد
      final Workbook workbook = Workbook();
      final Worksheet sheet = workbook.worksheets[0];
      
      // إضافة عنوان التقرير
      sheet.getRangeByName('A1:H1').merge();
      sheet.getRangeByName('A1').setText('تقرير الطلاب');
      sheet.getRangeByName('A1').cellStyle.hAlign = HAlignType.center;
      sheet.getRangeByName('A1').cellStyle.bold = true;
      sheet.getRangeByName('A1').cellStyle.fontSize = 16;
      
      // إضافة رؤوس الأعمدة بالعربية
      final List<String> headers = [
        'الكود',
        'الاسم',
        'المحافظة',
        'الإدارة',
        'المدرسة',
        'الصف الدراسي',
        'رقم الهاتف',
        'عدد الكتب المقروءة',
        'مستوى قوة التلخيص'
      ];
      
      for (int i = 0; i < headers.length; i++) {
        sheet.getRangeByIndex(3, i + 1).setText(headers[i]);
        sheet.getRangeByIndex(3, i + 1).cellStyle.bold = true;
        sheet.getRangeByIndex(3, i + 1).cellStyle.backColor = '#FDCA3F';
        sheet.getRangeByIndex(3, i + 1).cellStyle.hAlign = HAlignType.center;
      }
      
      // جلب بيانات الطلاب من Firebase
      final usersCollection = FirebaseFirestore.instance.collection('users');
      final querySnapshot = await usersCollection.get();
      
      int row = 4; // بداية من الصف الرابع
      
      for (int i = 0; i < querySnapshot.docs.length; i++) {
        final doc = querySnapshot.docs[i];
        final userData = doc.data();
        
        // الحصول على عدد الكتب
        int booksCount = 0;
        double totalScore = 0;
        double averageScore = 0;
        
        try {
          final booksSnapshot = await FirebaseFirestore.instance
              .collection('users')
              .doc(doc.id)
              .collection('books')
              .get();
          
          booksCount = booksSnapshot.size;
          
          // حساب متوسط التقييم
          for (final bookDoc in booksSnapshot.docs) {
            final bookData = bookDoc.data();
            
            // التعامل مع أنواع البيانات المختلفة لـ evaluation_score
            dynamic scoreValue = bookData['evaluation_score'];
            double score = 0;
            
            if (scoreValue != null) {
              if (scoreValue is int) {
                score = scoreValue.toDouble();
              } else if (scoreValue is double) {
                score = scoreValue;
              } else if (scoreValue is String) {
                score = double.tryParse(scoreValue) ?? 0;
              }
            }
            
            totalScore += score;
          }
          
          if (booksCount > 0) {
            averageScore = totalScore / booksCount;
          }
        } catch (e) {
          debugPrint('خطأ في جلب بيانات الكتب للمستخدم ${doc.id}: $e');
        }
        
        // إضافة بيانات الطالب إلى Excel
        sheet.getRangeByIndex(row, 1).setNumber(i + 1); // الكود (التسلسلي)
        sheet.getRangeByIndex(row, 2).setText(userData['name']?.toString() ?? 'غير معروف'); // الاسم
        sheet.getRangeByIndex(row, 3).setText(userData['governorate']?.toString() ?? 'غير معروف'); // المحافظة
        sheet.getRangeByIndex(row, 4).setText(userData['department']?.toString() ?? 'غير معروف'); // الإدارة
        sheet.getRangeByIndex(row, 5).setText(userData['school']?.toString() ?? 'غير معروف'); // المدرسة
        sheet.getRangeByIndex(row, 6).setText(userData['grade']?.toString() ?? 'غير معروف');
        sheet.getRangeByIndex(row, 7).setText(userData['phoneNumber']?.toString() ?? 'غير معروف'); // رقم الهاتف
        sheet.getRangeByIndex(row, 8).setNumber(booksCount.toDouble()); // عدد الكتب المقروءة
        
        // استخدام setText بدلاً من setNumber لتجنب مشكلة أنواع البيانات
        sheet.getRangeByIndex(row, 9).setText(averageScore.toStringAsFixed(2)); // مستوى قوة التلخيص
        
        row++;
      }
      
      // ضبط عرض الأعمدة تلقائياً
      for (int i = 1; i <= headers.length; i++) {
        sheet.autoFitColumn(i);
      }
      
      // حفظ الملف
      final List<int> bytes = workbook.saveAsStream();
      workbook.dispose();
      
      // الحصول على مسار التخزين
      final Directory directory = await getApplicationDocumentsDirectory();
      final String path = '${directory.path}/طلاب_report.xlsx';
      final File file = File(path);
      
      await file.writeAsBytes(bytes);
      
      // فتح الملف على جميع المنصات
      await openFileCrossPlatform(path);
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('تم تصدير البيانات إلى Excel بنجاح', style: GoogleFonts.tajawal()),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('حدث خطأ أثناء التصدير: $e', style: GoogleFonts.tajawal()),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // دالة مساعدة لتحويل أي قيمة إلى double بأمان
  double _safeConvertToDouble(dynamic value) {
    if (value == null) return 0.0;
    
    if (value is int) {
      return value.toDouble();
    } else if (value is double) {
      return value;
    } else if (value is String) {
      return double.tryParse(value) ?? 0.0;
    } else {
      return 0.0;
    }
  }

  Future<Map<String, Map<String, dynamic>>> getGovernorateData() async {
    final usersCollection = FirebaseFirestore.instance.collection('users');
    final querySnapshot = await usersCollection.get();

    final data = <String, Map<String, dynamic>>{};

    for (final doc in querySnapshot.docs) {
      final userData = doc.data();
      final governorate = userData['governorate']?.toString().trim();

      if (governorate != null && governorate.isNotEmpty) {
        if (!data.containsKey(governorate)) {
          data[governorate] = {
            'students': 0,
            'books': 0,
            'total_score': 0.0,
            'students_with_score': 0,
          };
        }

        data[governorate]!['students'] = data[governorate]!['students']! + 1;

        try {
          // حساب عدد الكتب
          final booksSnapshot = await FirebaseFirestore.instance
              .collection('users')
              .doc(doc.id)
              .collection('books')
              .get();
          
          data[governorate]!['books'] = 
              data[governorate]!['books']! + booksSnapshot.size;

          // حساب متوسط التلخيص - استخدام الدالة المساعدة للتحويل الآمن
          final scoreValue = userData['average_summary_score'];
          final score = _safeConvertToDouble(scoreValue);
          
          if (score > 0) {
            data[governorate]!['total_score'] += score;
            data[governorate]!['students_with_score'] += 1;
          }
        } catch (e) {
          debugPrint('خطأ في جلب البيانات للمستخدم ${doc.id}: $e');
        }
      } else {
        debugPrint('المحافظة غير موجودة في المستند: ${doc.id}');
      }
    }

    // حساب المتوسط النهائي لكل محافظة
    for (final entry in data.entries) {
      if (entry.value['students_with_score'] > 0) {
        entry.value['average_score'] = 
            entry.value['total_score'] / entry.value['students_with_score'];
      } else {
        entry.value['average_score'] = 0.0;
      }
    }

    return data;
  }

  @override
  void initState() {
    super.initState();
    _loadStatistics();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('إحصائيات المحافظات', style: GoogleFonts.tajawal()),
        backgroundColor: Theme.of(context).colorScheme.primary,
        actions: [
          IconButton(
            icon: Icon(Icons.download),
            onPressed: _exportToExcel,
            tooltip: 'تصدير إلى Excel',
          ),
        ],
      ),
      body: Column(
        children: [
          // المربعات الإحصائية
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => StudentsPage(),
                        ),
                      );
                    },
                    child: _buildStatCard(
                      context,
                      'إجمالي الطلاب',
                      _totalStudents.toString(),
                      Icons.people,
                      Colors.blue,
                    ),
                  ),
                ),
                SizedBox(width: 12),
                Expanded(
                  child: GestureDetector(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => BooksCountPage(),
                        ),
                      );
                    },
                    child: _buildStatCard(
                      context,
                      'الكتب المقروءة',
                      _totalBooks.toString(),
                      Icons.book,
                      Colors.green,
                    ),
                  ),
                ),
                SizedBox(width: 12),
                Expanded(
                  child: GestureDetector(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => SpecialStudentsPage(),
                        ),
                      );
                    },
                    child: _buildStatCard(
                      context,
                      'الطلاب المتميزين',
                      _studentsWith50Books.toString(),
                      Icons.star,
                      Colors.orange,
                    ),
                  ),
                ),
              ],
            ),
          ),
          
          // شريط البحث
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                boxShadow: [
                  BoxShadow(
                    color: Colors.grey.withOpacity(0.3),
                    spreadRadius: 1,
                    blurRadius: 3,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: 'ابحث عن محافظة...',
                  hintStyle: GoogleFonts.tajawal(),
                  prefixIcon: Icon(Icons.search),
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                ),
                onChanged: (value) {
                  setState(() {
                    _searchQuery = value;
                  });
                },
              ),
            ),
          ),
          SizedBox(height: 16),
          Expanded(
            child: FutureBuilder<Map<String, Map<String, dynamic>>>(
              future: getGovernorateData(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  return Center(child: Text('خطأ: ${snapshot.error}', style: GoogleFonts.tajawal()));
                }

                final governorateData = snapshot.data ?? {};

                if (governorateData.isEmpty) {
                  return Center(child: Text('لا توجد بيانات متاحة', style: GoogleFonts.tajawal()));
                }

                // فلترة المحافظات حسب البحث
                final filteredEntries = governorateData.entries.where((entry) {
                  return entry.key.toLowerCase().contains(_searchQuery.toLowerCase());
                }).toList();

                if (filteredEntries.isEmpty) {
                  return Center(child: Text('لا توجد نتائج للبحث', style: GoogleFonts.tajawal()));
                }

                // ترتيب المحافظات حسب عدد الكتب (تنازلي)
                filteredEntries.sort((a, b) => b.value['books'].compareTo(a.value['books']));

                return Directionality(
                  textDirection: TextDirection.rtl,
                  child: ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: filteredEntries.length,
                    itemBuilder: (context, index) {
                      final entry = filteredEntries[index];
                      return _buildGovernorateCard(context, entry);
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(BuildContext context, String title, String value, IconData icon, Color color) {
    return Container(
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.2),
            spreadRadius: 1,
            blurRadius: 3,
            offset: Offset(0, 1),
          ),
        ],
      ),
      child: Column(
        children: [
          Icon(icon, size: 24, color: color),
          SizedBox(height: 8),
          Text(
            value,
            style: GoogleFonts.tajawal(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Theme.of(context).colorScheme.secondary,
            ),
          ),
          SizedBox(height: 4),
          Text(
            title,
            textAlign: TextAlign.center,
            style: GoogleFonts.tajawal(
              fontSize: 12,
              color: Colors.grey[700],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGovernorateCard(BuildContext context, MapEntry<String, Map<String, dynamic>> entry) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => GovernorateDetailsPage(
              governorateName: entry.key,
            ),
          ),
        );
      },
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
          boxShadow: [
            BoxShadow(
              color: Colors.grey.withOpacity(0.2),
              spreadRadius: 2,
              blurRadius: 5,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              entry.key,
              style: GoogleFonts.tajawal(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Theme.of(context).colorScheme.secondary,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildStatItem(
                  context,
                  'عدد الطلاب',
                  entry.value['students'].toString(),
                  Icons.people,
                ),
                _buildStatItem(
                  context,
                  'الكتب المقروءة',
                  entry.value['books'].toString(),
                  Icons.book,
                ),
              ],
            ),
            const SizedBox(height: 16),
            _buildScoreProgress(
              context,
              'متوسط قوة التلخيص',
              _safeConvertToDouble(entry.value['average_score']), // استخدام الدالة المساعدة
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatItem(BuildContext context, String title, String value, IconData icon) {
    return Column(
      children: [
        Icon(icon, size: 30, color: Theme.of(context).colorScheme.primary),
        SizedBox(height: 8),
        Text(
          title,
          style: GoogleFonts.tajawal(
            fontSize: 14,
            color: Colors.grey[700],
          ),
        ),
        Text(
          value,
          style: GoogleFonts.tajawal(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Theme.of(context).colorScheme.secondary,
          ),
        ),
      ],
    );
  }

  Widget _buildScoreProgress(BuildContext context, String title, double score) {
    final percentage = score.clamp(0.0, 100.0);
    final color = _getScoreColor(percentage);
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              title,
              style: GoogleFonts.tajawal(
                fontSize: 16,
                color: Colors.grey[700],
              ),
            ),
            Text(
              '${percentage.toStringAsFixed(1)}%',
              style: GoogleFonts.tajawal(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Theme.of(context).colorScheme.secondary,
              ),
            ),
          ],
        ),
        SizedBox(height: 8),
        LinearProgressIndicator(
          value: percentage / 100,
          minHeight: 10,
          backgroundColor: Colors.grey[200],
          valueColor: AlwaysStoppedAnimation<Color>(color),
          borderRadius: BorderRadius.circular(5),
        ),
      ],
    );
  }

  Color _getScoreColor(double score) {
    if (score >= 80) return Colors.green;
    if (score >= 60) return Colors.lightGreen;
    if (score >= 40) return Colors.yellow;
    if (score >= 20) return Colors.orange;
    return Colors.red;
  }
}

class GovernorateDetailsPage extends StatefulWidget {
  final String governorateName;

  const GovernorateDetailsPage({
    super.key,
    required this.governorateName,
  });

  @override
  State<GovernorateDetailsPage> createState() => _GovernorateDetailsPageState();
}

class _GovernorateDetailsPageState extends State<GovernorateDetailsPage> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  Future<Map<String, Map<String, dynamic>>> getDepartmentData() async {
    final usersCollection = FirebaseFirestore.instance.collection('users');
    final querySnapshot = await usersCollection
        .where('governorate', isEqualTo: widget.governorateName)
        .get();

    final data = <String, Map<String, dynamic>>{};

    for (final doc in querySnapshot.docs) {
      final userData = doc.data();
      final department = userData['department']?.toString().trim() ?? 'غير محدد';

      if (!data.containsKey(department)) {
        data[department] = {
          'students': 0,
          'books': 0,
          'total_score': 0.0,
          'students_with_score': 0,
        };
      }

      data[department]!['students'] = data[department]!['students']! + 1;

      try {
        // حساب عدد الكتب
        final booksSnapshot = await FirebaseFirestore.instance
            .collection('users')
            .doc(doc.id)
            .collection('books')
            .get();
        
        data[department]!['books'] = 
            data[department]!['books']! + booksSnapshot.size;

        // حساب متوسط التلخيص
        final score = userData['average_summary_score'] as double?;
        if (score != null && score > 0) {
          data[department]!['total_score'] += score;
          data[department]!['students_with_score'] += 1;
        }
      } catch (e) {
        debugPrint('خطأ في جلب البيانات للمستخدم ${doc.id}: $e');
      }
    }

    // حساب المتوسط النهائي لكل قسم
    for (final entry in data.entries) {
      if (entry.value['students_with_score'] > 0) {
        entry.value['average_score'] = 
            entry.value['total_score'] / entry.value['students_with_score'];
      } else {
        entry.value['average_score'] = 0.0;
      }
    }

    return data;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('إدارات محافظة ${widget.governorateName}', style: GoogleFonts.tajawal()),
        backgroundColor: Theme.of(context).colorScheme.primary,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                boxShadow: [
                  BoxShadow(
                    color: Colors.grey.withOpacity(0.3),
                    spreadRadius: 1,
                    blurRadius: 3,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: 'ابحث عن إدارة...',
                  hintStyle: GoogleFonts.tajawal(),
                  prefixIcon: Icon(Icons.search),
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                ),
                onChanged: (value) {
                  setState(() {
                    _searchQuery = value;
                  });
                },
              ),
            ),
          ),
          Expanded(
            child: FutureBuilder<Map<String, Map<String, dynamic>>>(
              future: getDepartmentData(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  return Center(child: Text('خطأ: ${snapshot.error}', style: GoogleFonts.tajawal()));
                }

                final departmentData = snapshot.data ?? {};

                if (departmentData.isEmpty) {
                  return Center(child: Text('لا توجد بيانات متاحة', style: GoogleFonts.tajawal()));
                }

                // فلترة الإدارات حسب البحث
                final filteredEntries = departmentData.entries.where((entry) {
                  return entry.key.toLowerCase().contains(_searchQuery.toLowerCase());
                }).toList();

                if (filteredEntries.isEmpty) {
                  return Center(child: Text('لا توجد نتائج للبحث', style: GoogleFonts.tajawal()));
                }

                // ترتيب الإدارات حسب عدد الكتب (تنازلي)
                filteredEntries.sort((a, b) => b.value['books'].compareTo(a.value['books']));

                return Directionality(
                  textDirection: TextDirection.rtl,
                  child: ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: filteredEntries.length,
                    itemBuilder: (context, index) {
                      final entry = filteredEntries[index];
                      return _buildDepartmentCard(context, entry);
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDepartmentCard(BuildContext context, MapEntry<String, Map<String, dynamic>> entry) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => DepartmentStudentsPage(
              governorateName: widget.governorateName,
              departmentName: entry.key,
            ),
          ),
        );
      },
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
          boxShadow: [
            BoxShadow(
              color: Colors.grey.withOpacity(0.2),
              spreadRadius: 2,
              blurRadius: 5,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              entry.key,
              style: GoogleFonts.tajawal(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Theme.of(context).colorScheme.secondary,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildStatItem(
                  context,
                  'عدد الطلاب',
                  entry.value['students'].toString(),
                  Icons.people,
                ),
                _buildStatItem(
                  context,
                  'الكتب المقروءة',
                  entry.value['books'].toString(),
                  Icons.book,
                ),
              ],
            ),
            const SizedBox(height: 16),
            _buildScoreProgress(
              context,
              'متوسط قوة التلخيص',
              entry.value['average_score'] ?? 0.0,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatItem(BuildContext context, String title, String value, IconData icon) {
    return Column(
      children: [
        Icon(icon, size: 30, color: Theme.of(context).colorScheme.primary),
        SizedBox(height: 8),
        Text(
          title,
          style: GoogleFonts.tajawal(
            fontSize: 14,
            color: Colors.grey[700],
          ),
        ),
        Text(
          value,
          style: GoogleFonts.tajawal(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Theme.of(context).colorScheme.secondary,
          ),
        ),
      ],
    );
  }

  Widget _buildScoreProgress(BuildContext context, String title, double score) {
    final percentage = score.clamp(0.0, 100.0);
    final color = _getScoreColor(percentage);
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              title,
              style: GoogleFonts.tajawal(
                fontSize: 16,
                color: Colors.grey[700],
              ),
            ),
            Text(
              '${percentage.toStringAsFixed(1)}%',
              style: GoogleFonts.tajawal(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Theme.of(context).colorScheme.secondary,
              ),
            ),
          ],
        ),
        SizedBox(height: 8),
        LinearProgressIndicator(
          value: percentage / 100,
          minHeight: 10,
          backgroundColor: Colors.grey[200],
          valueColor: AlwaysStoppedAnimation<Color>(color),
          borderRadius: BorderRadius.circular(5),
        ),
      ],
    );
  }

  Color _getScoreColor(double score) {
    if (score >= 80) return Colors.green;
    if (score >= 60) return Colors.lightGreen;
    if (score >= 40) return Colors.yellow;
    if (score >= 20) return Colors.orange;
    return Colors.red;
  }
}

class DepartmentStudentsPage extends StatefulWidget {
  final String governorateName;
  final String departmentName;

  const DepartmentStudentsPage({
    super.key,
    required this.governorateName,
    required this.departmentName,
  });

  @override
  State<DepartmentStudentsPage> createState() => _DepartmentStudentsPageState();
}

class _DepartmentStudentsPageState extends State<DepartmentStudentsPage> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  Future<List<Map<String, dynamic>>> getStudentsData() async {
    final usersCollection = FirebaseFirestore.instance.collection('users');
    final querySnapshot = await usersCollection
        .where('governorate', isEqualTo: widget.governorateName)
        .where('department', isEqualTo: widget.departmentName)
        .get();

    final studentsData = <Map<String, dynamic>>[];

    for (final doc in querySnapshot.docs) {
      final userData = doc.data();
      final booksSnapshot = await FirebaseFirestore.instance
          .collection('users')
          .doc(doc.id)
          .collection('books')
          .get();

      studentsData.add({
        'id': doc.id,
        'name': userData['name']?.toString().trim() ?? 'غير معروف',
        'school': userData['school']?.toString().trim() ?? 'غير معروف',
        'average_summary_score': userData['average_summary_score']?.toString().trim() ?? 'غير متاح',
        'phoneNumber': userData['phoneNumber']?.toString().trim() ?? 'غير متوفر',
        'books_count': booksSnapshot.size,
      });
    }

    return studentsData;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('طلاب ${widget.departmentName} - ${widget.governorateName}', style: GoogleFonts.tajawal()),
        backgroundColor: Theme.of(context).colorScheme.primary,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                boxShadow: [
                  BoxShadow(
                    color: Colors.grey.withOpacity(0.3),
                    spreadRadius: 1,
                    blurRadius: 3,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: 'ابحث عن طالب...',
                  hintStyle: GoogleFonts.tajawal(),
                  prefixIcon: Icon(Icons.search),
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                ),
                onChanged: (value) {
                  setState(() {
                    _searchQuery = value;
                  });
                },
              ),
            ),
          ),
          Expanded(
            child: FutureBuilder<List<Map<String, dynamic>>>(
              future: getStudentsData(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  return Center(child: Text('خطأ: ${snapshot.error}', style: GoogleFonts.tajawal()));
                }

                var studentsData = snapshot.data ?? [];

                if (studentsData.isEmpty) {
                  return Center(child: Text('لا توجد بيانات طلاب متاحة', style: GoogleFonts.tajawal()));
                }

                // فلترة الطلاب حسب البحث
                studentsData = studentsData.where((student) {
                  return student['name'].toLowerCase().contains(_searchQuery.toLowerCase()) ||
                         student['school'].toLowerCase().contains(_searchQuery.toLowerCase()) ||
                         student['phoneNumber'].toLowerCase().contains(_searchQuery.toLowerCase());
                }).toList();

                if (studentsData.isEmpty) {
                  return Center(child: Text('لا توجد نتائج للبحث', style: GoogleFonts.tajawal()));
                }

                // ترتيب الطلاب حسب عدد الكتب (تنازلي)
                studentsData.sort((a, b) => b['books_count'].compareTo(a['books_count']));

                return Directionality(
                  textDirection: TextDirection.rtl,
                  child: ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: studentsData.length,
                    itemBuilder: (context, index) {
                      final student = studentsData[index];
                      return _buildStudentCard(context, student);
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStudentCard(BuildContext context, Map<String, dynamic> student) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => StudentBooksPage(
              studentId: student['id'],
              studentName: student['name'],
            ),
          ),
        );
      },
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
          boxShadow: [
            BoxShadow(
              color: Colors.grey.withOpacity(0.2),
              spreadRadius: 2,
              blurRadius: 5,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  student['name'],
                  style: GoogleFonts.tajawal(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).colorScheme.secondary,
                  ),
                ),
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.primary.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '${student['books_count']} كتاب',
                    style: GoogleFonts.tajawal(
                      fontSize: 14,
                   
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'المدرسة: ${student['school']}',
              style: GoogleFonts.tajawal(
                fontSize: 16,
                color: Colors.grey[700],
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Text(
                  'قوة التلخيص: ',
                  style: GoogleFonts.tajawal(
                    fontSize: 16,
                    color: Colors.grey[700],
                  ),
                ),
                Text(
                  student['average_summary_score'],
                  style: GoogleFonts.tajawal(
                    fontSize: 16,
                    color: Colors.blue,
                    fontWeight: FontWeight.bold,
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

class StudentBooksPage extends StatefulWidget {
  final String studentId;
  final String studentName;

  const StudentBooksPage({
    super.key,
    required this.studentId,
    required this.studentName,
  });

  @override
  State<StudentBooksPage> createState() => _StudentBooksPageState();
}

class _StudentBooksPageState extends State<StudentBooksPage> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('كتب الطالب ${widget.studentName}', style: GoogleFonts.tajawal()),
        backgroundColor: Theme.of(context).colorScheme.primary,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                boxShadow: [
                  BoxShadow(
                    color: Colors.grey.withOpacity(0.3),
                    spreadRadius: 1,
                    blurRadius: 3,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: 'ابحث عن كتاب...',
                  hintStyle: GoogleFonts.tajawal(),
                  prefixIcon: Icon(Icons.search),
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                ),
                onChanged: (value) {
                  setState(() {
                    _searchQuery = value;
                  });
                },
              ),
            ),
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('users')
                  .doc(widget.studentId)
                  .collection('books')
                  .snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return Center(child: CircularProgressIndicator());
                }

                var books = snapshot.data!.docs.where((doc) {
                  final title = doc['title'].toString().toLowerCase();
                  return title.contains(_searchQuery.toLowerCase());
                }).toList();

                if (books.isEmpty) {
                  return Center(
                    child: Text(
                      'لا توجد كتب مسجلة',
                      style: GoogleFonts.tajawal(fontSize: 18),
                    ),
                  );
                }

                return Directionality(
                  textDirection: TextDirection.rtl,
                  child: ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: books.length,
                    itemBuilder: (context, index) {
                      final book = books[index];
                      return _buildBookCard(context, book);
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBookCard(BuildContext context, QueryDocumentSnapshot book) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => BookDetailsPage(
              title: book['title'],
              author: book['author'],
              summary: book['summary'],
              bookId: book.id,
              studentId: widget.studentId,
              evaluationScore: book['evaluation_score']?.toString() ?? '0',
            ),
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
          boxShadow: [
            BoxShadow(
              color: Colors.grey.withOpacity(0.2),
              spreadRadius: 2,
              blurRadius: 5,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            Icon(Icons.book, size: 40, color: Theme.of(context).colorScheme.primary),
            SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    book['title'],
                    style: GoogleFonts.tajawal(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'المؤلف: ${book['author']}',
                    style: GoogleFonts.tajawal(
                      fontSize: 16,
                      color: Colors.grey[700],
                    ),
                  ),
                  if (book['evaluation_score'] != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Container(
                        padding: EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                        decoration: BoxDecoration(
                          color: _getScoreColor(double.parse(book['evaluation_score'].toString()) * 10),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '${book['evaluation_score']}/10',
                          style: GoogleFonts.tajawal(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _getScoreColor(double score) {
    if (score >= 80) return Colors.green;
    if (score >= 60) return Colors.lightGreen;
    if (score >= 40) return Colors.yellow;
    if (score >= 20) return Colors.orange;
    return Colors.red;
  }
}

class BookDetailsPage extends StatefulWidget {
  final String title;
  final String author;
  final String summary;
  final String bookId;
  final String studentId;
  final String evaluationScore;

  const BookDetailsPage({
    required this.title,
    required this.author,
    required this.summary,
    required this.bookId,
    required this.studentId,
    required this.evaluationScore,
    super.key,
  });

  @override
  _BookDetailsPageState createState() => _BookDetailsPageState();
}

class _BookDetailsPageState extends State<BookDetailsPage> {
  bool isEditing = false;
  bool isEditingScore = false;
  late TextEditingController _summaryController;
  late TextEditingController _scoreController;

  @override
  void initState() {
    super.initState();
    _summaryController = TextEditingController(text: widget.summary);
    _scoreController = TextEditingController(text: widget.evaluationScore);
  }

  @override
  void dispose() {
    _summaryController.dispose();
    _scoreController.dispose();
    super.dispose();
  }

  Future<void> _saveChanges() async {
    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(widget.studentId)
          .collection('books')
          .doc(widget.bookId)
          .update({
            'summary': _summaryController.text,
            'evaluation_score': double.tryParse(_scoreController.text) ?? 0.0,
          });

      setState(() {
        isEditing = false;
        isEditingScore = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تم حفظ التعديلات بنجاح', style: GoogleFonts.tajawal())),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('حدث خطأ أثناء الحفظ', style: GoogleFonts.tajawal())),
      );
    }
  }

  Widget _buildDetailBox({required String label, required String value}) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey[200],
        borderRadius: BorderRadius.circular(12),
      ),
      child: RichText(
        text: TextSpan(
          text: '$label ',
          style: GoogleFonts.tajawal(
            fontSize: 18,
            color: Theme.of(context).colorScheme.primary,
            fontWeight: FontWeight.bold,
          ),
          children: [
            TextSpan(
              text: value,
              style: GoogleFonts.tajawal(
                fontSize: 18,
                color: Colors.black,
                fontWeight: FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildScoreBox() {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey[200],
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'التقييم: ',
                style: GoogleFonts.tajawal(
                  fontSize: 18,
                  color: Theme.of(context).colorScheme.primary,
                  fontWeight: FontWeight.bold,
                ),
              ),
              isEditingScore
                  ? IconButton(
                      icon: Icon(Icons.check, color: Theme.of(context).colorScheme.primary),
                      onPressed: _saveChanges,
                    )
                  : IconButton(
                      icon: Icon(Icons.edit, color: Theme.of(context).colorScheme.primary),
                      onPressed: () {
                        setState(() {
                          isEditingScore = true;
                        });
                      },
                    ),
            ],
          ),
          SizedBox(height: 8),
          isEditingScore
              ? TextField(
                  controller: _scoreController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    hintText: 'أدخل التقييم من 10',
                    border: OutlineInputBorder(),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                )
              : Container(
                  padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: _getScoreColor(double.parse(_scoreController.text) * 10),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '${_scoreController.text}/10',
                    style: GoogleFonts.tajawal(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: const Color.fromARGB(255, 0, 0, 0),
                    ),
                  ),
                ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: Colors.white,
                appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          iconTheme: IconThemeData(color: Colors.black),
          title: Text(
            'تفاصيل الكتاب',
            style: GoogleFonts.tajawal(
              color: Colors.black,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        body: Padding(
          padding: const EdgeInsets.all(16.0),
          child: SingleChildScrollView(
            child: Column(
              children: [
                _buildDetailBox(label: 'اسم الكتاب:', value: widget.title),
                SizedBox(height: 16),
                _buildDetailBox(label: 'اسم المؤلف:', value: widget.author),
                SizedBox(height: 16),
                _buildScoreBox(),
                SizedBox(height: 16),
                Container(
                  padding: EdgeInsets.all(12),
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: Colors.grey[200],
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'الملخص:',
                            style: GoogleFonts.tajawal(
                              fontSize: 18,
                              color: Theme.of(context).colorScheme.primary,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          isEditing
                              ? IconButton(
                                  icon: Icon(Icons.check, color: Theme.of(context).colorScheme.primary),
                                  onPressed: _saveChanges,
                                )
                              : IconButton(
                                  icon: Icon(Icons.edit, color: Theme.of(context).colorScheme.primary),
                                  onPressed: () {
                                    setState(() {
                                      isEditing = true;
                                    });
                                  },
                                ),
                        ],
                      ),
                      SizedBox(height: 8),
                      isEditing
                          ? TextField(
                              controller: _summaryController,
                              maxLines: null,
                              expands: true,
                              style: GoogleFonts.tajawal(fontSize: 16),
                              decoration: InputDecoration(
                                border: OutlineInputBorder(),
                                filled: true,
                                fillColor: Colors.white,
                              ),
                            )
                          : Text(
                              _summaryController.text,
                              style: GoogleFonts.tajawal(fontSize: 16),
                            ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

_getScoreColor(double d) {
}