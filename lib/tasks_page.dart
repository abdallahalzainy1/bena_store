import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'dart:math';
import 'package:shared_preferences/shared_preferences.dart';

String _generateRandomId() {
  const chars = 'abcdefghijklmnopqrstuvwxyz0123456789';
  final random = Random();
  return String.fromCharCodes(
    Iterable.generate(
      20,
      (_) => chars.codeUnitAt(random.nextInt(chars.length)),
    ),
  );
}

class TasksPage extends StatefulWidget {
  const TasksPage({super.key});

  @override
  State<TasksPage> createState() => _TasksPageState();
}

class _TasksPageState extends State<TasksPage> {
  String? _randomTaskId;
  String searchQuery = '';
  final GlobalKey<RefreshIndicatorState> _refreshIndicatorKey = GlobalKey<RefreshIndicatorState>();

  @override
  void initState() {
    super.initState();
    _getOrCreateTaskId();
  }

  Future<void> _getOrCreateTaskId() async {
    final prefs = await SharedPreferences.getInstance();
    _randomTaskId = prefs.getString('random_task_id');
    
    if (_randomTaskId == null) {
      _randomTaskId = _generateRandomId();
      await prefs.setString('random_task_id', _randomTaskId!);
    }
    
    if (mounted) setState(() {});
  }

  Future<void> _refreshTasks() async {
    setState(() {});
    await Future.delayed(const Duration(milliseconds: 500));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            // 🔍 Search bar
            Padding(
              padding: const EdgeInsets.all(12.0),
              child: Container(
                height: 45,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey.shade400),
                  borderRadius: BorderRadius.circular(25),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.search, color: Colors.grey),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        onChanged: (value) {
                          setState(() {
                            searchQuery = value;
                          });
                        },
                        style: GoogleFonts.tajawal(fontSize: 16),
                        decoration: InputDecoration(
                          hintText: 'ابحث عن المهمة...',
                          hintStyle: GoogleFonts.tajawal(
                            fontSize: 16,
                            color: Colors.grey,
                          ),
                          border: InputBorder.none,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // 📚 Tasks list
            Expanded(
              child: RefreshIndicator(
                key: _refreshIndicatorKey,
                onRefresh: _refreshTasks,
                child: StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('tasks')
                      .orderBy('createdAt', descending: true)
                      .snapshots(),
                  builder: (context, snapshot) {
                    if (!snapshot.hasData) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    final tasks = snapshot.data!.docs.where((doc) {
                      final title = doc['title']?.toString().toLowerCase() ?? '';
                      final reward = doc['reward']?.toString().toLowerCase() ?? '';
                      final deadline = doc['deadline']?.toDate();
                      
                      // التحقق من أن الموعد النهائي لم يحن بعد أو لم يتم تحديده
                      final isDeadlineValid = deadline == null || deadline.isAfter(DateTime.now());
                      
                      return (title.contains(searchQuery.toLowerCase()) || 
                             reward.contains(searchQuery.toLowerCase())) &&
                             isDeadlineValid;
                    }).toList();

                    if (tasks.isEmpty) {
                      return Center(
                        child: Text(
                          'لا توجد مهام.',
                          style: GoogleFonts.tajawal(fontSize: 18),
                        ),
                      );
                    }

                    return ListView.builder(
                      itemCount: tasks.length,
                      itemBuilder: (context, index) {
                        final task = tasks[index];
                        final taskId = task.id;
                        final title = task['title'] ?? 'بدون عنوان';
                        final deadline = task['deadline']?.toDate();
                        final deadlineType = task['deadlineType'] ?? 'date';
                        final booksCount = task['booksCount'] ?? 0;
                        final summaryStrength = task['summaryStrength'] ?? 0;
                        final reward = task['reward'] ?? '';
                        final isCompleted = task['isCompleted'] ?? false;
                        final taskOwnerId = task['taskId'] ?? '';

                        // إذا كانت المهمة مكتملة، لا نعرضها
                        if (isCompleted) {
                          return const SizedBox.shrink();
                        }

                        return Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          child: GestureDetector(
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => TaskDetailsPage(
                                    taskId: taskId,
                                    taskTitle: title,
                                  ),
                                ),
                              );
                            },
                            child: Container(
                              decoration: BoxDecoration(
                                color: const Color(0xFFF1F1F1),
                                borderRadius: BorderRadius.circular(16),
                              ),
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      const Icon(Icons.task, color: Color(0xFF5A34A2)),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          title,
                                          style: GoogleFonts.tajawal(
                                            fontSize: 18,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                      // زر إكمال المهمة (يظهر فقط للمالك)
                                      if (_randomTaskId == taskOwnerId)
                                      IconButton(
                                        icon: const Icon(Icons.check_circle, color: Colors.green),
                                        onPressed: () async {
                                          await FirebaseFirestore.instance
                                              .collection('tasks')
                                              .doc(taskId)
                                              .update({'isCompleted': true});
                                          _refreshTasks();
                                        },
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  _buildTaskDetailRow(
                                    'عدد الكتب:',
                                    booksCount.toString(),
                                  ),
                                  const SizedBox(height: 8),
                                  _buildTaskDetailRow(
                                    'قوة التلخيص:',
                                    '$summaryStrength/10',
                                  ),
                                  const SizedBox(height: 8),
                                  _buildTaskDetailRow(
                                    'الموعد النهائي:',
                                    deadline != null 
                                      ? deadlineType == 'date'
                                        ? DateFormat('yyyy-MM-dd').format(deadline)
                                        : DateFormat('HH:mm').format(deadline)
                                      : 'غير محدد',
                                  ),
                                  if (reward.isNotEmpty) const SizedBox(height: 8),
                                  if (reward.isNotEmpty)
                                    _buildTaskDetailRow(
                                      'الجائزة:',
                                      reward,
                                    ),
                                  const SizedBox(height: 8),
                                  // إحصائيات المشاركين والكتب
                                  FutureBuilder<QuerySnapshot>(
                                    future: FirebaseFirestore.instance
                                        .collection('tasks')
                                        .doc(taskId)
                                        .collection('participants')
                                        .get(),
                                    builder: (context, participantsSnapshot) {
                                      if (!participantsSnapshot.hasData) {
                                        return const SizedBox();
                                      }
                                      final participantsCount = participantsSnapshot.data!.docs.length;
                                      
                                      return FutureBuilder<int>(
                                        future: _getTotalReadBooks(taskId, summaryStrength),
                                        builder: (context, booksSnapshot) {
                                          final totalBooks = booksSnapshot.data ?? 0;
                                          
                                          return Column(
                                            children: [
                                              _buildTaskDetailRow(
                                                'عدد المشاركين:',
                                                participantsCount.toString(),
                                              ),
                                              const SizedBox(height: 8),
                                              _buildTaskDetailRow(
                                                'إجمالي الكتب المقروءة:',
                                                '$totalBooks/$booksCount',
                                              ),
                                            ],
                                          );
                                        },
                                      );
                                    },
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),

      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color(0xFF5A34A2),
        onPressed: () {
          if (_randomTaskId != null) {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => AddTaskPage(taskId: _randomTaskId!)),
            ).then((_) {
              // عند العودة من صفحة إضافة المهمة، نقوم بتحديث القائمة
              _refreshTasks();
            });
          }
        },
        child: const Icon(Icons.add, color: Color(0xFFFDCA3F)),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
    );
  }

  Future<int> _getTotalReadBooks(String taskId, int requiredStrength) async {
    try {
      final participants = await FirebaseFirestore.instance
          .collection('tasks')
          .doc(taskId)
          .collection('participants')
          .get();

      int totalBooks = 0;
      
      for (var participant in participants.docs) {
        final userId = participant.id;
        final joinedAt = (participant.data()['joinedAt'] as Timestamp).toDate();
        
        final booksQuery = await FirebaseFirestore.instance
            .collection('users')
            .doc(userId)
            .collection('books')
            .where('createdAt', isGreaterThan: joinedAt)
            .get();

        for (var bookDoc in booksQuery.docs) {
          final bookData = bookDoc.data() as Map<String, dynamic>;
          final evaluationScore = bookData['evaluation_score'] ?? 0;
          
          if (evaluationScore >= requiredStrength) {
            totalBooks++;
          }
        }
      }
      
      return totalBooks;
    } catch (e) {
      return 0;
    }
  }

  Widget _buildTaskDetailRow(String label, String value) {
    return Row(
      children: [
        Text(
          label,
          style: GoogleFonts.tajawal(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: const Color(0xFF5A34A2),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          value,
          style: GoogleFonts.tajawal(
            fontSize: 16,
          ),
        ),
      ],
    );
  }
}

class TaskDetailsPage extends StatelessWidget {
  final String taskId;
  final String taskTitle;

  const TaskDetailsPage({
    required this.taskId,
    required this.taskTitle,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'تفاصيل المهمة: $taskTitle',
          style: GoogleFonts.tajawal(),
        ),
      ),
      body: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance
            .collection('tasks')
            .doc(taskId)
            .snapshots(),
        builder: (context, taskSnapshot) {
          if (!taskSnapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final taskData = taskSnapshot.data!.data() as Map<String, dynamic>;
          final summaryStrength = taskData['summaryStrength'] ?? 0;

          return StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('tasks')
                .doc(taskId)
                .collection('participants')
                .snapshots(),
            builder: (context, participantsSnapshot) {
              if (!participantsSnapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }

              final participants = participantsSnapshot.data!.docs;

              if (participants.isEmpty) {
                return Center(
                  child: Text(
                    'لا يوجد مشاركون في هذه المهمة',
                    style: GoogleFonts.tajawal(fontSize: 18),
                  ),
                );
              }

              return ListView.builder(
                itemCount: participants.length,
                itemBuilder: (context, index) {
                  final participant = participants[index];
                  final userId = participant.id;
                  final name = participant['name'] ?? 'غير معروف';
                  final department = participant['department'] ?? 'غير محدد';
                  final governorate = participant['governorate'] ?? 'غير محدد';
                  final school = participant['school'] ?? 'غير محدد';

                  return FutureBuilder<int>(
                    future: _getUserReadBooksCount(userId, participant['joinedAt'] as Timestamp, summaryStrength),
                    builder: (context, booksSnapshot) {
                      final readBooksCount = booksSnapshot.data ?? 0;
                      final booksCount = taskData['booksCount'] ?? 0;
                      final progress = booksCount > 0 ? (readBooksCount / booksCount * 100).toInt() : 0;

                      return Card(
                        margin: const EdgeInsets.all(8),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                name,
                                style: GoogleFonts.tajawal(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: const Color(0xFF5A34A2),
                                ),
                              ),
                              const SizedBox(height: 8),
                              _buildParticipantDetailRow('الإدارة:', department),
                              _buildParticipantDetailRow('المحافظة:', governorate),
                              _buildParticipantDetailRow('المدرسة:', school),
                              _buildParticipantDetailRow('عدد الكتب المقروءة:', '$readBooksCount'),
                              const SizedBox(height: 8),
                              LinearProgressIndicator(
                                value: progress / 100,
                                backgroundColor: Colors.grey[300],
                                valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF5A34A2)),
                              ),
                              Text(
                                '$progress%',
                                style: GoogleFonts.tajawal(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
              );
            },
          );
        },
      ),
    );
  }

  Future<int> _getUserReadBooksCount(String userId, Timestamp joinedAt, int requiredStrength) async {
    try {
      final booksQuery = await FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .collection('books')
          .where('createdAt', isGreaterThan: joinedAt.toDate())
          .get();

      int count = 0;
      for (var bookDoc in booksQuery.docs) {
        final bookData = bookDoc.data() as Map<String, dynamic>;
        final evaluationScore = bookData['evaluation_score'] ?? 0;
        
        if (evaluationScore >= requiredStrength) {
          count++;
        }
      }
      return count;
    } catch (e) {
      return 0;
    }
  }

  Widget _buildParticipantDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Text(
            label,
            style: GoogleFonts.tajawal(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            value,
            style: GoogleFonts.tajawal(),
          ),
        ],
      ),
    );
  }
}

class AddTaskPage extends StatefulWidget {
  final String taskId;
  const AddTaskPage({required this.taskId, super.key});

  @override
  State<AddTaskPage> createState() => _AddTaskPageState();
}

class _AddTaskPageState extends State<AddTaskPage> {
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _booksCountController = TextEditingController();
  final TextEditingController _summaryStrengthController = TextEditingController();
  final TextEditingController _rewardController = TextEditingController();
  DateTime? _selectedDate;
  TimeOfDay? _selectedTime;
  String _deadlineType = 'date';
  bool _isLoading = false;

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime(2101),
    );
    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  Future<void> _selectTime(BuildContext context) async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    if (picked != null && picked != _selectedTime) {
      setState(() {
        _selectedTime = picked;
      });
    }
  }

  Future<void> _saveTask() async {
    if (!mounted) return;

    final title = _titleController.text.trim();
    final booksCount = int.tryParse(_booksCountController.text) ?? 0;
    final summaryStrength = int.tryParse(_summaryStrengthController.text) ?? 0;
    final reward = _rewardController.text.trim();

    if (title.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('يجب إدخال عنوان للمهمة')),
      );
      return;
    }

    if (booksCount <= 0 || summaryStrength <= 0) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('يجب تحديد عدد الكتب وقوة التلخيص')),
      );
      return;
    }

    if ((_deadlineType == 'date' && _selectedDate == null) ||
        (_deadlineType == 'time' && _selectedTime == null)) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('يجب تحديد الموعد النهائي')),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      DateTime? deadline;
      if (_deadlineType == 'date' && _selectedDate != null) {
        deadline = _selectedDate;
      } else if (_deadlineType == 'time' && _selectedTime != null) {
        final now = DateTime.now();
        deadline = DateTime(
          now.year,
          now.month,
          now.day,
          _selectedTime!.hour,
          _selectedTime!.minute,
        );
      }

      final taskData = {
        'taskId': widget.taskId,
        'title': title,
        'booksCount': booksCount,
        'summaryStrength': summaryStrength,
        'deadline': deadline,
        'deadlineType': _deadlineType,
        'reward': reward,
        'createdAt': Timestamp.now(),
        'isCompleted': false,
      };
      
      await FirebaseFirestore.instance
          .collection('tasks')
          .add(taskData);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم حفظ المهمة بنجاح')),
      );
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('حدث خطأ أثناء حفظ المهمة: $e')),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black),
        title: Text(
          'إضافة مهمة جديدة',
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
              _buildInputField(
                controller: _titleController,
                label: 'عنوان المهمة',
                hintText: 'أدخل عنوان المهمة',
              ),
              const SizedBox(height: 16),
              _buildInputField(
                controller: _booksCountController,
                label: 'عدد الكتب',
                hintText: 'أدخل عدد الكتب المطلوبة',
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 16),
              _buildInputField(
                controller: _summaryStrengthController,
                label: 'متوسط قوة التلخيص لكل كتاب',
                hintText: 'من 1 إلى 10',
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 16),
              Text(
                'نوع الموعد النهائي:',
                style: GoogleFonts.tajawal(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF5A34A2),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: RadioListTile<String>(
                      title: Text('تاريخ', style: GoogleFonts.tajawal()),
                      value: 'date',
                      groupValue: _deadlineType,
                      onChanged: (String? value) {
                        setState(() {
                          _deadlineType = value!;
                        });
                      },
                    ),
                  ),
                  Expanded(
                    child: RadioListTile<String>(
                      title: Text('وقت', style: GoogleFonts.tajawal()),
                      value: 'time',
                      groupValue: _deadlineType,
                      onChanged: (String? value) {
                        setState(() {
                          _deadlineType = value!;
                        });
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFF1F1F1),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  minimumSize: const Size(double.infinity, 50),
                ),
                onPressed: () {
                  if (_deadlineType == 'date') {
                    _selectDate(context);
                  } else {
                    _selectTime(context);
                  }
                },
                child: Text(
                  _deadlineType == 'date'
                      ? _selectedDate != null
                          ? 'التاريخ المحدد: ${DateFormat('yyyy-MM-dd').format(_selectedDate!)}'
                          : 'اختر تاريخًا'
                      : _selectedTime != null
                          ? 'الوقت المحدد: ${_selectedTime!.format(context)}'
                          : 'اختر وقتًا',
                  style: GoogleFonts.tajawal(
                    fontSize: 16,
                    color: Colors.black,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              _buildInputField(
                controller: _rewardController,
                label: 'الجائزة (اختياري)',
                hintText: 'ماذا ستحصل عند إنجاز المهمة؟',
              ),
              const SizedBox(height: 24),
              InkWell(
                onTap: _saveTask,
                child: Container(
                  width: double.infinity,
                  height: 55,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFDCA3F),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Center(
                    child: _isLoading
                        ? const CircularProgressIndicator(color: Colors.white)
                        : Text(
                            'حفظ المهمة',
                            style: GoogleFonts.tajawal(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInputField({
    required TextEditingController controller,
    required String label,
    required String hintText,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.tajawal(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: const Color(0xFF5A34A2),
          ),
        ),
        const SizedBox(height: 8),
        Container(
          height: 60,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: Colors.grey[200],
            borderRadius: BorderRadius.circular(12),
          ),
          child: Center(
            child: TextField(
              controller: controller,
              keyboardType: keyboardType,
              style: GoogleFonts.tajawal(fontSize: 16),
              decoration: InputDecoration(
                border: InputBorder.none,
                hintText: hintText,
                hintStyle: GoogleFonts.tajawal(fontSize: 16),
              ),
            ),
          ),
        ),
      ],
    );
  }
}