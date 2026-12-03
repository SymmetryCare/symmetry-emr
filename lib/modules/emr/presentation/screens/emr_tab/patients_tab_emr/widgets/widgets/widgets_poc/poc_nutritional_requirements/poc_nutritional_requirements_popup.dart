import 'package:flutter/material.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/widgets_poc/poc_manage_dialog.dart';

/// Plan of Care → Nutritional Requirements "+" dialog.
class PocNutritionalRequirementsPopup extends StatelessWidget {
  const PocNutritionalRequirementsPopup({super.key});

  @override
  Widget build(BuildContext context) {
    // TODO(backend): load the options and the patient's selection.
    return PocManageDialog(
      title: 'Manage Nutritional Requirements',
      categories: [
        PocManageCategory(
          name: 'Diet/Hydration',
          options: const [
            '__ Calorie ADA',
            'Diabetic Diet',
            'Diet as Tolerated',
            'Gluten Free',
            '____ Gram Sodium',
            'High Carbohydrate',
            'High Protein',
            'High Sodium',
            'Low Sodium',
            'Mechanical Soft',
            'No concentrated sweets',
            'NPO',
            'Increase fluids to __ per day',
            'Low Carbohydrate',
            'Low Fat',
            'Low Protein',
            'Nutritional Supplement',
            'Pureed Diet',
            'Restrict fluids to ____ per day',
            'Sip/Ice chips only',
          ],
          selected: const {'Diet as Tolerated', 'High Carbohydrate', 'High Protein', 'Increase fluids to __ per day', 'Nutritional Supplement', 'Sip/Ice chips only', '____ Gram Sodium'},
          columnBreak: 10,
        ),
        PocManageCategory(
          name: 'Enteral/Parenteral',
          options: const [
            '__ Calorie ADA',
            'Diabetic Diet',
            'Diet as Tolerated',
            'Gluten Free',
            '____ Gram Sodium',
            'High Carbohydrate',
            'High Protein',
            'High Sodium',
            'Low Sodium',
            'Mechanical Soft',
            'No concentrated sweets',
            'NPO',
            'Increase fluids to __ per day',
            'Low Carbohydrate',
            'Low Fat',
            'Low Protein',
            'Nutritional Supplement',
            'Pureed Diet',
            'Restrict fluids to ____ per day',
            'Sip/Ice chips only',
          ],
          selected: const {},
          columnBreak: 10,
        ),
        PocManageCategory(
          name: 'Pediatric Diet/Hydration',
          options: const [
            '__ Calorie ADA',
            'Diabetic Diet',
            'Diet as Tolerated',
            'Gluten Free',
            '____ Gram Sodium',
            'High Carbohydrate',
            'High Protein',
            'High Sodium',
            'Low Sodium',
            'Mechanical Soft',
            'No concentrated sweets',
            'NPO',
            'Increase fluids to __ per day',
            'Low Carbohydrate',
            'Low Fat',
            'Low Protein',
            'Nutritional Supplement',
            'Pureed Diet',
            'Restrict fluids to ____ per day',
            'Sip/Ice chips only',
          ],
          selected: const {},
          columnBreak: 10,
        ),
      ],
    );
  }
}
