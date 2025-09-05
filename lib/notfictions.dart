import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:flutter_colorpicker/flutter_colorpicker.dart';

class NotificationPage extends StatefulWidget {
  @override
  _NotificationPageState createState() => _NotificationPageState();
}

class _NotificationPageState extends State<NotificationPage> {
  final TextEditingController _messageController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  Color _backgroundColor = Colors.white;
  Color _textColor = Colors.black;
  int _selectedDays = 1;
  int _selectedHours = 0;
  int _selectedMinutes = 0;
  bool _showHistory = false;
  bool _showPhoneSection = false;
  bool _showBackgroundColorPicker = false;
  bool _showTextColorPicker = false;

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  @override
  void initState() {
    super.initState();
    _loadPhoneNumber();
  }

  void _loadPhoneNumber() async {
    try {
      DocumentSnapshot userDoc = await _firestore.collection('users').doc('phone').get();
      if (userDoc.exists) {
        setState(() {
          _phoneController.text = userDoc['phone'] ?? '';
        });
      }
    } catch (e) {
      print('Error loading phone number: $e');
    }
  }

  void _savePhoneNumber() async {
    if (_phoneController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('الرجاء إدخال رقم الهاتف')),
      );
      return;
    }

    try {
      await _firestore.collection('users').doc('phone').set({
        'phone': _phoneController.text,
        'updatedAt': Timestamp.now(),
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تم حفظ رقم الهاتف بنجاح')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('حدث خطأ أثناء حفظ رقم الهاتف: $e')),
      );
    }
  }

  void _saveNotification() async {
    if (_messageController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('الرجاء إدخال رسالة')),
      );
      return;
    }

    try {
      await _firestore.collection('notficitions').add({
        'message': _messageController.text,
        'backgroundColor': _backgroundColor.value.toRadixString(16),
        'textColor': _textColor.value.toRadixString(16),
        'duration': {
          'days': _selectedDays,
          'hours': _selectedHours,
          'minutes': _selectedMinutes,
        },
        'createdAt': Timestamp.now(),
        'expiresAt': Timestamp.fromDate(
          DateTime.now().add(
            Duration(
              days: _selectedDays,
              hours: _selectedHours,
              minutes: _selectedMinutes,
            ),
          ),
        ),
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تم حفظ الإشعار بنجاح')),
      );

      _messageController.clear();
      setState(() {
        _backgroundColor = Colors.white;
        _textColor = Colors.black;
        _selectedDays = 1;
        _selectedHours = 0;
        _selectedMinutes = 0;
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('حدث خطأ أثناء الحفظ: $e')),
      );
    }
  }

  void _deleteNotification(String id) async {
    try {
      await _firestore.collection('notficitions').doc(id).delete();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تم حذف الإشعار بنجاح')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('حدث خطأ أثناء الحذف: $e')),
      );
    }
  }

  void _changeBackgroundColor(Color color) => setState(() => _backgroundColor = color);
  void _changeTextColor(Color color) => setState(() => _textColor = color);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_showPhoneSection ? 'إدارة رقم الهاتف' : 'إنشاء إشعار جديد', 
                style: TextStyle(fontFamily: 'Tajawal')),
        backgroundColor: Colors.blue[700],
        centerTitle: true,
        actions: [
          if (!_showPhoneSection) // إخفاء أيقونة السجل عند عرض قسم الهاتف
          IconButton(
            icon: Icon(Icons.history, size: 28),
            onPressed: () {
              setState(() {
                _showHistory = !_showHistory;
              });
            },
            tooltip: 'عرض السجل',
          ),
          IconButton(
            icon: Icon(Icons.phone, size: 28),
            onPressed: () {
              setState(() {
                _showPhoneSection = !_showPhoneSection;
                _showHistory = false;
              });
            },
            tooltip: 'إدارة رقم الهاتف',
          ),
        ],
      ),
      body: _showPhoneSection ? _buildPhoneSection() : 
            (_showHistory ? _buildHistorySection() : _buildCreateSection()),
    );
  }

  Widget _buildPhoneSection() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'رقم الهاتف:',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, fontFamily: 'Tajawal'),
          ),
          SizedBox(height: 8),
          TextField(
            controller: _phoneController,
            keyboardType: TextInputType.phone,
            decoration: InputDecoration(
              border: OutlineInputBorder(),
              hintText: 'أدخل رقم الهاتف هنا...',
              hintStyle: TextStyle(fontFamily: 'Tajawal'),
            ),
            style: TextStyle(fontFamily: 'Tajawal'),
          ),
          SizedBox(height: 20),
          Center(
            child: ElevatedButton(
              onPressed: _savePhoneNumber,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue[700],
                padding: EdgeInsets.symmetric(horizontal: 40, vertical: 15),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: Text(
                'حفظ رقم الهاتف',
                style: TextStyle(fontSize: 18, fontFamily: 'Tajawal', color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCreateSection() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // معاينة الرسالة
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: _backgroundColor,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.shade300),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black12,
                    blurRadius: 4,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: Text(
                _messageController.text.isEmpty ? 'معاينة الرسالة' : _messageController.text,
                style: TextStyle(
                  color: _textColor,
                  fontSize: 16,
                  fontFamily: 'Tajawal',
                ),
                textAlign: TextAlign.center,
              ),
            ),
            SizedBox(height: 20),

            Text(
              'الرسالة:',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, fontFamily: 'Tajawal'),
            ),
            SizedBox(height: 8),
            Container(
              decoration: BoxDecoration(
                color: _backgroundColor,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.grey),
              ),
              child: TextField(
                controller: _messageController,
                maxLines: 4,
                style: TextStyle(color: _textColor, fontFamily: 'Tajawal'),
                decoration: InputDecoration(
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.all(12),
                  hintText: 'أدخل رسالتك هنا...',
                  hintStyle: TextStyle(color: Colors.grey[600], fontFamily: 'Tajawal'),
                ),
                onChanged: (value) {
                  setState(() {}); // لتحديث المعاينة
                },
              ),
            ),
            SizedBox(height: 20),

            // ألوان الخلفية والنص في صف واحد
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'لون الخلفية:',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, fontFamily: 'Tajawal'),
                      ),
                      SizedBox(height: 8),
                      GestureDetector(
                        onTap: () {
                          setState(() {
                            _showBackgroundColorPicker = true;
                            _showTextColorPicker = false;
                          });
                        },
                        child: Container(
                          height: 50,
                          decoration: BoxDecoration(
                            color: _backgroundColor,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.grey),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.color_lens, color: _getContrastColor(_backgroundColor)),
                              SizedBox(width: 8),
                              Text(
                                'اختر لون الخلفية',
                                style: TextStyle(
                                  color: _getContrastColor(_backgroundColor),
                                  fontFamily: 'Tajawal',
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'لون النص:',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, fontFamily: 'Tajawal'),
                      ),
                      SizedBox(height: 8),
                      GestureDetector(
                        onTap: () {
                          setState(() {
                            _showTextColorPicker = true;
                            _showBackgroundColorPicker = false;
                          });
                        },
                        child: Container(
                          height: 50,
                          decoration: BoxDecoration(
                            color: _textColor,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.grey),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.format_color_text, color: _getContrastColor(_textColor)),
                              SizedBox(width: 8),
                              Text(
                                'اختر لون النص',
                                style: TextStyle(
                                  color: _getContrastColor(_textColor),
                                  fontFamily: 'Tajawal',
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            SizedBox(height: 16),

            // عجلة الألوان
            if (_showBackgroundColorPicker || _showTextColorPicker)
              Column(
                children: [
                  ColorPicker(
                    pickerColor: _showBackgroundColorPicker ? _backgroundColor : _textColor,
                    onColorChanged: _showBackgroundColorPicker ? _changeBackgroundColor : _changeTextColor,
                    colorPickerWidth: 300,
                    pickerAreaHeightPercent: 0.7,
                    enableAlpha: false,
                    labelTypes: [],
                    displayThumbColor: true,
                    paletteType: PaletteType.hsvWithHue,
                    pickerAreaBorderRadius: BorderRadius.circular(16),
                  ),
                  SizedBox(height: 8),
                  ElevatedButton(
                    onPressed: () {
                      setState(() {
                        _showBackgroundColorPicker = false;
                        _showTextColorPicker = false;
                      });
                    },
                    child: Text('تم', style: TextStyle(fontFamily: 'Tajawal')),
                  ),
                  SizedBox(height: 16),
                ],
              ),

            Text(
              'مدة العرض:',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, fontFamily: 'Tajawal'),
            ),
            SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('أيام:', style: TextStyle(fontFamily: 'Tajawal')),
                      DropdownButton<int>(
                        value: _selectedDays,
                        isExpanded: true,
                        items: List.generate(21, (index) => index)
                            .map((day) => DropdownMenuItem<int>(
                                  value: day,
                                  child: Text('$day يوم', style: TextStyle(fontFamily: 'Tajawal')),
                                ))
                            .toList(),
                        onChanged: (value) {
                          setState(() {
                            _selectedDays = value!;
                          });
                        },
                      ),
                    ],
                  ),
                ),
                SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('ساعات:', style: TextStyle(fontFamily: 'Tajawal')),
                      DropdownButton<int>(
                        value: _selectedHours,
                        isExpanded: true,
                        items: List.generate(24, (index) => index)
                            .map((hour) => DropdownMenuItem<int>(
                                  value: hour,
                                  child: Text('$hour ساعة', style: TextStyle(fontFamily: 'Tajawal')),
                                ))
                            .toList(),
                        onChanged: (value) {
                          setState(() {
                            _selectedHours = value!;
                          });
                        },
                      ),
                    ],
                  ),
                ),
                SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('دقائق:', style: TextStyle(fontFamily: 'Tajawal')),
                      DropdownButton<int>(
                        value: _selectedMinutes,
                        isExpanded: true,
                        items: List.generate(60, (index) => index)
                            .map((minute) => DropdownMenuItem<int>(
                                  value: minute,
                                  child: Text('$minute دقيقة', style: TextStyle(fontFamily: 'Tajawal')),
                                ))
                            .toList(),
                        onChanged: (value) {
                          setState(() {
                            _selectedMinutes = value!;
                          });
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
            SizedBox(height: 30),
            Center(
              child: ElevatedButton(
                onPressed: _saveNotification,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue[700],
                  padding: EdgeInsets.symmetric(horizontal: 40, vertical: 15),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: Text(
                  'حفظ الإشعار',
                  style: TextStyle(fontSize: 18, fontFamily: 'Tajawal', color: Colors.white),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHistorySection() {
    return StreamBuilder<QuerySnapshot>(
      stream: _firestore.collection('notficitions').orderBy('createdAt', descending: true).snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text('حدث خطأ: ${snapshot.error}'));
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return Center(child: CircularProgressIndicator());
        }

        if (snapshot.data!.docs.isEmpty) {
          return Center(
            child: Text(
              'لا توجد إشعارات سابقة',
              style: TextStyle(fontSize: 18, fontFamily: 'Tajawal'),
            ),
          );
        }

        return ListView.builder(
          padding: EdgeInsets.all(16),
          itemCount: snapshot.data!.docs.length,
          itemBuilder: (context, index) {
            var doc = snapshot.data!.docs[index];
            var data = doc.data() as Map<String, dynamic>;
            
            Color bgColor = Color(int.parse(data['backgroundColor'], radix: 16));
            Color textColor = Color(int.parse(data['textColor'], radix: 16));
            DateTime createdAt = (data['createdAt'] as Timestamp).toDate();
            String formattedDate = DateFormat('yyyy-MM-dd – HH:mm').format(createdAt);
            
            return Card(
              margin: EdgeInsets.only(bottom: 16),
              color: bgColor,
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            data['message'],
                            style: TextStyle(
                              color: textColor,
                              fontSize: 16,
                              fontFamily: 'Tajawal',
                            ),
                          ),
                        ),
                        IconButton(
                          icon: Icon(Icons.delete, color: textColor),
                          onPressed: () => _deleteNotification(doc.id),
                        ),
                      ],
                    ),
                    SizedBox(height: 8),
                    Text(
                      'أنشئ في: $formattedDate',
                      style: TextStyle(
                        color: textColor.withOpacity(0.8),
                        fontSize: 12,
                        fontFamily: 'Tajawal',
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'المدة: ${data['duration']['days']} يوم, ${data['duration']['hours']} ساعة, ${data['duration']['minutes']} دقيقة',
                      style: TextStyle(
                        color: textColor.withOpacity(0.8),
                        fontSize: 12,
                        fontFamily: 'Tajawal',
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
  }

  Color _getContrastColor(Color color) {
    double luminance = (0.299 * color.red + 0.587 * color.green + 0.114 * color.blue) / 255;
    return luminance > 0.5 ? Colors.black : Colors.white;
  }
}