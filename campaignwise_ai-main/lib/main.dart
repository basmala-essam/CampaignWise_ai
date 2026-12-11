 import 'package:campaignwise_ai/feature/result/presentation/screens/result_screen.dart';
import 'package:campaignwise_ai/feature/upload/presentation/screens/uploadscreen.dart';
import 'package:campaignwise_ai/mainnavbar.dart';
import 'package:flutter/material.dart';

void main()
  {

runApp(Campaignwise());


 }

 class Campaignwise extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Campaignwise',
      
      
      home:    MainScreen(),
        
     





      
    );
  }
 }
 