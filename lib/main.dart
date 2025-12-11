import 'package:flutter/material.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:intl/intl.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'package:image_picker/image_picker.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  Future.delayed(Duration(seconds: 3), () {
    FlutterNativeSplash.remove(); // Removes splash screen after 3 seconds
  });

  runApp(RentBillApp());
}

class RentBillApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Rent Bill Generator',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        scaffoldBackgroundColor: Color(0xFF074463),
      ),
      home: RentBillScreen(),
    );
  }
}

class RentBillScreen extends StatefulWidget {
  @override
  _RentBillScreenState createState() => _RentBillScreenState();
}

class _RentBillScreenState extends State<RentBillScreen> {
  final TextEditingController lastMonthUnitController = TextEditingController();
  final TextEditingController currentMonthUnitController =
      TextEditingController();
  final TextEditingController rentController = TextEditingController();
  final TextEditingController unitRateController = TextEditingController();
  final TextEditingController meterImgController = TextEditingController();

  String billDetails = "";
  double totalAmount = 0;
  String monthRange = "";
  File? _imageFile;

  @override
  void initState() {
    super.initState();
    _generateMonthRange();
  }

  void _generateMonthRange() {
    DateTime now = DateTime.now();
    String currentMonth = DateFormat('MMMM').format(now);
    String nextMonth =
        DateFormat('MMMM').format(DateTime(now.year, now.month + 1));

    setState(() {
      monthRange = "$currentMonth - $nextMonth";
    });
  }

  void calculateBill() {
    if (lastMonthUnitController.text.isEmpty ||
        currentMonthUnitController.text.isEmpty ||
        rentController.text.isEmpty ||
        unitRateController.text.isEmpty) {
      _showError("Please fill all fields!");
      return;
    }

    try {
      double lastMonthUnit = double.parse(lastMonthUnitController.text);
      double currentMonthUnit = double.parse(currentMonthUnitController.text);
      double rent = double.parse(rentController.text);
      double unitRate = double.parse(unitRateController.text);

      if (currentMonthUnit < lastMonthUnit) {
        _showError("Current month units cannot be less than last month units!");
        return;
      }

      double unitsUsed = currentMonthUnit - lastMonthUnit;
      double electricityBill = unitsUsed * unitRate;

      // Minimum charge if no units are used
      if (unitsUsed == 0) {
        electricityBill = 50.0; // Setting a minimum charge
      }

      totalAmount = rent + electricityBill;

      setState(() {
        billDetails = "Rent Bill ($monthRange)\n\n"
            "Last Month Unit: $lastMonthUnit\n"
            "Current Month Unit: $currentMonthUnit\n"
            "Units Used: ${unitsUsed.toStringAsFixed(2)}\n"
            "Electricity Bill: Rs. ${electricityBill.toStringAsFixed(2)}\n"
            "Rent: Rs. ${rent.toStringAsFixed(2)}\n"
            "Total Amount: Rs. ${totalAmount.toStringAsFixed(2)}";
      });
    } catch (e) {
      _showError("Please enter valid numbers!");
    }
  }

  void refreshFields() {
    setState(() {
      lastMonthUnitController.clear();
      currentMonthUnitController.clear();
      rentController.clear();
      unitRateController.clear();
      meterImgController.clear();
      billDetails = "";
      totalAmount = 0;
      _generateMonthRange();
    });
  }

  Future<void> _pickImage() async {
    final ImagePicker picker = ImagePicker();
    final XFile? pickedFile =
        await picker.pickImage(source: ImageSource.gallery);

    if (pickedFile != null) {
      setState(() {
        _imageFile = File(pickedFile.path);
      });
    }
  }

  Future<void> generatePDF() async {
    final pdf = pw.Document();

    pw.Widget? meterImageWidget;
    if (_imageFile != null) {
      final imageBytes = await _imageFile!.readAsBytes();
      final meterImage = pw.MemoryImage(imageBytes);
      meterImageWidget = pw.Container(
        width: 800, // Set width
        height: 400, // Set height
        child: pw.Image(meterImage), // Display image in PDF
      );
    }

    pdf.addPage(
      pw.Page(
        build: (pw.Context context) => pw.Center(
          child: pw.Container(
            padding: pw.EdgeInsets.all(20),
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: PdfColors.black, width: 2),
              borderRadius: pw.BorderRadius.circular(10),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text("Rent Bill Receipt ($monthRange)",
                    style: pw.TextStyle(
                        fontSize: 24, fontWeight: pw.FontWeight.bold)),
                pw.Divider(),
                pw.SizedBox(height: 10),
                pw.Text(billDetails, style: pw.TextStyle(fontSize: 16)),
                pw.SizedBox(height: 10),
                pw.Divider(),
                pw.Text("Total Amount: Rs. ${totalAmount.toStringAsFixed(2)}",
                    style: pw.TextStyle(
                        fontSize: 18, fontWeight: pw.FontWeight.bold)),
                if (meterImageWidget != null) ...[
                  pw.Text("Meter Image:",
                      style: pw.TextStyle(
                          fontSize: 16, fontWeight: pw.FontWeight.bold)),
                  pw.SizedBox(height: 10),
                  meterImageWidget, // Add the image to
                ],
              ],
            ),
          ),
        ),
      ),
    );

    final directory = await getApplicationDocumentsDirectory();
    final file = File("${directory.path}/rent_bill.pdf");
    await file.writeAsBytes(await pdf.save());

    await Printing.sharePdf(bytes: await pdf.save(), filename: "rent_bill.pdf");
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        centerTitle: true, // Centers the title
        title: Text(
          'Rent Bill Generator',
          style: TextStyle(
            color: Colors.white, // White text for visibility
            fontSize: 22, // Slightly larger font for elegance
            fontWeight: FontWeight.bold, // Bold for better readability
            letterSpacing: 1.2, // Adds spacing for a premium look
            fontFamily:
                'Montserrat', // Custom font (Add to pubspec.yaml if needed)
          ),
        ),
        flexibleSpace: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFF0A5A80), // Light Blue
                Color(0xFF052A3D), // Darker Blue
              ],
            ),
          ),
        ),
        iconTheme: IconThemeData(
            color: Colors.white), // Ensures back button/icons are visible
        elevation: 6, // Slight shadow effect
        shadowColor: Colors.black.withOpacity(0.4), // Softer shadow
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
                controller: lastMonthUnitController,
                textInputAction: TextInputAction.next,
                onEditingComplete: () => FocusScope.of(context).nextFocus(),
                style: TextStyle(
                  color: Colors.white, // User-entered text color
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                ),
                decoration: InputDecoration(
                    labelText: 'Last Month Unit',
                    hintText: '1281',
                    hintStyle: TextStyle(
                      color: Colors.grey, // Change this to your preferred color
                      fontSize: 16,
                    ),
                    labelStyle: TextStyle(
                        color: Colors.lightGreen,
                        fontSize: 19,
                        fontWeight: FontWeight.bold)),
                keyboardType: TextInputType.number),
            TextField(
                controller: currentMonthUnitController,
                textInputAction: TextInputAction.next,
                onEditingComplete: () => FocusScope.of(context).nextFocus(),
                style: TextStyle(
                  color: Colors.white, // User-entered text color
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                ),
                decoration: InputDecoration(
                    labelText: 'Current Month Unit',
                    hintText: '1359',
                    hintStyle: TextStyle(
                      color: Colors.grey, // Change this to your preferred color
                      fontSize: 16,
                    ),
                    labelStyle: TextStyle(
                        color: Colors.lightGreen,
                        fontSize: 19,
                        fontWeight: FontWeight.bold)),
                keyboardType: TextInputType.number),
            TextField(
                controller: rentController,
                textInputAction: TextInputAction.next,
                onEditingComplete: () => FocusScope.of(context).nextFocus(),
                style: TextStyle(
                  color: Colors.white, // User-entered text color
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                ),
                decoration: InputDecoration(
                    labelText: 'Room Rent Amount',
                    hintText: '15000',
                    hintStyle: TextStyle(
                      color: Colors.grey, // Change this to your preferred color
                      fontSize: 16,
                    ),
                    labelStyle: TextStyle(
                        color: Colors.lightGreen,
                        fontSize: 19,
                        fontWeight: FontWeight.bold)),
                keyboardType: TextInputType.number),
            TextField(
                controller: unitRateController,
                textInputAction: TextInputAction.next,
                onEditingComplete: () => FocusScope.of(context).nextFocus(),
                style: TextStyle(
                  color: Colors.white, // User-entered text color
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                ),
                decoration: InputDecoration(
                    labelText: 'Unit Rate',
                    hintText: '10',
                    hintStyle: TextStyle(
                      color: Colors.grey, // Change this to your preferred color
                      fontSize: 16,
                    ),
                    labelStyle: TextStyle(
                        color: Colors.lightGreen,
                        fontSize: 19,
                        fontWeight: FontWeight.bold)),
                keyboardType: TextInputType.number),
            TextField(
              controller: meterImgController,
              textInputAction: TextInputAction.next,
              onEditingComplete: () => FocusScope.of(context).nextFocus(),
              style: TextStyle(
                color: Colors.white, // User-entered text color
                fontSize: 19,
                fontWeight: FontWeight.bold,
              ),
              decoration: InputDecoration(
                labelText: 'Meter Image',
                hintText: _imageFile == null
                    ? 'Tap to upload an image (optional)'
                    : 'Image Selected',
                hintStyle: TextStyle(
                  color: Colors.grey, // Hint text color
                  fontSize: 16,
                ),
                labelStyle: TextStyle(
                  color: Colors.lightGreen,
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                ),
                suffixIcon: IconButton(
                  icon: Icon(Icons.image, color: Colors.blue),
                  onPressed: _pickImage,
                ),
              ),
              keyboardType:
                  TextInputType.none, // Prevents keyboard from appearing
              readOnly: true, // Makes the field read-only
              onTap: () {
                // Call your image picker function here
                _pickImage();
              },
            ),
            SizedBox(height: 20),
            Center(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  ElevatedButton(
                      onPressed: calculateBill, child: Text('Calculate Bill')),
                  ElevatedButton(
                      onPressed: refreshFields, child: Text('Refresh')),
                ],
              ),
            ),
            SizedBox(height: 20),
            Text(billDetails,
                style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.white)),
            SizedBox(height: 20),
            if (billDetails.isNotEmpty)
              Center(
                child: ElevatedButton(
                    onPressed: generatePDF, child: Text('Download Receipt')),
              ),
          ],
        ),
      ),
    );
  }
}
