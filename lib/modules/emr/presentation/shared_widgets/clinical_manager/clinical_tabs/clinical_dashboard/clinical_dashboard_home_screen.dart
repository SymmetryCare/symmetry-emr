import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/clinical_manager/clinical_tabs/clinical_dashboard/widgets/types_of_visit_popup.dart';
import 'package:symmetry_emr/app/resources/common_resources/common_theme_const.dart';
import 'package:symmetry_emr/app/resources/common_resources/emr_theme_const.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/emr_module_manager/emr_dash_manager/emr_dashboard_manager.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/emr_dash_data/reminder_model.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/legacy/widgets/custom_scrollbar.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/calender_popup_const.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_right_widget_components/order_supply_column_widgets.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_right_widget_components/widgets/widgets/add_reminder_popup.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/clinical_manager/clinical_provider/clinical_provider.dart';
import 'package:symmetry_emr/app/resources/color.dart';
import 'package:symmetry_emr/app/resources/font_manager.dart';
import 'package:symmetry_emr/app/resources/value_manager.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/widgets/constants/dropdown_const.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/qa_coordinator/qa_dashboard/widget/Qa_productive_graph.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/qa_coordinator/qa_dashboard/widget/const_info_card.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/qa_coordinator/qa_dashboard/widget/const_qa_card.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/qa_coordinator/qa_dashboard/widget/const_toDo_list_card.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/clinical_manager/constant_widgets/dashboard_const.dart';

class ClinicalDashboardHomeScreen extends StatefulWidget {
  final Function(int) onTap;
  const ClinicalDashboardHomeScreen({super.key, required this.onTap});

  @override
  State<ClinicalDashboardHomeScreen> createState() => _ClinicalDashboardHomeScreenState();
}

class _ClinicalDashboardHomeScreenState extends State<ClinicalDashboardHomeScreen> {
  final ScrollController _horizontalScrollController = ScrollController();
  List<RemiderListData> _todos = [];
  bool _isReminderLoading = false;
  bool _isLoading = true;
  final GlobalKey _datePillKey = GlobalKey();
  DateTime _selectedDate = DateTime.now();
  String _selectedPriority = 'All';

  @override
  void initState() {
    super.initState();
    _loadReminders();
  }


  @override
  void dispose() {
    _horizontalScrollController.dispose();
    super.dispose();
  }


  Future<void> _loadReminders() async {
    setState(() => _isReminderLoading = true);
    try {
      final priority = _selectedPriority == 'All' ? 'all' : _selectedPriority;
      final date = DateFormat('yyyy-MM-dd').format(_selectedDate);
      final ReminderData result = await getReminderToDoList(
        context: context,
        priority: priority,
        date: date,
      );
      if (mounted) setState(() => _todos = result.data ?? []);
    } catch (e) {
      debugPrint("Load reminders error: $e");
    } finally {
      if (mounted) setState(() => _isReminderLoading = false);
    }
  }
  @override
  Widget build(BuildContext context) {
    return  LayoutBuilder(builder: (context, constraints) {
      const double minContentWidth = 1200;
      final double contentWidth = constraints.maxWidth > minContentWidth
          ? constraints.maxWidth
          : minContentWidth;
      return CustomScrollbar(
          controller: _horizontalScrollController,
          scrollDirection: Axis.horizontal,
          child: SingleChildScrollView(
              controller: _horizontalScrollController,
              scrollDirection: Axis.horizontal,
              child: Padding(
                  padding: const EdgeInsets.only(bottom: AppPadding.p10),
                  child: SizedBox(
                      width: contentWidth,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(AppPadding.p15, AppPadding.p10, AppPadding.p15, AppPadding.p0),
                        child: Row(
                              children: [
                                Expanded(
                                  flex: 7,
                                  child: Container(
                                    color: Colors.white,
                                    child:  ScrollConfiguration(
                                      behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
                                      child: SingleChildScrollView(
                                        child: Column(
                                          children: [
                           Padding(
                                          padding: const EdgeInsets.only(left: AppPadding.p20,right: AppPadding.p20,top: AppPadding.p5),
                                          child: Row(
                                            mainAxisAlignment: MainAxisAlignment.start,
                                            children: [
                        Text(
                          'Widgets',
                          style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: FontSize.s14,
                              color: ColorManager.ToDoColor),
                        ),]),
                                        ),
                                            /// ── Stats Cards Row ──
                          Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 15, vertical: 10),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              LayoutBuilder(
                                builder: (context, constraints) {
                                  final totalSpacing = 12.0 * 3;
                                  final cardWidth = constraints.maxWidth >= 600
                                      ? (constraints.maxWidth - totalSpacing) / 4
                                      : (constraints.maxWidth - 12) / 2;
                                  return Wrap(
                                    spacing: 12,
                                    runSpacing: 10,
                                    children: [
                                      SizedBox(
                                        width: cardWidth,
                                        child: ConstClinicalCard(
                                          title: 'Clinical Productivity',
                                          count:  '-',
                                          color: ColorManager.skini,
                                          bgColor: const Color.fromRGBO(255, 168, 168, 0.14),
                                          titleColor: ColorManager.skini,
                                          onTap: () {},
                                        ),
                                      ),
                                      SizedBox(
                                        width: cardWidth,
                                        child: ConstClinicalCard(
                                          title: 'Missed Visits',
                                          count:  '-',
                                          color: ColorManager.pinkBrightCM,
                                          bgColor: const Color.fromRGBO(238, 97, 207, 0.14),
                                          titleColor: ColorManager.pinkBrightCM,
                                          onTap: () {},
                                        ),
                                      ),
                                      SizedBox(
                                        width: cardWidth,
                                        child: ConstClinicalCard(
                                          title: 'Overdue SOCs/EVALs',
                                          count:  '-',
                                          color: ColorManager.blueBrightCM,
                                          bgColor: const Color.fromRGBO(172, 168, 255, 0.14),
                                          titleColor: ColorManager.blueBrightCM,
                                          onTap: () {},
                                        ),
                                      ),
                                      SizedBox(
                                        width: cardWidth,
                                        child: ConstClinicalCard(
                                          title: 'Pending Tasks',
                                          count:  '-',
                                          color: ColorManager.yellowBright,
                                          bgColor: const Color.fromRGBO(238, 97, 207, 0.14),
                                          titleColor: ColorManager.yellowBright,
                                          onTap: () {},
                                        ),
                                      ),
                                    ],
                                  );
                                },
                              ),
                              const SizedBox(height: 8),
                            ],
                          ),
                        ),
                                            Padding(
                        padding: const EdgeInsets.fromLTRB(AppPadding.p20, AppPadding.p0, AppPadding.p20, AppPadding.p8),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // ── Left: Outstanding Documentation ───────────────────────────
                            Expanded(
                              flex: 3,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const SizedBox(height: AppSize.s10,),
                                  Text(
                                    'Outstanding Documentation:',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: FontSize.s14,
                                      color: ColorManager.mediumgrey,
                                    ),
                                  ),
                                  const SizedBox(height: AppSize.s18),

                                  // List of clinicians
                                  ..._outstandingDocs.map((doc) => _OutstandingDocRow(doc: doc)),
                                ],
                              ),
                            ),

                            const SizedBox(width: 20),

                            // ── Right: Clinician Productivity & Missed Visit ───────────────
                            Expanded(
                              flex: 5,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // Header row
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Expanded(
                                        child: Text(
                                          'Clinician Productivity & Missed Visit',
                                          style: TextStyle(
                                            fontWeight: FontWeight.w700,
                                            fontSize: FontSize.s14,
                                            color: ColorManager.mediumgrey,
                                          ),
                                        ),
                                      ),
                                      const Row(
                                        children: [
                                          SizedBox(
                                            width: AppSize.s100,
                                            child: CustomDropdown(
                                              items: ['All', 'Full Time', 'Part Time', 'Per Diem', 'Contractor'],
                                              initialValue: 'All',
                                            ),
                                          ),
                                          SizedBox(width: AppSize.s8),
                                          SizedBox(
                                            width: AppSize.s90,
                                            child: CustomDropdown(
                                              items: ['Daily', 'Weekly', 'Monthly'],
                                              initialValue: 'Daily',
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: AppSize.s8),

                                  // Table header
                                  _ProductivityTableHeader(),
                                  // Table rows
                                  ..._productivityData.map((item) => _ProductivityRow(item: item)),
                                ],
                              ),
                            ),
                          ],
                        ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                Expanded(
                                  flex: 2,
                                  child: Column(
                                    children: [
                                      Padding(
                                        padding: const EdgeInsets.fromLTRB(AppPadding.p12, AppPadding.p10, AppPadding.p12, AppPadding.p8),
                                        child: Row(
                                          children: [
                                            Text(
                        'To Do List',
                        style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: FontSize.s14,
                            color: ColorManager.ToDoColor),
                                            ),
                                            const Spacer(),
                                            InkWell(
                        splashColor: Colors.transparent,
                        hoverColor: Colors.transparent,
                        highlightColor: Colors.transparent,
                        onTap: () async {
                         await showDialog(context: context, builder: (context) => AddReminderPopup(),);
                         _loadReminders();
                        },
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(2),
                              decoration: BoxDecoration(
                                color: ColorManager.blueprime,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.add, color: Colors.white, size: 16),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'Add reminder',
                              style: TextStyle(
                                color: ColorManager.blueprime,
                                fontSize: FontSize.s12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Padding(
                                        padding: const EdgeInsets.symmetric(horizontal: 12),
                                        child: Row(
                                          children: [
                                            CustomDropdown(
                        items: const ['All', 'High', 'Medium', 'Low'],
                        initialValue: _selectedPriority,
                        onChanged: (val) {
                          if (val != null && val != _selectedPriority) {
                            setState(() => _selectedPriority = val);
                            _loadReminders();
                          }
                        },
                                            ),
                                            const Spacer(),
                                            InkWell(
                        splashColor: Colors.transparent,
                        highlightColor: Colors.transparent,
                        hoverColor: Colors.transparent,
                        key: _datePillKey,
                        onTap: () async {
                          final picked = await CalendarPickerHelper.show(
                            context: context,
                            anchorKey: _datePillKey,
                            selectedDate: _selectedDate,
                          );
                          if (picked != null) {
                            setState(() => _selectedDate = picked);
                            _loadReminders();
                          }
                        },
                        child: _filterBox(
                          CalendarPickerHelper.fmt(_selectedDate),
                          trailingIcon: Icons.calendar_today_outlined,
                          iconSize: 14,
                        ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Padding(
                                        padding: const EdgeInsets.only(right: 12),
                                        child: Divider(height: 1, color: Colors.grey.shade200),
                                      ),
                                      Expanded(
                                        child: _isReminderLoading
                                            ?  Center(child: CircularProgressIndicator(color: ColorManager.blueprime,))
                                            : _todos.isEmpty
                                            ? Center(child: Text('No reminders found!',style: AllNoDataAvailable.customTextStyle(context),))
                                            : ListView.builder(
                                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                                          itemCount: _todos.length,
                                          itemBuilder: (_, i) => TodoCard(
                                            item: _todos[i],
                                            onDeleted: () {
                        setState(() => _todos.removeAt(i));
                                            },
                                            onEdited: () {
                        _loadReminders(); // refresh after edit
                                            },
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],),
                      ),
                  ),
              ),
          ));
      });
  }
  Widget _filterBox(String label,
      {IconData? trailingIcon, double iconSize = 22}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade300),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label,
              style: TextStyle(fontSize: 11, color: ColorManager.mediumgrey)),
          if (trailingIcon != null) ...[
            const SizedBox(width: 20),
            Icon(trailingIcon, size: iconSize, color: ColorManager.mediumgrey),
          ],
        ],
      ),
    );
  }
}

// ── Data Models ───────────────────────────────────────────────────────────────
class _OutstandingDocData {
  final String name;
  final String type;
  final int pendingForms;
  const _OutstandingDocData({
    required this.name,
    required this.type,
    required this.pendingForms,
  });
}

class _ProductivityData {
  final String name;
  final String type;
  final String weeklyQuota;
  final int missedVisit;
  final int productivity;
  const _ProductivityData({
    required this.name,
    required this.type,
    required this.weeklyQuota,
    required this.missedVisit,
    required this.productivity,
  });
}

// ── Static Data ───────────────────────────────────────────────────────────────
const List<_OutstandingDocData> _outstandingDocs = [
  _OutstandingDocData(name: 'John Smith',    type: 'Part Time',  pendingForms: 8),
  _OutstandingDocData(name: 'Ross Geller',   type: 'Full Time',  pendingForms: 5),
  _OutstandingDocData(name: 'Adam Johnson',  type: 'Part Time',  pendingForms: 6),
  _OutstandingDocData(name: 'Julie Scott',   type: 'Full Time',  pendingForms: 3),
  _OutstandingDocData(name: 'Adam Johnson',  type: 'Part Time',  pendingForms: 6),
  _OutstandingDocData(name: 'Ross Geller',   type: 'Full Time',  pendingForms: 5),
  _OutstandingDocData(name: 'Julie Scott',   type: 'Full Time',  pendingForms: 3),
  _OutstandingDocData(name: 'Julie Scott',   type: 'Full Time',  pendingForms: 1),
];

const List<_ProductivityData> _productivityData = [
  _ProductivityData(name: 'John Smith',   type: 'Part Time', weeklyQuota: '10/25', missedVisit: 12, productivity: 78),
  _ProductivityData(name: 'Ross Geller',  type: 'Full Time', weeklyQuota: '08/25', missedVisit: 8,  productivity: 67),
  _ProductivityData(name: 'Julie Scott',  type: 'Full Time', weeklyQuota: '08/25', missedVisit: 8,  productivity: 67),
  _ProductivityData(name: 'Adam Johnson', type: 'Part Time', weeklyQuota: '08/25', missedVisit: 8,  productivity: 67),
  _ProductivityData(name: 'Julie Scott',  type: 'Full Time', weeklyQuota: '08/25', missedVisit: 8,  productivity: 67),
  _ProductivityData(name: 'Adam Johnson', type: 'Part Time', weeklyQuota: '08/25', missedVisit: 8,  productivity: 67),
  _ProductivityData(name: 'Julie Scott',  type: 'Full Time', weeklyQuota: '08/25', missedVisit: 8,  productivity: 67),
];

// ── Outstanding Doc Row ───────────────────────────────────────────────────────
class _OutstandingDocRow extends StatefulWidget {
  final _OutstandingDocData doc;
  const _OutstandingDocRow({required this.doc});

  @override
  State<_OutstandingDocRow> createState() => _OutstandingDocRowState();
}

class _OutstandingDocRowState extends State<_OutstandingDocRow> {
  final LayerLink _layerLink = LayerLink();
  OverlayEntry? _overlayEntry;

  void _showPopup() {
    if (_overlayEntry != null) return;
    final renderBox = context.findRenderObject() as RenderBox;
    final size = renderBox.size;
    final offset = renderBox.localToGlobal(Offset.zero);

    _overlayEntry = OverlayEntry(
      builder: (_) => Positioned(
        left: offset.dx + size.width - 390,
        top: offset.dy + size.height + 0,
        child: Material(
          elevation: 6,
          borderRadius: BorderRadius.circular(AppSize.s8),
          child: Container(
            width: 420,
            padding: const EdgeInsets.symmetric(
                horizontal: AppPadding.p8, vertical: AppPadding.p10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(AppSize.s8),
              border: Border.all(color: const Color(0xFFEEEEEE)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _PopupCategory(label: 'Goals:', count: 4, color: ColorManager.red),
                const SizedBox(width: AppSize.s12),
                const SizedBox(width: AppSize.s12),
                _PopupCategory(label: 'Evaluation/Reassessments:', count: 1, color: ColorManager.red),
                const SizedBox(width: AppSize.s12),
                const SizedBox(width: AppSize.s12),
                _PopupCategory(label: 'Regular Visit:', count: 2, color: ColorManager.red),
                const SizedBox(width: AppSize.s12),
                const SizedBox(width: AppSize.s12),
                _PopupCategory(label: 'Other:', count: 5, color: ColorManager.red),
              ],
            ),
          ),
        ),
      ),
    );
    Overlay.of(context).insert(_overlayEntry!);
  }

  void _hidePopup() {
    _overlayEntry?.remove();
    _overlayEntry = null;
  }

  @override
  void dispose() {
    _hidePopup();
    super.dispose();
  }


  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        InkWell(
          radius: 0,
          onTap: () => context.read<ClinicalCoordinatorProvider>().openOutstandingDoc(),
          hoverColor: Colors.transparent,
          splashColor: Colors.transparent,
          highlightColor: Colors.transparent,
          child: Padding(
          padding: const EdgeInsets.only(top: AppPadding.p6, left: AppPadding.p20, right: AppPadding.p10),
          child: Row(
            children: [
              ClinicalAvatarWithBadge(
                name: _initials(widget.doc.name),
                badgeText:  _firstInitial(widget.doc.name),
                circleImage: 'images/profile.png',
              ),

              const SizedBox(width: AppSize.s10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.doc.name,
                      style: TextStyle(
                        fontSize: FontSize.s12,
                        fontWeight: FontWeight.w600,
                        color: ColorManager.darkgrey,
                      ),
                    ),
                    const SizedBox(height: 8,),
                    Text(
                      widget.doc.type,
                      style: TextStyle(
                        fontSize: FontSize.s11,
                        color: ColorManager.grey,
                      ),
                    ),
                  ],
                ),
              ),
              MouseRegion(
                onEnter: (_) => _showPopup(),
                onExit: (_) => _hidePopup(),
                child: CompositedTransformTarget(
                  link: _layerLink,
                  child: RichText(
                    text: TextSpan(
                      children: [
                        TextSpan(
                          text: 'Pending Forms : ',
                          style: TextStyle(
                            fontSize: FontSize.s11,
                            color: ColorManager.grey,
                          ),
                        ),
                        TextSpan(
                          text: widget.doc.pendingForms.toString().padLeft(2, '0'),
                          style: TextStyle(
                            fontSize: FontSize.s11,
                            fontWeight: FontWeight.w700,
                            color: ColorManager.red,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 20,),
            ],
          ),
        ),
        ),
        const Divider()
      ],
    );
  }

  String _initials(String name) {
    final parts = name.trim().split(' ');
    if (parts.length >= 2) return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    return name.isNotEmpty ? name[0].toUpperCase() : '?';
  }

  String _firstInitial(String name) {
    return name.isNotEmpty ? name[0].toUpperCase() : '?';
  }
}
// ── Productivity Table Header ─────────────────────────────────────────────────
class _ProductivityTableHeader extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppPadding.p8),
      child: Container(
        color: ColorManager.SMFBlue,
        padding: const EdgeInsets.symmetric(vertical: AppPadding.p8, horizontal: AppPadding.p10),
        child: const Row(
          children: [
            SizedBox(width: 22),
            Expanded(
              flex: 3,
              child: _HeaderCell(label: 'Clinician'),
            ),
            Expanded(
              flex: 2,
              child: _HeaderCell(label: 'Weekly Quota',),
            ),
            Expanded(
              flex: 2,
              child: _HeaderCell(label: 'Missed Visit', paddingLeft: 5),
            ),
            SizedBox(
              width: AppSize.s100,
              child: CustomDropdownNoBorders(
                items: ['Productivity', 'Fraction'],
                initialValue: 'Productivity',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeaderCell extends StatelessWidget {
  final String label;
  final Icon? iconAlt;
  final double? paddingLeft;
  final double? paddingRight;
  const _HeaderCell({required this.label, this.paddingLeft, this.paddingRight, this.iconAlt});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(left: paddingLeft ?? 0, right: paddingRight ?? 0),
      child: Row(
        children: [
          Text(
            label,
            style: EMRListViewHead.customTextStyle(context)
          ),
          const SizedBox(width: AppSize.s4),
         iconAlt ??  Icon( Icons.swap_vert, size: AppSize.s14, color: ColorManager.grey),
        ],
      ),
    );
  }
}

// ── Productivity Row ──────────────────────────────────────────────────────────
class _ProductivityRow extends StatelessWidget {
  final _ProductivityData item;
  const _ProductivityRow({required this.item});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: AppPadding.p8,horizontal:  AppPadding.p10),
          child: Row(
            children: [
              const SizedBox(width: 15,),
              // Clinician
              Expanded(
                flex: 3,
                child: Row(
                  children: [
                    ClinicalAvatarWithBadge(
                      name: _initials(item.name),
                      badgeText: item.name.isNotEmpty ? item.name[0].toUpperCase() : '?',
                      circleImage: 'images/profile.png',
                    ),
                    const SizedBox(width: AppSize.s8),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.name,
                          style: TextStyle(
                            fontSize: FontSize.s12,
                            fontWeight: FontWeight.w600,
                            color: ColorManager.darkgrey,
                          ),
                        ),
                        const SizedBox(height: 8,),
                        Text(
                          item.type,
                          style: TextStyle(
                            fontSize: FontSize.s11,
                            color: ColorManager.grey,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // Weekly Quota
              Expanded(
                flex: 2,
                child: InkWell(
                  onTap: (){
                    showDialog(context: context, builder: (context) => const TypesOfVisitPopupClinical());
                  },
                  child: Padding(
                    padding: const EdgeInsets.only(left: 12.0),
                    child: Text(
                      item.weeklyQuota,
                      style: TextStyle(
                        fontSize: FontSize.s12,
                        color: ColorManager.darkgrey,
                      ),
                    ),
                  ),
                ),
              ),

              // Missed Visit
              Expanded(
                flex: 2,
                child: Padding(
                  padding: const EdgeInsets.only(left: 12),
                  child: Text(
                    item.missedVisit.toString().padLeft(2, '0'),
                    style: TextStyle(
                      fontSize: FontSize.s12,
                      fontWeight: FontWeight.w700,
                      color: ColorManager.red,
                    ),
                  ),
                ),
              ),

              // Productivity
              Expanded(
                flex: 1,
                child: Text(
                  '${item.productivity}%',
                  style: TextStyle(
                    fontSize: FontSize.s12,
                    fontWeight: FontWeight.w700,
                    color: ColorManager.green,
                  ),
                ),
              ),
            ],
          ),
        ),
        const Divider(height: 1, thickness: 1, color: Color(0xFFEEEEEE)),
      ],
    );
  }

  String _initials(String name) {
    final parts = name.trim().split(' ');
    if (parts.length >= 2) return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    return name.isNotEmpty ? name[0].toUpperCase() : '?';
  }
}


class _PopupCategory extends StatelessWidget {
  final String label;
  final int count;
  final Color color;
  const _PopupCategory({
    required this.label,
    required this.count,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: FontSize.s11,
            fontWeight: FontWeight.w500,
            color: ColorManager.grey,
          ),
        ),
        const SizedBox(width: AppSize.s4),
        Text(
          count.toString().padLeft(2, '0'),
          style: TextStyle(
            fontSize: FontSize.s11,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
      ],
    );
  }
}

