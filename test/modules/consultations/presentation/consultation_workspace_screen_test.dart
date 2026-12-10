import 'package:clinic_app/modules/consultations/presentation/view/consultation_workspace_screen.dart';
import 'package:clinic_app/modules/patients/domain/entities/patient_directory_entry.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final viewport in const [(1920.0, 1080.0), (1024.0, 768.0)]) {
    testWidgets(
      'consultation workspace scrolls with ten medicines at ${viewport.$1}x${viewport.$2}',
      (tester) async {
        final size = Size(viewport.$1, viewport.$2);
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          MediaQuery(
            data: MediaQueryData(
              size: size,
              textScaler: const TextScaler.linear(1.2),
            ),
            child: ProviderScope(
              child: MaterialApp(
                home: ConsultationWorkspaceScreen(
                  patientId: 'patient-123',
                  patient: const PatientDirectoryEntry(
                    id: 'patient-123',
                    name: 'Sample Patient',
                    contactNumber: '9000000000',
                    bloodGroup: 'O+',
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pump();

        expect(find.text('Blood group: O+'), findsOneWidget);
        expect(find.text('Treatment plan'), findsNothing);
        expect(tester.takeException(), isNull);

        for (var medicineCount = 2; medicineCount <= 10; medicineCount++) {
          final addButton = find.text('Add more medicines');
          await tester.ensureVisible(addButton);
          await tester.tap(addButton);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 400));

          if (medicineCount == 2 || medicineCount == 5 || medicineCount == 10) {
            expect(find.text('Medicine $medicineCount'), findsOneWidget);
            expect(tester.takeException(), isNull);
          }
        }

        await tester.pumpWidget(const SizedBox.shrink());
      },
    );
  }
}
