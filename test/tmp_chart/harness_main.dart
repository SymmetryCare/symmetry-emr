import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_chart_tabs/patient_chart_screen.dart';

void main() => runApp(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(fontFamily: GoogleFonts.firaSans().fontFamily),
      home: const Scaffold(
        backgroundColor: Colors.white,
        body: SingleChildScrollView(child: Column(children: [
          SizedBox(height: 40),
          PatientChartScreen(),
        ])),
      ),
    ));
