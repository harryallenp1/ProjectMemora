import 'package:flutter/material.dart';

import 'features/caregiving/caregiving_module.dart';
import 'features/caregiving/ui/caregiving_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final viewModel =
      await CaregivingModule.createViewModel(
    patientId: 'patient_demo_001',
  );

  // Temporary sample caregivers
  await viewModel.addCaregiver(
    'Sarah',
    'Primary caregiver',
  );

  await viewModel.addCaregiver(
    'John',
    'Family caregiver',
  );

  await viewModel.addCaregiver(
    'Anna',
    'Support worker',
  );

  final now = DateTime.now();

  // Temporary sample routine
  await viewModel.saveRoutine(
    title: 'Morning Walk',
    description: 'Assist patient with a short walk.',
    scheduledAt: DateTime(
      now.year,
      now.month,
      now.day,
      10,
      0,
    ),
    caregiverId: viewModel.caregivers.first.id,
  );

  await viewModel.saveRoutine(
    title: 'Afternoon Reading',
    description: 'Read together for 20 minutes.',
    scheduledAt: DateTime(
      now.year,
      now.month,
      now.day,
      15,
      0,
    ),
    caregiverId: viewModel.caregivers[1].id,
  );

  runApp(
    MaterialApp(
      title: 'Memora - Caregiving Demo',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        colorSchemeSeed: Colors.deepPurple,
        useMaterial3: true,
      ),
      home: CaregivingScreen(
        viewModel: viewModel,
        patientName: 'Patient A',
      ),
    ),
  );
}