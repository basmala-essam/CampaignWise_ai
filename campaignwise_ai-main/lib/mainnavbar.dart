 
import 'package:campaignwise_ai/feature/customer_screen/presentation/screens/customer_screen.dart';
import 'package:campaignwise_ai/feature/insights/presentation/screens/insights_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:campaignwise_ai/feature/upload/presentation/cubit/upload_cubit.dart';
import 'package:campaignwise_ai/feature/upload/presentation/screens/uploadscreen.dart';
import 'package:campaignwise_ai/feature/result/presentation/screens/result_screen.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key, this.index = 0});

  final int index;

  static _MainScreenState? of(BuildContext context) {
    return context.findAncestorStateOfType<_MainScreenState>();
  }

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  late int currentIndex;

  Map<String, dynamic>? selectedCustomer;

  @override
  void initState() {
    super.initState();
    currentIndex = widget.index.clamp(0, 3);
  }

  void changeTab(int index) {
    setState(() {
      currentIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => UploadCubit(),
      child: Builder(
        builder: (context) {
          void openCustomer(dynamic customer) {
            final prediction =
                Map<String, dynamic>.from(customer as Map);

            final originalData = context
                .read<UploadCubit>()
                .getCustomerById(prediction['customer_id']);

            setState(() {
              selectedCustomer = {
                ...?originalData,
                ...prediction,
              };

              currentIndex = 2;
            });
          }

          return Scaffold(
            bottomNavigationBar: BottomNavigationBar(
              type: BottomNavigationBarType.fixed,
              currentIndex: currentIndex,
              onTap: changeTab,
              items: const [
                BottomNavigationBarItem(
                  icon: Icon(Icons.upload_file_outlined),
                  activeIcon: Icon(Icons.upload_file),
                  label: 'Upload',
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.bar_chart_outlined),
                  activeIcon: Icon(Icons.bar_chart),
                  label: 'Results',
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.person_outline),
                  activeIcon: Icon(Icons.person),
                  label: 'Customer',
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.insights_outlined),
                  activeIcon: Icon(Icons.insights),
                  label: 'Insights',
                ),
              ],
            ),
            body: IndexedStack(
              index: currentIndex,
              children: [
                const Uploadscreen(),
                ResultScreen(
                  onCustomerSelected: openCustomer,
                ),
                CustomerScreen(
                  customer: selectedCustomer,
                  onBackToResults: () => changeTab(1),
                ),
                const InsightsScreen(),
              ],
            ),
          );
        },
      ),
    );
  }
}
