import 'package:flutter/material.dart';

import 'package:symmetry_emr/app/resources/color.dart';
import 'package:symmetry_emr/app/resources/font_manager.dart';
import 'package:symmetry_emr/app/resources/value_manager.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/popup_const_emr.dart';

class VisitTypeItem {
  final int srNo;
  final String visitType;
  final String quantity;

  const VisitTypeItem({
    required this.srNo,
    required this.visitType,
    required this.quantity,
  });
}

class TypesOfVisitPopupClinical extends StatelessWidget {
  const TypesOfVisitPopupClinical({super.key});

  static const List<VisitTypeItem> _items = [
    VisitTypeItem(srNo: 1, visitType: 'RN SOC', quantity: '12/25'),
    VisitTypeItem(srNo: 2, visitType: 'PT SOC', quantity: '08/25'),
    VisitTypeItem(srNo: 3, visitType: 'OT SOC', quantity: '11/25'),
    VisitTypeItem(srNo: 4, visitType: 'OT SOC', quantity: '08/25'),
    VisitTypeItem(srNo: 5, visitType: 'RN SOC', quantity: '22/25'),
  ];

  @override
  Widget build(BuildContext context) {
    return DialogueTemplateNoButtons(
      width: AppSize.s400,
      height: AppSize.s350,
      title: 'Types of Visit',
      body: [
        ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: _items.length,
          separatorBuilder: (_, __) => Divider(
            height: 1,
            thickness: 1,
            color: ColorManager.faintGrey,
          ),
          itemBuilder: (context, index) =>
              _VisitTypeRow(item: _items[index]),
        ),
      ],
    );
  }
}

class _VisitTypeRow extends StatelessWidget {
  final VisitTypeItem item;
  const _VisitTypeRow({required this.item});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(
          left: AppPadding.p1,right: AppPadding.p1, top: AppPadding.p10,bottom: AppPadding.p10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Sr. No.
          Expanded(
            flex: 2,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Sr. No.',
                  style: TextStyle(
                    fontSize: FontSize.s12,
                    fontWeight: FontWeight.w700,
                    color: ColorManager.mediumgrey,
                  ),
                ),
                const SizedBox(height: AppSize.s2),
                Text(
                  item.srNo.toString().padLeft(2, '0'),
                  style: TextStyle(
                    fontSize: FontSize.s12,
                    fontWeight: FontWeight.w600,
                    color: ColorManager.grey,
                  ),
                ),
              ],
            ),
          ),

          // Visit Type
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Visit Type:',
                  style: TextStyle(
                    fontSize: FontSize.s12,
                    fontWeight: FontWeight.w700,
                    color: ColorManager.mediumgrey,
                  ),
                ),
                const SizedBox(height: AppSize.s2),
                Text(
                  item.visitType,
                  style: TextStyle(
                    fontSize: FontSize.s12,
                    fontWeight: FontWeight.w600,
                    color: ColorManager.grey,
                  ),
                ),
              ],
            ),
          ),

          // Quantity
          Expanded(
            flex: 1,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Quantity:',
                  style: TextStyle(
                    fontSize: FontSize.s12,
                    fontWeight: FontWeight.w700,
                    color: ColorManager.mediumgrey,
                  ),
                ),
                const SizedBox(height: AppSize.s2),
                Text(
                  item.quantity,
                  style: TextStyle(
                    fontSize: FontSize.s12,
                    fontWeight: FontWeight.w600,
                    color: ColorManager.grey,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
