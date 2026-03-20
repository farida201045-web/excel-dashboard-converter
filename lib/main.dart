import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:permission_handler/permission_handler.dart';

void main() => runApp(const ExcelDashboardApp());

class DashboardData {
  String date;
  Map<String, String> stats;
  DashboardData({required this.date, required this.stats});
}

class AgentRow {
  String name;
  List<String> hourlyData;
  String total;
  AgentRow({required this.name, required this.hourlyData, required this.total});
}

class HourlyReportData {
  List<String> headers;
  List<AgentRow> agents;
  String grandTotal;
  HourlyReportData({required this.headers, required this.agents, required this.grandTotal});
}

class RouterStatusData {
  String date;
  Map<String, String> statusCounts;
  String total;
  RouterStatusData({required this.date, required this.statusCounts, required this.total});
}

class WelcomeFixedData {
  String date;
  Map<String, String> welcomeStats;
  Map<String, String> fixedStats;
  WelcomeFixedData({required this.date, required this.welcomeStats, required this.fixedStats});
}

class ExcelDashboardApp extends StatefulWidget {
  const ExcelDashboardApp({super.key});

  @override
  State<ExcelDashboardApp> createState() => _ExcelDashboardAppState();
}

class _ExcelDashboardAppState extends State<ExcelDashboardApp> {  int _selectedDesignIndex = 0;
  File? _selectedImage;
  bool _isProcessing = false;
  String _extractedText = "";
  
  DashboardData? _design1Data;
  HourlyReportData? _design2Data;
  RouterStatusData? _design3Data;
  WelcomeFixedData? _design4Data;

  final ImagePicker _picker = ImagePicker();
  final textRecognizer = TextRecognizer(script: TextRecognitionScript.latin);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Excel Dashboard Converter',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF0B1A33),
        appBarTheme: const AppBarTheme(backgroundColor: Color(0xFF0B1A33), elevation: 0),
      ),
      home: Scaffold(
        appBar: AppBar(
          title: const Text("📊 Excel Dashboard Converter"),
          actions: [
            IconButton(icon: const Icon(Icons.photo_library), onPressed: _pickImageFromGallery, tooltip: 'اختر صورة'),
            IconButton(icon: const Icon(Icons.camera_alt), onPressed: _takePhoto, tooltip: 'التقط صورة'),
            PopupMenuButton<int>(
              onSelected: (val) => setState(() => _selectedDesignIndex = val),
              itemBuilder: (ctx) => [
                const PopupMenuItem(value: 0, child: Text("Design 1: Operations Dashboard")),
                const PopupMenuItem(value: 1, child: Text("Design 2: Hourly Agent Report")),
                const PopupMenuItem(value: 2, child: Text("Design 3: Router Status")),
                const PopupMenuItem(value: 3, child: Text("Design 4: WC & Fixed Line")),
              ],
            ),
          ],
        ),
        body: Column(
          children: [
            if (_selectedImage != null)
              Container(
                height: 150, margin: const EdgeInsets.all(8),
                decoration: BoxDecoration(border: Border.all(color: Colors.cyanAccent, width: 2), borderRadius: BorderRadius.circular(12)),
                child: Stack(children: [
                  ClipRRect(borderRadius: BorderRadius.circular(10), child: Image.file(_selectedImage!, fit: BoxFit.cover, width: double.infinity)),
                  Positioned(top: 8, right: 8, child: IconButton(icon: const Icon(Icons.close, color: Colors.white), onPressed: () => setState(() => _selectedImage = null))),
                ]),
              ),            Padding(
              padding: const EdgeInsets.all(8.0),
              child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                ElevatedButton.icon(icon: const Icon(Icons.image), label: const Text("اختيار صورة"), onPressed: _pickImageFromGallery, style: ElevatedButton.styleFrom(backgroundColor: Colors.blueAccent, padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12))),
                ElevatedButton.icon(icon: const Icon(Icons.auto_awesome), label: const Text("معالجة"), onPressed: _selectedImage != null ? _processImage : null, style: ElevatedButton.styleFrom(backgroundColor: Colors.greenAccent, padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12))),
                ElevatedButton.icon(icon: const Icon(Icons.refresh), label: const Text("بيانات تجريبية"), onPressed: _loadMockData, style: ElevatedButton.styleFrom(backgroundColor: Colors.orange, padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12))),
              ]),
            ),
            if (_isProcessing) const Padding(padding: EdgeInsets.all(16.0), child: Column(children: [CircularProgressIndicator(color: Colors.cyanAccent), SizedBox(height: 10), Text("جاري معالجة الصورة...", style: TextStyle(color: Colors.white70))])),
            if (_extractedText.isNotEmpty) ExpansionTile(title: const Text("📝 النص المستخرج", style: TextStyle(color: Colors.cyanAccent)), children: [Container(width: double.infinity, margin: const EdgeInsets.all(8), padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: Colors.black45, borderRadius: BorderRadius.circular(8)), child: Text(_extractedText, style: const TextStyle(color: Colors.white70, fontSize: 12)))]),
            Expanded(child: Container(margin: const EdgeInsets.all(8), decoration: BoxDecoration(color: const Color(0xFF0F2444), borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.cyanAccent.withOpacity(0.3))), child: _buildActiveDesign())),
          ],
        ),
      ),
    );
  }

  Future<void> _pickImageFromGallery() async {
    var status = await Permission.photos.request();
    if (!status.isGranted) { _showSnackBar('يجب منح إذن الوصول للصور'); return; }
    final pickedFile = await _picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null) setState(() { _selectedImage = File(pickedFile.path); _extractedText = ""; });
  }

  Future<void> _takePhoto() async {
    var status = await Permission.camera.request();
    if (!status.isGranted) { _showSnackBar('يجب منح إذن الوصول للكاميرا'); return; }
    final pickedFile = await _picker.pickImage(source: ImageSource.camera);
    if (pickedFile != null) setState(() { _selectedImage = File(pickedFile.path); _extractedText = ""; });
  }

  Future<void> _processImage() async {
    if (_selectedImage == null) return;
    setState(() { _isProcessing = true; });
    try {
      final inputImage = InputImage.fromFile(_selectedImage!);
      final recognizedText = await textRecognizer.processImage(inputImage);
      String fullText = "";
      for (TextBlock block in recognizedText.blocks) {
        for (TextLine line in block.lines) { fullText += "${line.text}\n"; }
      }
      setState(() { _extractedText = fullText; _isProcessing = false; });
      _showSnackBar('تم استخراج النص بنجاح!');
    } catch (e) {
      setState(() { _isProcessing = false; });
      _showSnackBar('حدث خطأ: $e');
    }
  }

  void _loadMockData() {    setState(() {
      _design1Data = _mockDataDesign1();
      _design2Data = _mockDataDesign2();
      _design3Data = _mockDataDesign3();
      _design4Data = _mockDataDesign4();
    });
    _showSnackBar('تم تحميل البيانات التجريبية');
  }

  Widget _buildActiveDesign() {
    switch (_selectedDesignIndex) {
      case 0: return _buildDesign1(_design1Data ?? _mockDataDesign1());
      case 1: return _buildDesign2(_design2Data ?? _mockDataDesign2());
      case 2: return _buildDesign3(_design3Data ?? _mockDataDesign3());
      case 3: return _buildDesign4(_design4Data ?? _mockDataDesign4());
      default: return Container();
    }
  }

  Widget _buildDesign1(DashboardData data) {
    return SingleChildScrollView(padding: const EdgeInsets.all(16.0), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _buildHeader(data.date), const SizedBox(height: 30),
      _buildSectionTitle("WELCOME TICKETS QUE STATUS"), const SizedBox(height: 10),
      _buildStatRow("Closed Today", data.stats['Closed Today'] ?? '0'),
      _buildStatRow("Still Open", data.stats['Still Open'] ?? '0'), const SizedBox(height: 20),
      _buildSectionTitle("FIXED LINE QUE STATUS"), const SizedBox(height: 10),
      _buildStatRow("Pending", data.stats['Pending'] ?? '0'),
      _buildStatRow("Closed", data.stats['Closed'] ?? '0'), const SizedBox(height: 20),
      const Divider(color: Colors.amber, thickness: 2), const SizedBox(height: 10),
      Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
        _buildSummaryCard("OLD BACKLOG", data.stats['Old Backlog'] ?? '0'),
        _buildSummaryCard("OPEN TODAY", data.stats['Open Today'] ?? '0'),
        _buildSummaryCard("TOTAL Q", data.stats['Total Q'] ?? '0'),
      ]),
      const SizedBox(height: 20), const Divider(color: Colors.amber, thickness: 2), const SizedBox(height: 20),
      _buildYellowTable(data.stats),
    ]));
  }

  Widget _buildDesign2(HourlyReportData data) {
    return SingleChildScrollView(scrollDirection: Axis.horizontal, child: Padding(padding: const EdgeInsets.all(8.0), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [_buildHeaderCell("ROW LABELS", 150), ...data.headers.map((h) => _buildHeaderCell(h, 60)), _buildHeaderCell("GRAND TOTAL", 80)]),
      const Divider(color: Colors.orange, thickness: 2),
      ...data.agents.map((agent) => Row(children: [_buildDataCell(agent.name, 150, isName: true), ...agent.hourlyData.map((val) => _buildDataCell(val.isEmpty ? "-" : val, 60)), _buildDataCell(agent.total, 80, isTotal: true)])),
      const Divider(color: Colors.orange, thickness: 2),
      Row(children: [_buildDataCell("GRAND TOTAL", 150, isName: true), ...List.filled(data.headers.length, _buildDataCell("-", 60)), _buildDataCell(data.grandTotal, 80, isTotal: true)]),
    ])));
  }

  Widget _buildDesign3(RouterStatusData data) {    return SingleChildScrollView(padding: const EdgeInsets.all(16.0), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(data.date, style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold, fontStyle: FontStyle.italic)),
          const Text("Trending Upgrade Router", style: TextStyle(color: Colors.cyanAccent, fontSize: 16)),
          const Text("OPERATIONS DASHBOARD", style: TextStyle(color: Colors.grey, fontSize: 10, letterSpacing: 1.5)),
        ]),
        Container(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8), decoration: BoxDecoration(border: Border.all(color: Colors.cyanAccent.withOpacity(0.5)), borderRadius: BorderRadius.circular(20)), child: const Text("3/19/26", style: TextStyle(color: Colors.white, fontSize: 14))),
      ]),
      const SizedBox(height: 30),
      Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: const Color(0xFF152F55), borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.blueAccent.withOpacity(0.3))),
        child: const Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text("UPGRADE ROUTER STATUS", style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
          Row(children: [Text("Count", style: TextStyle(color: Colors.white70)), SizedBox(width: 10), Text("😊", style: TextStyle(fontSize: 20))]),
        ])),
      const SizedBox(height: 15),
      _buildRouterStatusRow("Upgrade Done", data.statusCounts['Upgrade Done'] ?? '0'),
      _buildRouterStatusRow("Away From Router", data.statusCounts['Away From Router'] ?? '0'),
      _buildRouterStatusRow("Not E& Router", data.statusCounts['Not E& Router'] ?? '0'),
      _buildRouterStatusRow("Router Not Delivered", data.statusCounts['Router Not Delivered'] ?? '0'),
      _buildRouterStatusRow("Router Not Support", data.statusCounts['Router Not Support'] ?? '0'),
      const SizedBox(height: 15),
      Row(children: [
        Expanded(child: Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: const Color(0xFF152F55), borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.blueAccent.withOpacity(0.3))), child: const Text("TOTAL", textAlign: TextAlign.center, style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)))),
        const SizedBox(width: 10),
        Expanded(child: Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: Colors.grey.shade700, borderRadius: BorderRadius.circular(12)), child: Text(data.total, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)))),
      ]),
    ]));
  }

  Widget _buildDesign4(WelcomeFixedData data) {
    return SingleChildScrollView(padding: const EdgeInsets.all(16.0), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text("WC & Fixed Line Status", style: TextStyle(color: Colors.cyanAccent, fontSize: 22, fontWeight: FontWeight.bold)),
          Text("OPERATIONS DASHBOARD", style: TextStyle(color: Colors.grey, fontSize: 10, letterSpacing: 1.5)),
        ]),
        Container(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8), decoration: BoxDecoration(border: Border.all(color: Colors.cyanAccent.withOpacity(0.5)), borderRadius: BorderRadius.circular(20)), child: Text(data.date, style: const TextStyle(color: Colors.white, fontSize: 14))),
      ]),
      const SizedBox(height: 30),
      _buildSectionPill("WELCOME CHANNEL"), const SizedBox(height: 15),
      _buildDesign4Row("WC Opened Today", data.welcomeStats['WC Opened Today'] ?? '-'),
      _buildDesign4Row("Last WC Opened @", data.welcomeStats['Last WC Opened @'] ?? '-'),
      _buildDesign4Row("Reserve On NTS", data.welcomeStats['Reserve On NTS'] ?? '-'),
      _buildDesign4Row("Auto Acceptances", data.welcomeStats['Auto Acceptances'] ?? '-'),
      _buildDesign4Row("Welcome Closed VIA Calls", data.welcomeStats['Welcome Closed VIA Calls'] ?? '-'),
      _buildDesign4Row("Welcome Closed VIA SMS", data.welcomeStats['Welcome Closed VIA SMS'] ?? '-'),
      _buildDesign4Row("Total Welcome Closed", data.welcomeStats['Total Welcome Closed'] ?? '-'),
      _buildDesign4Row("Still Open", data.welcomeStats['Still Open'] ?? '-'),
      const SizedBox(height: 30),      _buildSectionPill("FIXED LINE"), const SizedBox(height: 15),
      _buildDesign4Row("Fixed Line Q", data.fixedStats['Fixed Line Q'] ?? '-'),
      _buildDesign4Row("Fixed Line Closed", data.fixedStats['Fixed Line Closed'] ?? '-'),
    ]));
  }

  Widget _buildHeader(String date) {
    return Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text("OPT Team Overall Day", style: TextStyle(color: Colors.cyanAccent, fontSize: 22, fontWeight: FontWeight.bold)),
        Text("OPERATIONS DASHBOARD", style: TextStyle(color: Colors.grey, fontSize: 10, letterSpacing: 1.5)),
      ]),
      Container(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8), decoration: BoxDecoration(border: Border.all(color: Colors.cyanAccent.withOpacity(0.5)), borderRadius: BorderRadius.circular(20)), child: Text(date, style: const TextStyle(color: Colors.white, fontSize: 16))),
    ]);
  }

  Widget _buildSectionTitle(String title) {
    return Center(child: Container(padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8), decoration: BoxDecoration(border: Border.all(color: Colors.greenAccent.withOpacity(0.5)), borderRadius: BorderRadius.circular(20)), child: Text(title, style: const TextStyle(color: Colors.greenAccent, fontSize: 12, letterSpacing: 1.2))));
  }

  Widget _buildSectionPill(String text) {
    return Center(child: Container(padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8), decoration: BoxDecoration(border: Border.all(color: Colors.cyanAccent.withOpacity(0.5)), borderRadius: BorderRadius.circular(20)), child: Text(text, style: const TextStyle(color: Colors.cyanAccent, fontSize: 12, letterSpacing: 1.5))));
  }

  Widget _buildStatRow(String label, String value) {
    return Padding(padding: const EdgeInsets.only(bottom: 10), child: Row(children: [
      Expanded(child: Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: const Color(0xFF152F55), borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.blueAccent.withOpacity(0.3))), child: Text(label, style: const TextStyle(color: Colors.white70)))),
      const SizedBox(width: 10),
      Expanded(child: Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: const Color(0xFF1A3C6E), borderRadius: BorderRadius.circular(12)), child: Text(value, textAlign: TextAlign.center, style: const TextStyle(color: Colors.cyanAccent, fontSize: 20, fontWeight: FontWeight.bold)))),
    ]));
  }

  Widget _buildDesign4Row(String label, String value) {
    return Padding(padding: const EdgeInsets.only(bottom: 12), child: Row(children: [
      Expanded(flex: 3, child: Container(padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: const Color(0xFF152F55), borderRadius: BorderRadius.circular(10), border: Border.all(color: Colors.blueAccent.withOpacity(0.2))), child: Text(label, style: const TextStyle(color: Colors.white70, fontSize: 13)))),
      const SizedBox(width: 10),
      Expanded(flex: 2, child: Container(padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: const Color(0xFF1A3C6E), borderRadius: BorderRadius.circular(10)), child: Text(value, textAlign: TextAlign.center, style: const TextStyle(color: Colors.cyanAccent, fontSize: 16, fontWeight: FontWeight.bold)))),
    ]));
  }

  Widget _buildSummaryCard(String label, String value) {
    return Column(children: [
      Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6), decoration: BoxDecoration(color: const Color(0xFF152F55), borderRadius: BorderRadius.circular(8)), child: Text(label, style: const TextStyle(color: Colors.white70, fontSize: 10))),
      const SizedBox(height: 5),
      Container(width: 100, padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: const Color(0xFF1A3C6E), borderRadius: BorderRadius.circular(12)), child: Text(value, textAlign: TextAlign.center, style: const TextStyle(color: Colors.cyanAccent, fontSize: 24, fontWeight: FontWeight.bold))),
    ]);
  }

  Widget _buildYellowTable(Map<String, String> stats) {
    final tableData = ["WC Opened Today", "Last WC Opened @", "Reserve On NTS", "Welcome Closed VIA Calls", "Welcome Closed VIA SMS", "Total Welcome Closed", "Still Open"];    return Container(decoration: BoxDecoration(color: const Color(0xFFFFC107), borderRadius: BorderRadius.circular(16)), child: Column(children: tableData.map((key) {
      return Container(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12), decoration: BoxDecoration(border: Border(bottom: BorderSide(color: Colors.orange.shade800, width: 0.5))), child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text(key, style: const TextStyle(color: Colors.black87, fontWeight: FontWeight.w600)), Text(stats[key] ?? "-", style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold))]));
    }).toList()));
  }

  Widget _buildHeaderCell(String text, double width) {
    return Container(width: width, padding: const EdgeInsets.all(8), color: const Color(0xFF8B0000), child: Text(text, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)));
  }

  Widget _buildDataCell(String text, double width, {bool isName = false, bool isTotal = false}) {
    return Container(width: width, padding: const EdgeInsets.all(8), decoration: BoxDecoration(border: Border.all(color: Colors.blueGrey.shade900), color: isTotal ? const Color(0xFF1A3C6E) : Colors.transparent), child: Text(text, textAlign: isName ? TextAlign.left : TextAlign.center, style: TextStyle(color: isName ? Colors.cyanAccent : (isTotal ? Colors.cyanAccent : Colors.white70), fontSize: 12, fontWeight: isTotal ? FontWeight.bold : FontWeight.normal)));
  }

  Widget _buildRouterStatusRow(String label, String value) {
    return Padding(padding: const EdgeInsets.only(bottom: 10), child: Row(children: [
      Expanded(child: Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFFD32F2F), Color(0xFFF57C00)], begin: Alignment.centerLeft, end: Alignment.centerRight), borderRadius: BorderRadius.circular(12), boxShadow: [BoxShadow(color: Colors.red.withOpacity(0.3), blurRadius: 8, offset: const Offset(0, 4))]), child: Text(label, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600)))),
      const SizedBox(width: 10),
      Expanded(child: Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFF4FC3F7), Color(0xFF29B6F6)], begin: Alignment.centerLeft, end: Alignment.centerRight), borderRadius: BorderRadius.circular(12), boxShadow: [BoxShadow(color: Colors.blue.withOpacity(0.3), blurRadius: 8, offset: const Offset(0, 4))]), child: Text(value, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)))),
    ]));
  }

  DashboardData _mockDataDesign1() {
    return DashboardData(date: "3/19/2026", stats: {"Closed Today": "169", "Still Open": "579", "Pending": "20", "Closed": "13", "Old Backlog": "602", "Open Today": "146", "Total Q": "748", "WC Opened Today": "146", "Last WC Opened @": "11:06 PM", "Reserve On NTS": "N/A", "Welcome Closed VIA Calls": "169", "Welcome Closed VIA SMS": "0", "Total Welcome Closed": "169"});
  }

  HourlyReportData _mockDataDesign2() {
    return HourlyReportData(headers: ["9 AM", "10 AM", "11 AM", "12 PM", "1 PM", "2 PM", "3 PM", "4 PM", "5 PM", "7 PM", "9 PM", "10 PM", "11 PM"], grandTotal: "337", agents: [AgentRow(name: "RANIA.RABIE", hourlyData: ["", "", "", "1", "13", "3", "8", "9", "", "", "", "", ""], total: "34"), AgentRow(name: "YASMIN.MARZOK", hourlyData: ["1", "5", "3", "4", "3", "3", "7", "3", "4", "", "", "", ""], total: "33"), AgentRow(name: "ASMAA.MOHSEN", hourlyData: ["", "", "", "", "7", "6", "11", "9", "", "", "", "", ""], total: "33")]);
  }

  RouterStatusData _mockDataDesign3() {
    return RouterStatusData(date: "19-Mar", statusCounts: {"Upgrade Done": "59", "Away From Router": "36", "Not E& Router": "9", "Router Not Delivered": "12", "Router Not Support": "69"}, total: "185");
  }

  WelcomeFixedData _mockDataDesign4() {
    return WelcomeFixedData(date: "19 MAR 2026", welcomeStats: {"WC Opened Today": "96", "Last WC Opened @": "5:02 PM", "Reserve On NTS": "N/A", "Auto Acceptances": "ZERO", "Welcome Closed VIA Calls": "152", "Welcome Closed VIA SMS": "0", "Total Welcome Closed": "152", "Still Open": "546"}, fixedStats: {"Fixed Line Q": "28", "Fixed Line Closed": "5"});
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message), backgroundColor: Colors.cyanAccent, behavior: SnackBarBehavior.floating));
  }
                                                               }
