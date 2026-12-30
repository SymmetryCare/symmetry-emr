import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/popup/frequency_calendar_popup.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/popup/frequency_calendar_plan.dart' show frequencyDaysValid;
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/submit_warnings_popup.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/helpers/supervisory_note_required.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/helpers/verbal_order_required.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/helpers/saved_comments.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/helpers/form_read_only.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/helpers/form_leave_guard.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/helpers/form_autosave.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/helpers/form_page_nav.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/forms/oasis_rn_start_of_care/static_widgets/question_10005002.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/not_attempted_message.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:symmetry_emr/app/resources/color.dart';
import 'package:symmetry_emr/app/services/token/token_manager.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/app_text_style.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/enums.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/responsive.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/sub_question_wrapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/services/api/managers/form_builder_manager.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/form_builder_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/helpers/order_sbar_note.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/question_wapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/services/api/managers/patient_form_manager.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/side_drawer/side_drawer_item.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/side_drawer/side_drawer_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/ui_components/overlays/local_notification_manager.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/ui_components/question_comment_panel.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/dynamic/model/question_data_model.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/dynamic/presentation/dynamic_question.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/static_question_box.dart';
import 'package:provider/provider.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_shimmer.dart';

import 'package:symmetry_emr/modules/emr/data/api/managers/emr_module_manager/emr_dash_manager/patient_visit_list_manager.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/em/company_identity/widgets/whitelabelling/success_popup.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/em/manage_hr/manage_work_schedule/work_schedule/widgets/delete_popup_const.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/sucess_failed_popup_const.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/widgets/todays_visit_popups/discharge_visit.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/widgets/todays_visit_popups/view_start_visit.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/forms/oasis_rn_start_of_care/static_screens/wound_screen.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/forms/oasis_st_start_of_care/static_screens/static_functional_assessment.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/model/patient_form_model.dart';

class OasisFormBuilder extends StatefulWidget {
  final int subFormId;
  final int formId;
  final int patientFormID;
  String formTitle;
  String templateName;
  String userRole;
  String formStatus;
  String lastFormFillByAssist;
  int visitId;
  final ValueChanged<int>? onOrderAdded;
  final ValueChanged<int>? onFormChange;

  /// Called after a successful Save: the form opens its next section.
  final VoidCallback? onGoToNextSection;

  /// The section's number of questions with an open comment changed (a
  /// comment sent, resolved or deleted): the side drawer shows it.
  final ValueChanged<int>? onCommentCountChanged;

  OasisFormBuilder({
    super.key,
    required this.subFormId,
    required this.formId,
    this.patientFormID = -1,
    this.visitId = 0,
    this.formTitle = "",
    this.templateName = "",
    this.userRole = "",
    this.formStatus = "",
    this.onOrderAdded,
    this.onFormChange,
    this.onGoToNextSection,
    this.onCommentCountChanged,
    this.lastFormFillByAssist = "Clinitian",
  });


  @override
  State<OasisFormBuilder> createState() => _OasisFormBuilderState();
}

class _OasisFormBuilderState extends State<OasisFormBuilder> {
  int columns = 2;

  List<Widget> wideWidgets = [];

  List<Widget> comprehensiveQtn = [];

  List<Widget> nonComprehensiveQtn = [];

  final _scaffoldKey = GlobalKey<ScaffoldState>();

  List<SideDrawerItem> sideDrawerItems = [];

  int initialDrawerIndex = 0;

  int? _selectedQuestionId;
  String? _selectedQuestionTitle;

  Future<int>? _formFuture;
  // A replaced FutureBuilder stops listening, but its load can still finish.
  int _formLoadGeneration = 0;
  List<Map<String, dynamic>> _pendingComments = [];
  Map<int, List<Map<String, dynamic>>> _preloadedCommentsByQuestion = {};
  Map<String, dynamic> _commentUsers = {};
  int _commentReloadToken = 0;

  /// Bumped whenever the comments change, so the questions turn red (or
  /// back) at once, without a reload.
  final ValueNotifier<int> _commentsChanged = ValueNotifier<int>(0);

  // AUTOSAVE (task 4.1)
  //
  // The section is saved as a draft 2 seconds after the user stops changing
  // it; nothing reloads, so the cursor stays. Back / another page save the
  // last edits first (FormBuilderProvider.flushPending, form_leave_guard).
  late final FormBuilderProvider _answers;
  late final FormAutosave _autosave;

  /// Set in build: the form may be changed here (not view-only, not a local
  /// form, a role that has Save).
  bool _editable = false;

  @override
  void initState() {
    super.initState();
    _answers = Provider.of<FormBuilderProvider>(context, listen: false);
    _autosave = FormAutosave(
      unsavedAnswers: () => mounted && _editable ? _answers.unsavedAnswers : null,
      save: () => _saveDraft(),
    )..start();
    _answers.flushPending = _flushAutosave;
  }

  Future<bool> _flushAutosave() => _editable ? _autosave.flush() : Future.value(false);

  /// Saves the open section's answers as a draft (no popup, no reload, the
  /// form's status unchanged). [subFormDataId] / [patientFormId]: the
  /// section being left, when another one is opening. Null once saved.
  Future<String?> _saveDraft({int? subFormDataId, int? patientFormId, bool uploadImages = true}) async {
    if (_isLocalForm) return null;
    final subFormId = subFormDataId ?? widget.subFormId;
    final formId = patientFormId ?? widget.patientFormID;
    final wrappers = List<QuestionWrapper>.of(_answers.wrapperQuestions);
    final snapshot = _answers.takeSnapshot();
    var questions = _buildQuestionsWithComments([for (final w in wrappers) w.toJson()]);
    final uploads = List<QuestionWrapper>.of(_answers.uploadTypeQuestions);
    if (uploadImages && mounted && _hasImagesToUpload(uploads)) {
      await uploadAllImages(context, uploads, deletedImageUrls: _answers.consumeDeletedImageUrlsQueue());
      if (!mounted) return null;
      // The signatures' new links; the next autosave sees them as a change.
      questions = _buildQuestionsWithComments([for (final w in wrappers) w.toJson()]);
    }
    final error = await FormBuilderManager().saveDraft(
      context,
      patientFormID: formId,
      subFormDataId: subFormId,
      questions: questions,
    );
    if (error == null) _answers.markCleanIfCurrent(snapshot);
    return error;
  }

  static bool _hasImagesToUpload(List<QuestionWrapper> uploads) => uploads.any((q) =>
      (q.question.options ?? const []).any((o) => o.image != null) ||
      q.subQuestionWrappers.any((s) => s.subQuestion.options.any((o) => o.image != null)));

  @override
  void dispose() {
    _autosave.dispose();
    // Opening a page that is not this form (e.g. the wound screen): its
    // last edits are saved, without waiting.
    if (_editable && _answers.hasUnsavedChanges) {
      _saveDraft(uploadImages: false).catchError((Object _) => null);
    }
    if (identical(_answers.flushPending, _flushAutosave)) _answers.flushPending = null;
    _commentsChanged.dispose();
    super.dispose();
  }

  /// Questions of this section with an open (unresolved) comment.
  int get _openCommentQuestions {
    final ids = <int>{
      for (final e in _preloadedCommentsByQuestion.entries)
        if (e.value.any((c) => c['resolution_status'] == false)) e.key,
      for (final c in _pendingComments)
        if (c['resolution_status'] == false) c['question_id'] as int,
    };
    return ids.length;
  }

  void _commentsUpdated() {
    _commentsChanged.value++;
    widget.onCommentCountChanged?.call(_openCommentQuestions);
  }

  /// [build] with the question's highlight, rebuilt whenever the comments
  /// change.
  Widget _live(QuestionWrapper wrapper, Widget Function(Color? highlight) build) =>
      ValueListenableBuilder<int>(
        valueListenable: _commentsChanged,
        builder: (_, __, ___) => build(_unresolvedColor(wrapper.question)),
      );

  /// Saves the whole form with its comments, as Save does. On success the
  /// sent comments become the form's own.
  Future<bool> _saveWithComments() async {
    if (_isLocalForm) return false;
    final formProvider = Provider.of<FormBuilderProvider>(context, listen: false);
    await uploadAllImages(context, formProvider.uploadTypeQuestions,
        deletedImageUrls: formProvider.consumeDeletedImageUrlsQueue());
    if (!mounted) return false;
    final saved = await FormBuilderManager().savePatientForm(
      context,
      patientFormID: widget.patientFormID,
      formData: {
        "subFormDataId": widget.subFormId,
        "data": {
          "questions": _buildQuestionsWithComments(formProvider.toJson()),
        }
      },
    );
    if (!mounted) return false;
    if (saved != true) {
      LocalNotificationManager.showErrorNotification(context, 'Not Saved!',
          subtitle: 'Please check your connection and try again.');
      return false;
    }
    if (_pendingComments.isNotEmpty) {
      final usrId = await TokenManager.getuserId();
      final userName = await TokenManager.getUserName();
      if (!mounted) return true;
      setState(() {
        _preloadedCommentsByQuestion =
            savedCommentsByQuestion(_preloadedCommentsByQuestion, _pendingComments);
        _pendingComments = [];
        _commentUsers = {
          ..._commentUsers,
          '$usrId': _commentUsers['$usrId'] ??
              {'name': userName.isEmpty ? 'You' : userName},
        };
        _commentReloadToken++;
      });
    }
    LocalNotificationManager.showSuccessNotification(context, 'Saved!',
        subtitle: 'Form has been saved successfully!');
    _commentsUpdated();
    return true;
  }

  void _reloadForm() {
    if (!mounted) return;
    setState(() {
      _formFuture = null;
      _formLoadGeneration++;
      _pendingComments = [];
      _preloadedCommentsByQuestion = {};
      _commentUsers = {};
      _commentReloadToken++;
    });
  }

  @override
  void didUpdateWidget(covariant OasisFormBuilder oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.subFormId != widget.subFormId ||
        oldWidget.patientFormID != widget.patientFormID ||
        oldWidget.formId != widget.formId) {
      // Another section opens (side menu): the one being left keeps its last
      // edits. Its answers and comments are read now, before they reset.
      if (_editable && _answers.hasUnsavedChanges) {
        _saveDraft(
          subFormDataId: oldWidget.subFormId,
          patientFormId: oldWidget.patientFormID,
          uploadImages: false,
        ).catchError((Object _) => null);
      }
      _formFuture = null;
      _formLoadGeneration++;
      _selectedQuestionId = null;
      _selectedQuestionTitle = null;
      _pendingComments = [];
      _preloadedCommentsByQuestion = {};
      _commentUsers = {};
    }
  }

  List<Map<String, dynamic>> _buildQuestionsWithComments(
      List<Map<String, dynamic>> questions) {
    final pendingByQuestion = <int, List<Map<String, dynamic>>>{};
    for (final c in _pendingComments) {
      final qId = c['question_id'] as int;
      final entry = Map<String, dynamic>.from(c)..remove('question_id');
      pendingByQuestion.putIfAbsent(qId, () => []).add(entry);
    }
    return questions.map((q) {
      final copy = Map<String, dynamic>.from(q);
      final qId = q['question_type_id'] as int?;
      if (qId == null) return copy;
      final existing = _preloadedCommentsByQuestion[qId] ?? [];
      final newComments = pendingByQuestion[qId] ?? [];
      if (existing.isNotEmpty || newComments.isNotEmpty) {
        copy['comments'] = [...existing, ...newComments];
      }
      return copy;
    }).toList();
  }

  Widget _wrapWithCommentTab(
    Widget questionWidget,
    QuestionDataModel question,
    VoidCallback onCommentTap,
  ) {
    final isSimpleText = question.answerType == AnswerType.info ||
        question.answerType == AnswerType.actionButton ||
        question.drawBox == false;

    if (isSimpleText) return questionWidget;

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: onCommentTap,
      child: questionWidget,
    );
  }

  // Resolving or deleting a comment is saved at once, like sending one.
  void _resolvePreloadedComment(int questionId, int listIndex) {
    final comments = _preloadedCommentsByQuestion[questionId];
    if (comments == null || listIndex >= comments.length) return;
    setState(() {
      comments[listIndex] = Map<String, dynamic>.from(comments[listIndex])
        ..['resolution_status'] = true;
    });
    _commentsUpdated();
    _saveWithComments();
  }

  void _deletePreloadedComment(int questionId, int listIndex) {
    final comments = _preloadedCommentsByQuestion[questionId];
    if (comments == null || listIndex >= comments.length) return;
    setState(() {
      comments.removeAt(listIndex);
    });
    _commentsUpdated();
    _saveWithComments();
  }

  /// patientFormID -1 = the form's built-in questions with no saved record
  /// behind it (e.g. the dashboard's Supervisory Visit Note). Nothing can be
  /// saved to the server for it yet, so Save/Submit/Restart skip the API.
  /// TODO(backend): give these forms a real patient form id.
  bool get _isLocalForm => widget.patientFormID == -1;

  /// The Skilled Nursing Supervisory Visit note (form 76). Its Figma has
  /// "Save and Close" and "Submit"; like every form, both show at the top and
  /// under the form.
  bool get _isSupervisoryNote => isSupervisoryForm(widget.formId);

  /// Submit (top button and the one under the form).
  Future<void> _onSubmitTap() async {
                            final outerContext = context;
                            final formProvider = Provider.of<FormBuilderProvider>(
                                outerContext, listen: false);
                            // Submit needs every question of the section answered
                            // (the Not Attempted Questions list); Save does not.
                            // Other sections are checked by the server: each must
                            // have been saved.
                            // The Supervisory Note is one question of many rows:
                            // every row but the follow-up text is required, also
                            // when it opens from the dashboard (no saved record).
                            final supervisoryMissing = _isSupervisoryNote
                                ? supervisoryNoteMissing(formProvider.wrapperQuestions)
                                : const <String>[];
                            if (_isSupervisoryNote) {
                              // Unanswered rows turn red until answered.
                              for (final q in formProvider.wrapperQuestions) {
                                q.showRequired = supervisoryMissing.isNotEmpty;
                              }
                            }
                            if (supervisoryMissing.isNotEmpty) {
                              await showNotAttemptedPopup(outerContext, supervisoryMissing);
                              return;
                            }
                            // A Physician Order needs Verbal or Non-Verbal
                            // picked. A verbal order counts as signed (task
                            // 3.2): once chosen, all its fields are needed.
                            final verbalMissing = _isLocalForm
                                ? const <String>[]
                                : verbalOrderMissing(formProvider.wrapperQuestions);
                            // The section says so in red until one is picked.
                            formProvider.getQuestionById(physicianOrderVerbalQuestionId)
                                ?.showRequired = verbalMissing.contains(verbalChoiceTitle);
                            // One list for everything missing. A set: the
                            // choice is in both.
                            final missing = <String>{
                              if (!_isSupervisoryNote &&
                                  !_isLocalForm &&
                                  widget.lastFormFillByAssist != "assistant")
                                ...formProvider.notAttempted.map(formProvider.titleOf),
                              ...verbalMissing,
                            };
                            if (missing.isNotEmpty) {
                              await showNotAttemptedPopup(outerContext, missing.toList());
                              return;
                            }
                            await showDialog(
                              context: outerContext,
                              builder: (context) =>
                                  StatefulBuilder(
                                    builder: (BuildContext context, void Function(void Function()) setState) {
                                      return
                                        DeletePopup(
                                            text: widget.lastFormFillByAssist == "assistant"?
                                            "Are you sure you want to approve this form?":
                                            "Are you sure you want to submit this form?",
                                            title: widget.lastFormFillByAssist == "assistant"?
                                            "Review Form":
                                            "Submit Form",
                                            btnText: widget.lastFormFillByAssist == "assistant" ?
                                            "Review":
                                            "Submit",
                                            onCancel: () {
                                              Navigator.pop(context);
                                            },
                                            onDelete: () async {
                                              if (_isLocalForm) {
                                                Navigator.pop(context); // confirm dialog
                                                _closeAfterSubmit();
                                                return;
                                              }
                                              // Save form data before submitting
                                              // ─── Main submit logic ───────────────────────────────────────────────────────

                                              await uploadAllImages(
                                                outerContext,
                                                formProvider.uploadTypeQuestions,
                                                deletedImageUrls: formProvider.consumeDeletedImageUrlsQueue(),
                                              );

                                              if (!outerContext.mounted) return;

                                              await FormBuilderManager().savePatientForm(
                                                outerContext,
                                                patientFormID: widget.patientFormID,
                                                formData: {
                                                  "subFormDataId": widget.subFormId,
                                                  "data": {
                                                    "questions": _buildQuestionsWithComments(formProvider.toJson()),
                                                  }
                                                },
                                              );

                                              if (!outerContext.mounted) return;

                                              final bool isAssistantReview = widget.lastFormFillByAssist == "assistant";

                                              // HHA visits and the Home Health Aide
                                              // Care Plan (7.4.4): warn, the
                                              // clinician may go back or submit.
                                              // A wrong OASIS M0080 (guide §13):
                                              // go back and fix it first.
                                              if (!isAssistantReview) {
                                                final warnings = await FormBuilderManager().getSubmitWarnings(
                                                  outerContext,
                                                  patientFormID: widget.patientFormID,
                                                );
                                                if (!outerContext.mounted) return;
                                                final goOn = await confirmSubmitWarnings(outerContext, warnings);
                                                if (!goOn) {
                                                  if (context.mounted) Navigator.pop(context); // the Submit confirm dialog
                                                  return;
                                                }
                                                if (!context.mounted) return;
                                              }

                                              final response = isAssistantReview
                                                  ? await FormBuilderManager().patchIsAssistantFormReview(
                                                context: context,
                                                visitId: widget.visitId,
                                                patientFormId: widget.patientFormID,
                                              )
                                                  : await FormBuilderManager().patchPatientForm(
                                                context,
                                                patientFormID: widget.patientFormID,
                                                formData: widget.formStatus == "needs_correction"
                                                    ? "CORRECTED"
                                                    : "SUBMITTED_BY_CLINICIAN",
                                              );

                                              if (!context.mounted) return;

                                              if (response.statusCode == 200 || response.statusCode == 201) {
                                                Navigator.pop(context); // the Submit confirm dialog
                                                if (!outerContext.mounted) return;
                                                // A note may lead to another one for this
                                                // visit: after an assistant review the
                                                // Supervisory Note, after a clinician's note
                                                // the Reassessment / Follow-Up note the server
                                                // names. Yes fills it here; anything else
                                                // closes the form.
                                                int nextFormId = 0;
                                                String nextTitle = '';
                                                String nextText = '';
                                                if (isAssistantReview) {
                                                  nextFormId = response.supervisoryNoteFormID ?? 0;
                                                  nextTitle = 'Supervisory Note';
                                                  nextText = 'Do you want to fill out the Supervisory Note for this visit?';
                                                } else if (response.nextFormName == "Reassessment") {
                                                  nextFormId = response.nextPatientFormId ?? 0;
                                                  nextTitle = 'Reassessment';
                                                  nextText = 'Would you like to complete the Reassessment Form?';
                                                } else if (response.nextFormName == "Follow Up") {
                                                  nextFormId = response.nextPatientFormId ?? 0;
                                                  nextTitle = 'Discipline Follow-Up Visit Note';
                                                  nextText = 'Do you want to fill out the Discipline Follow-Up Visit Note (PT/OT/ST) for this visit?';
                                                }
                                                bool fillNext = false;
                                                if (nextFormId != 0) {
                                                  fillNext = await showDialog<bool>(
                                                        context: outerContext,
                                                        builder: (dialogContext) => FormChangePopup(
                                                          title: nextTitle,
                                                          text: nextText,
                                                          btnText: "Yes",
                                                          onCancel: () => Navigator.pop(dialogContext, false),
                                                          onDelete: () => Navigator.pop(dialogContext, true),
                                                        ),
                                                      ) ??
                                                      false;
                                                }
                                                if (!outerContext.mounted) return;
                                                if (fillNext) {
                                                  // Open the next note in this screen.
                                                  _reloadForm();
                                                  widget.onFormChange?.call(nextFormId);
                                                  showDialog(
                                                    context: outerContext,
                                                    builder: (ctx) => const AddSuccessPopup(
                                                      message: 'Form Submitted Successfully.',
                                                    ),
                                                  );
                                                } else {
                                                  _closeAfterSubmit();
                                                }
                                              } else {
                                                // ── Error response ──
                                                // The server says why (e.g. a section not saved yet).
                                                showDialog(
                                                  context: context,
                                                  builder: (ctx) => AddErrorPopup(
                                                    message: response.message.trim().isNotEmpty
                                                        ? response.message
                                                        : 'Something went wrong!',
                                                  ),
                                                );
                                              }
                                            }
                                        );
                                    },
                                  ),
                            );
  }

  /// Save (top button and the one under the form). After a
  /// successful save the form moves on to its next section, unless
  /// [goToNext] is false (Save and Close).
  Future<void> _onSaveTap({bool goToNext = true}) async {
                                  if (_isLocalForm) {
                                    LocalNotificationManager.showSuccessNotification(
                                        context, 'Saved!',
                                        subtitle: 'Your answers stay on this screen until you submit.');
                                    return;
                                  }
                                  final formProvider =
                                      Provider.of<FormBuilderProvider>(context,
                                          listen: false);

                                  // Validate frequency selection for evaluation forms
                                  const freqQuestionIds = {310564008, 320581009, 330594009, 300547007, 100313008, 110348008, 120383008, 130416008, 470773008, 480808008, 490843008, 500876008};
                                  bool freqInvalid = false;
                                  outer:
                                  for (final wrapper in formProvider.wrapperQuestions) {
                                    if (freqQuestionIds.contains(wrapper.question.id)) {
                                      for (final sub in wrapper.subQuestionWrappers) {
                                        final val = sub.subQuestion.options.isNotEmpty
                                            ? sub.subQuestion.options.first.value
                                            : '';
                                        final dates = val.split(',').where((s) => s.trim().isNotEmpty).toList();
                                        final discipline = sub.subQuestion.options.isNotEmpty
                                            ? sub.subQuestion.options.first.label
                                            : '';
                                        if (!frequencyDaysValid(wrapper.question.id, discipline, dates.length)) {
                                          freqInvalid = true;
                                          break outer;
                                        }
                                      }
                                    }
                                  }
                                  if (freqInvalid) {
                                    await showDialog(
                                      context: context,
                                      builder: (ctx) => const AddErrorPopup(
                                        message: 'A frequency needs at least two visits. Another discipline\'s evaluation can be one visit.',
                                      ),
                                    );
                                    return;
                                  }

                                  final overlay = OverlayEntry(
                                      builder: (BuildContext context) {
                                    return Positioned.fill(
                                      child: GestureDetector(
                                        onTap: () {},
                                        child: Container(),
                                      ),
                                    );
                                  });
                                  Overlay.of(context).insert(overlay);

                                  // For Uploading Signatures If Any
                                  await uploadAllImages(context,
                                      formProvider.uploadTypeQuestions,
                                      deletedImageUrls: formProvider
                                          .consumeDeletedImageUrlsQueue());
                                  await FormBuilderManager().savePatientForm(
                                    context,
                                    patientFormID: widget.patientFormID,
                                    formData: {
                                      "subFormDataId": widget.subFormId,
                                      "data": {
                                        "questions": _buildQuestionsWithComments(formProvider.toJson()),
                                      }
                                    },
                                  ).then((result) {
                                    if (result) {
                                      // formProvider.uploadTypeQuestions.forEach(
                                      //     (questionWrapper) =>
                                      //         questionWrapper.forceNotify());
                                      LocalNotificationManager
                                          .showSuccessNotification(
                                              context, 'Saved!',
                                              subtitle:
                                                  'Form has been saved successfully!');
                                      // FIX: only reload this subform's data
                                      // when a comment was part of this save
                                      // — a normal answer-only save keeps
                                      // working exactly as before.
                                      if (_pendingComments.isNotEmpty) {
                                        _reloadForm();
                                      }
                                      // Then open the next section (the
                                      // last one stays where it is).
                                      if (goToNext) {
                                        widget.onGoToNextSection?.call();
                                      }
                                    } else {
                                      LocalNotificationManager
                                          .showErrorNotification(
                                              context, 'Not Saved!',
                                              subtitle:
                                                  'Form has not been saved. Please try again!');
                                    }
                                  });
                                  overlay.remove();
  }

  /// Supervisory Note: save, then leave the form. A local form (no record on
  /// the server yet) has nothing to save, so it only closes.
  /// TODO(backend): save the supervisory note once it has a patient form id.
  Future<void> _onSaveAndCloseTap() async {
    if (!_isLocalForm) await _onSaveTap(goToNext: false);
    if (mounted) Navigator.pop(context);
  }

  /// After a successful Submit: close the form, back to the screen it was
  /// opened from, and say it was submitted there.
  void _closeAfterSubmit() {
    final navigator = Navigator.of(context);
    navigator.pop(true);
    showDialog(
      context: navigator.context,
      builder: (ctx) => const AddSuccessPopup(
        message: 'Form Submitted Successfully.',
      ),
    );
  }

  /// Save button text and action, the same at the top and under the form.
  /// The Supervisory Note's save is "Save and Close" (its Figma).
  String get _saveLabel => _isSupervisoryNote ? "Save and Close" : "Save";
  VoidCallback get _saveAction =>
      _isSupervisoryNote ? _onSaveAndCloseTap : () => _onSaveTap();

  /// Submit button text, the same at the top and under the form. A form the
  /// assistant filled is reviewed instead.
  String get _submitLabel =>
      !_isSupervisoryNote && widget.lastFormFillByAssist == "assistant"
          ? "Review"
          : "Submit";

  /// Submit under the form too, for the roles that get Submit at the top
  /// (QA and Coder have their own top buttons; DME and Clinical Manager none).
  bool get _showBottomSubmit =>
      widget.userRole != "QA" && widget.userRole != "Coder";

  /// A filled blue pill like the other buttons in the form's top bar.
  Widget _topActionButton(String label, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
            color: ColorManager.blueprime,
            borderRadius: const BorderRadius.all(Radius.circular(20))),
        padding: EdgeInsets.symmetric(
            horizontal: Responsive.isMobile(context) ? 40 : 30,
            vertical: Responsive.isMobile(context) ? 15 : 10),
        child: Text(
          label,
          style: Theme.of(context)
              .textTheme
              .bodyMedium!
              .copyWith(color: Colors.white, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }

  /// A pill under the form: filled blue, or white with a blue border.
  Widget _bottomActionButton(String label, VoidCallback onTap,
      {bool outlined = false}) {
    return InkWell(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
            color: outlined ? ColorManager.white : ColorManager.blueprime,
            border: outlined
                ? Border.all(color: ColorManager.blueprime, width: 1)
                : null,
            borderRadius: const BorderRadius.all(Radius.circular(20))),
        padding: EdgeInsets.symmetric(
            horizontal: Responsive.isMobile(context) ? 40 : 70,
            vertical: Responsive.isMobile(context) ? 15 : 10),
        child: Text(
          label,
          style: Theme.of(context).textTheme.bodyMedium!.copyWith(
              color: outlined ? ColorManager.blueprime : Colors.white,
              fontWeight: FontWeight.bold),
        ),
      ),
    );
  }

  /// Under the form: Previous page on the left, Next page on the right,
  /// and between them the actions (Cancel, Save, Submit) for the roles and
  /// documents that may change the form.
  Widget _bottomBar() {
    final showActions = !(widget.userRole == "DME" ||
        widget.userRole == "Clinical Manager" ||
        FormReadOnly.of(context));
    final hasPages = FormPageScope.maybeOf(context)?.hasPages ?? false;
    if (!showActions && !hasPages) return const SizedBox.shrink();
    return FormPageNavRow(
      child: showActions
          ? Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: hasPages ? 30 : 50,
              runSpacing: 16,
              children: [
                // Supervisory Note (Figma): Save and Close + Submit.
                // Other forms: Cancel, Save, Submit.
                if (!_isSupervisoryNote)
                  _bottomActionButton(
                    "Cancel",
                    () async {
                      // Leaves the form: asks first, like Back.
                      if (!await confirmLeaveForm(context)) return;
                      if (mounted) Navigator.pop(context);
                    },
                    outlined: true,
                  ),
                _bottomActionButton(
                  _saveLabel,
                  _saveAction,
                  outlined: _isSupervisoryNote,
                ),
                if (_isSupervisoryNote || _showBottomSubmit)
                  _bottomActionButton(_submitLabel, _onSubmitTap),
              ],
            )
          : null,
    );
  }

  Color? _unresolvedColor(QuestionDataModel question) {
    final hasUnresolved = (_preloadedCommentsByQuestion[question.id] ?? const [])
            .any((c) => c['resolution_status'] == false) ||
        _pendingComments.any((c) =>
            c['question_id'] == question.id && c['resolution_status'] == false);
    return hasUnresolved ? Colors.red.withValues(alpha: 0.08) : null;
  }

  bool _isEmptyCardiovascularCard(QuestionDataModel question) =>
      question.id == 360608002 &&
      question.answerType == AnswerType.info &&
      (question.title?.trim().isEmpty ?? true) &&
      (question.description?.trim().isEmpty ?? true) &&
      (question.code?.trim().isEmpty ?? true) &&
      question.notice.trim().isEmpty &&
      question.flags.isEmpty &&
      (question.options?.isEmpty ?? true) &&
      question.subQuestions.isEmpty;

  @override
  Widget build(BuildContext context) {
    ScreenUtil.init(context);
    _editable = !_isLocalForm &&
        widget.userRole != "DME" &&
        widget.userRole != "Clinical Manager" &&
        !FormReadOnly.of(context);
    if (_formFuture == null) {
      final generation = _formLoadGeneration;
      _formFuture = widget.patientFormID == -1
          ? getForm2(
              context,
              formID: widget.formId,
              subFormID: widget.subFormId,
              generation: generation,
            )
          : getForm(
              context,
              patientFormID: widget.patientFormID,
              subFormId: widget.subFormId,
              generation: generation,
            );
    }
    return FormPatientScope(
      patientFormId: widget.patientFormID,
      formId: widget.formId,
      commentsOpen: _selectedQuestionId != null,
      child: Scaffold(
      key: _scaffoldKey,
      body: FutureBuilder(
          future: _formFuture,
          builder: (context, snap) {
            return EmrLoadSwitch(
              loading: snap.connectionState == ConnectionState.waiting,
              skeleton: const EmrPanelShimmer(kind: EmrSkeleton.lines, count: 10, padding: EdgeInsets.all(24)),
              builder: (context) {
            if (snap.hasData) {
              return LayoutBuilder(
                builder: (context, constraints) {
                  final previous = Padding(
                    padding: EdgeInsets.only(left: 10.w, top: 10.h),
                    child: const FormPageButton(next: false),
                  );
                  final actions =
                  widget.userRole == "DME" || widget.userRole == "Clinical Manager" ?
                      const Offstage() :
                widget.userRole == "QA" ? Padding(
                  padding: EdgeInsets.symmetric(vertical: 10.h, horizontal: 10.w),
                  child: Wrap(
                    alignment: WrapAlignment.end,
                    runSpacing: 8,
                    spacing: 20,
                    children: [
                      InkWell(
                        onTap: () async {
                          final outerContext = context;
                          final formProvider = Provider.of<FormBuilderProvider>(
                              outerContext, listen: false);
                          await showDialog(
                            context: outerContext,
                            builder: (context) =>
                                StatefulBuilder(
                                  builder: (BuildContext context, void Function(void Function()) setState) {
                                    return
                                      DeletePopup(
                                        btnText: "Confirm",
                                        text: "Are you sure you want to send this form for correction?",
                                          title: "Confirmation",
                                          onCancel: () {
                                            Navigator.pop(context);
                                          },
                                          onDelete: () async {
                                            // Save form data before sending for correction
                                            await uploadAllImages(outerContext,
                                                formProvider.uploadTypeQuestions,
                                                deletedImageUrls: formProvider
                                                    .consumeDeletedImageUrlsQueue());
                                            if (!outerContext.mounted) return;
                                            await FormBuilderManager().savePatientForm(
                                              outerContext,
                                              patientFormID: widget.patientFormID,
                                              formData: {
                                                "subFormDataId": widget.subFormId,
                                                "data": {
                                                  "questions": _buildQuestionsWithComments(
                                                      formProvider.toJson()),
                                                }
                                              },
                                            );
                                            if (!context.mounted) return;
                                            final response = await FormBuilderManager().patchPatientForm(
                                                context,
                                                patientFormID: widget.patientFormID,
                                                formData: 'SENT_FOR_CORRECTION'
                                            );
                                            if (response.statusCode == 200 || response.statusCode == 201) {
                                              Navigator.pop(context, true);
                                              showDialog(
                                                context: context,
                                                builder: (BuildContext context) {
                                                  return const AddSuccessPopup(
                                                    message: 'Form Status Updated Successfully.',
                                                  );
                                                },
                                              );
                                              // Future.delayed(const Duration(milliseconds: 600));
                                              // Navigator.pop(context);
                                              // pass true so parent can refresh
                                            } else {
                                              showDialog(
                                                context: context,
                                                builder: (BuildContext context) {
                                                  return const AddErrorPopup(
                                                    message: 'Something went wrong!',
                                                  );
                                                },
                                              );
                                            }
                                          }
                                      );
                                  },
                                ),
                          );

                        },
                        child: Container(
                          decoration: BoxDecoration(
                              color: ColorManager.blueprime,
                              borderRadius: const BorderRadius.all(
                                  Radius.circular(20))),
                          padding: EdgeInsets.symmetric(
                              horizontal: Responsive.isMobile(context)
                                  ? 40
                                  : 30,
                              vertical: Responsive.isMobile(context)
                                  ? 15
                                  : 10),
                          child: Text(
                            "Send For Correction",
                            style: Theme.of(context)
                                .textTheme
                                .bodyMedium!
                                .copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                      // const SizedBox(
                      //   width: 20,
                      // ),
                      InkWell(
                        onTap: () async {
                          await showDialog(
                            context: context,
                            builder: (context) =>
                                StatefulBuilder(
                                  builder: (BuildContext context, void Function(void Function()) setState) {
                                    return
                                      DeletePopup(
                                         text: "Are you sure you want to approve this form?",
                                          title: "Approve",
                                          btnText: "Approve",
                                          onCancel: () {
                                            Navigator.pop(context);
                                          },
                                          onDelete: () async {
                                            final response = await FormBuilderManager().patchPatientForm(
                                                context,
                                                patientFormID: widget.patientFormID,
                                                formData: 'QA_APPROVED'
                                            );
                                            if (response.statusCode == 200 || response.statusCode == 201) {
                                              Navigator.pop(context, true);
                                              showDialog(
                                                context: context,
                                                builder: (BuildContext context) {
                                                  return const AddSuccessPopup(
                                                    message: 'Form Approved Successfully.',
                                                  );
                                                },
                                              );
                                              // pass true so parent can refresh
                                            } else {
                                              showDialog(
                                                context: context,
                                                builder: (BuildContext context) {
                                                  return const AddErrorPopup(
                                                    message: 'Something went wrong!',
                                                  );
                                                },
                                              );
                                            }
                                          }
                                      );
                                  },
                                ),
                          );

                        },
                        child: Container(
                          decoration: BoxDecoration(
                              color: ColorManager.blueprime,
                              borderRadius: const BorderRadius.all(
                                  Radius.circular(20))),
                          padding: EdgeInsets.symmetric(
                              horizontal: Responsive.isMobile(context)
                                  ? 40
                                  : 30,
                              vertical: Responsive.isMobile(context)
                                  ? 15
                                  : 10),
                          child: Text(
                            "Approve",
                            style: Theme.of(context)
                                .textTheme
                                .bodyMedium!
                                .copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                    ],
                  ),
                ) : widget.userRole == "Coder" ? Padding(
                  padding: EdgeInsets.symmetric(vertical: 10.h, horizontal: 10.w),
                  child: Wrap(
                    alignment: WrapAlignment.end,
                    runSpacing: 8,
                    spacing: 20,
                    children: [
                      InkWell(
                        onTap: () async {
                          await showDialog(
                            context: context,
                            builder: (context) => const EMRUnderDevelopmentPopup(),
                          );
                        },

                        // onTap: () async {
                        //   await showDialog(
                        //     context: context,
                        //     builder: (context) =>
                        //         StatefulBuilder(
                        //           builder: (BuildContext context, void Function(void Function()) setState) {
                        //             return
                        //               ConfirmOasisFormPopup(
                        //                   text: "You're about to mark this form as F2F Needed.\nDo you want to continue?",
                        //                   title: "F2F Needed",
                        //                   btnText: "Mark & Close",
                        //                   onCancel: () {
                        //                     Navigator.pop(context);
                        //                   },
                        //                   onDelete: () async {
                        //                     final response = await FormBuilderManager().patchPatientForm(
                        //                         context,
                        //                         patientFormID: widget.patientFormID,
                        //                         formData: 'F2F_NEEDED',
                        //                         isFaceToFace: true
                        //                     );
                        //                     if (response.statusCode == 200 || response.statusCode == 201) {
                        //                       Navigator.pop(context, true);
                        //                       showDialog(
                        //                         context: context,
                        //                         builder: (BuildContext context) {
                        //                           return const AddSuccessPopup(
                        //                             message: 'F2f Added Successfully.',
                        //                           );
                        //                         },
                        //                       );
                        //                       // pass true so parent can refresh
                        //                     } else {
                        //                       showDialog(
                        //                         context: context,
                        //                         builder: (BuildContext context) {
                        //                           return const AddErrorPopup(
                        //                             message: 'Something went wrong!',
                        //                           );
                        //                         },
                        //                       );
                        //                     }
                        //                   },
                        //                 btnText2: "Mark & Stay",
                        //                 onClickBtn2: () async{
                        //                   final response = await FormBuilderManager().patchPatientForm(
                        //                       context,
                        //                       patientFormID: widget.patientFormID,
                        //                       formData: 'F2F_NEEDED',
                        //                     isFaceToFace: true
                        //                   );
                        //                   if (response.statusCode == 200 || response.statusCode == 201) {
                        //                     Navigator.pop(context, true);
                        //                     showDialog(
                        //                       context: context,
                        //                       builder: (BuildContext context) {
                        //                         return const AddSuccessPopup(
                        //                           message: 'F2F Added Successfully.',
                        //                         );
                        //                       },
                        //                     );
                        //                     // pass true so parent can refresh
                        //                   } else {
                        //                     showDialog(
                        //                       context: context,
                        //                       builder: (BuildContext context) {
                        //                         return const AddErrorPopup(
                        //                           message: 'Something went wrong!',
                        //                         );
                        //                       },
                        //                     );
                        //                   }
                        //                 },
                        //               );
                        //           },
                        //         ),
                        //   );
                        // },
                        child: Container(
                          decoration: BoxDecoration(
                              color: ColorManager.blueprime,
                              borderRadius: const BorderRadius.all(
                                  Radius.circular(20))),
                          padding: EdgeInsets.symmetric(
                              horizontal: Responsive.isMobile(context)
                                  ? 40
                                  : 30,
                              vertical: Responsive.isMobile(context)
                                  ? 15
                                  : 10),
                          child: Text(
                            "F2F Needed",
                            style: Theme.of(context)
                                .textTheme
                                .bodyMedium!
                                .copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
//TODO  this feature is coming soon
                      // InkWell(
                      //   onTap: () async {
                      //     await showDialog(
                      //       context: context,
                      //       builder: (context) =>
                      //           StatefulBuilder(
                      //             builder: (BuildContext context, void Function(void Function()) setState) {
                      //               return
                      //                 DeletePopup(
                      //                     btnText: "Confirm",
                      //                     text: "Are you sure you want to send this form for correction?",
                      //                     title: "Confirmation",
                      //                     onCancel: () {
                      //                       Navigator.pop(context);
                      //                     },
                      //                     onDelete: () async {
                      //                       final response = await FormBuilderManager().patchPatientForm(
                      //                           context,
                      //                           patientFormID: widget.patientFormID,
                      //                           formData: 'CODER_SENT_FOR_CORRECTION'
                      //                       );
                      //                       if (response.statusCode == 200 || response.statusCode == 201) {
                      //                         Navigator.pop(context, true);
                      //                         showDialog(
                      //                           context: context,
                      //                           builder: (BuildContext context) {
                      //                             return const AddSuccessPopup(
                      //                               message: 'Form Status Updated Successfully.',
                      //                             );
                      //                           },
                      //                         );
                      //                         Future.delayed(const Duration(milliseconds: 600));
                      //                         Navigator.pop(context);
                      //                         // pass true so parent can refresh
                      //                       } else {
                      //                         showDialog(
                      //                           context: context,
                      //                           builder: (BuildContext context) {
                      //                             return const AddErrorPopup(
                      //                               message: 'Something went wrong!',
                      //                             );
                      //                           },
                      //                         );
                      //                       }
                      //                     }
                      //                 );
                      //             },
                      //           ),
                      //     );
                      //   },
                      //   child: Container(
                      //     decoration: BoxDecoration(
                      //         color: ColorManager.blueprime,
                      //         borderRadius: const BorderRadius.all(
                      //             Radius.circular(20))),
                      //     padding: EdgeInsets.symmetric(
                      //         horizontal: Responsive.isMobile(context)
                      //             ? 40
                      //             : 30,
                      //         vertical: Responsive.isMobile(context)
                      //             ? 15
                      //             : 10),
                      //     child: Text(
                      //       "Send For Correction",
                      //       style: Theme.of(context)
                      //           .textTheme
                      //           .bodyMedium!
                      //           .copyWith(
                      //           color: Colors.white,
                      //           fontWeight: FontWeight.bold),
                      //     ),
                      //   ),
                      // ),
                      InkWell(
                        onTap: () async {
                          await showDialog(
                            context: context,
                            builder: (context) =>
                                StatefulBuilder(
                                  builder: (BuildContext context, void Function(void Function()) setState) {
                                    return
                                      DeletePopup(
                                          text: "Are you sure you want to approve this form?",
                                          title: "Approve",
                                          btnText: "Approve",
                                          onCancel: () {
                                            Navigator.pop(context);
                                          },
                                          onDelete: () async {
                                            final response = await FormBuilderManager().patchPatientForm(
                                                context,
                                                patientFormID: widget.patientFormID,
                                                formData: 'COMPLETED'
                                            );
                                            if (response.statusCode == 200 || response.statusCode == 201) {
                                              Navigator.pop(context, true);
                                              showDialog(
                                                context: context,
                                                builder: (BuildContext context) {
                                                  return const AddSuccessPopup(
                                                    message: 'Form Approved Successfully.',
                                                  );
                                                },
                                              );
                                              // pass true so parent can refresh
                                            } else {
                                              showDialog(
                                                context: context,
                                                builder: (BuildContext context) {
                                                  return const AddErrorPopup(
                                                    message: 'Something went wrong!',
                                                  );
                                                },
                                              );
                                            }
                                          }
                                      );
                                  },
                                ),
                          );
                        },
                        child: Container(
                          decoration: BoxDecoration(
                              color: ColorManager.blueprime,
                              borderRadius: const BorderRadius.all(
                                  Radius.circular(20))),
                          padding: EdgeInsets.symmetric(
                              horizontal: Responsive.isMobile(context)
                                  ? 40
                                  : 30,
                              vertical: Responsive.isMobile(context)
                                  ? 15
                                  : 10),
                          child: Text(
                            "Approve",
                            style: Theme.of(context)
                                .textTheme
                                .bodyMedium!
                                .copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),

                    ],
                  ),
                ): FormReadOnly.of(context) ? const FormViewOnlyBanner() : Padding(
                    padding: EdgeInsets.symmetric(vertical: 10.h, horizontal: 10.w),
                    child: Wrap(
                    alignment: WrapAlignment.end,
                    runSpacing: 8,
                      spacing: 20,
                      children: [
                        ///add order button do not delete
                        // InkWell(
                        //   onTap: () async {
                        //     await showDialog(
                        //       context: context,
                        //       builder: (context) =>
                        //           StatefulBuilder(
                        //             builder: (BuildContext context, void Function(void Function()) setState) {
                        //               return
                        //                 DeletePopup(
                        //                     text: "Are you sure you want to Add Physician order?",
                        //                     title: "Add Physician order",
                        //                     btnText: "Confirm",
                        //                     onCancel: () {
                        //                       Navigator.pop(context);
                        //                     },
                        //                     onDelete: () async {
                        //                      var responseAddOrder = await FormBuilderManager().patchAssignPhysicianOrderForm(
                        //                           context,
                        //                           patientFormID: widget.patientFormID,
                        //                       );
                        //                      if(responseAddOrder.success == true){
                        //                        final result = await getPatientFormByPatientID(
                        //                          context,
                        //                          patientFormId: widget.patientFormID,
                        //                        );
                        //                        // Reload this form's questions
                        //                        _reloadForm();
                        //
                        //                        // Notify parent (OasisFormMapper) to rebuild sidebar
                        //                        widget.onOrderAdded?.call(widget.patientFormID);
                        //                        Navigator.pop(context);
                        //                      }
                        //                     }
                        //                 );
                        //             },
                        //           ),
                        //     );
                        //   },
                        //   child: Container(
                        //     decoration: BoxDecoration(
                        //         color: ColorManager.blueprime,
                        //         borderRadius: const BorderRadius.all(
                        //             Radius.circular(20))),
                        //     padding: EdgeInsets.symmetric(
                        //         horizontal: Responsive.isMobile(context)
                        //             ? 40
                        //             : 30,
                        //         vertical: Responsive.isMobile(context)
                        //             ? 15
                        //             : 10),
                        //     child: Text(
                        //       "Add Order",
                        //       style: Theme.of(context)
                        //           .textTheme
                        //           .bodyMedium!
                        //           .copyWith(
                        //           color: Colors.white,
                        //           fontWeight: FontWeight.bold),
                        //     ),
                        //   ),
                        // ),
                        // Every form has Save and Submit at the top and
                        // under the form.
                        if (_editable) _AutosaveLine(autosave: _autosave),
                        _topActionButton(_saveLabel, _saveAction),
                        _topActionButton(_submitLabel, _onSubmitTap),
                        // const SizedBox(
                        //   width: 20,
                        // ),
                        if (!_isLocalForm)
                        InkWell(
                          onTap: () async {
                            await showDialog(
                              context: context,
                              builder: (context) =>
                                  StatefulBuilder(
                                    builder: (BuildContext context, void Function(void Function()) setState) {
                                      return
                                        DeletePopup(
                                            text: "Are you sure you want to restart this visit?\nAll data will be lost",
                                            title: "Restart Visit",
                                            btnText: "Restart",
                                            onCancel: () {
                                              Navigator.pop(context);
                                            },
                                            onDelete: () async {
                                              final response = await FormBuilderManager().patchPatientFormRestart(
                                                  context,
                                                  widget.patientFormID,
                                              );
                                              if (response.statusCode == 200 || response.statusCode == 201) {
                                                Navigator.pop(context);
                                                showDialog(
                                                  context: context,
                                                  builder: (BuildContext context) {
                                                    return const AddSuccessPopup(
                                                      message: 'Restart visit Successfully.',
                                                    );
                                                  },
                                                );
                                                // Reload this form's questions
                                                _reloadForm();

                                                // Notify parent (OasisFormMapper) to rebuild sidebar
                                                widget.onOrderAdded?.call(widget.patientFormID);
                                                // pass true so parent can refresh
                                              } else {
                                                showDialog(
                                                  context: context,
                                                  builder: (BuildContext context) {
                                                    return const AddErrorPopup(
                                                      message: 'Something went wrong!',
                                                    );
                                                  },
                                                );
                                              }
                                            }
                                        );
                                    },
                                  ),
                            );
                          },
                          child: Container(
                            decoration: BoxDecoration(
                                color: ColorManager.blueprime,
                                borderRadius: const BorderRadius.all(
                                    Radius.circular(20))),
                            padding: EdgeInsets.symmetric(
                                horizontal: Responsive.isMobile(context)
                                    ? 40
                                    : 30,
                                vertical: Responsive.isMobile(context)
                                    ? 15
                                    : 10),
                            child: Text(
                              "Restart",
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyMedium!
                                  .copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold),
                            ),
                          ),
                        ),

                      ],
                    ),
                  );
                  final compact = constraints.maxWidth <
                      (widget.userRole == "QA" ||
                              widget.userRole == "Coder"
                          ? 780
                          : 600);
                  final toolbar = compact
                      ? Column(
                          crossAxisAlignment:
                              CrossAxisAlignment.stretch,
                          children: [
                            Align(
                                alignment: Alignment.centerLeft,
                                child: previous),
                            actions
                          ],
                        )
                      : Row(children: [
                          previous,
                          Expanded(child: actions)
                        ]);
                  final heading = Padding(
                    padding: EdgeInsets.symmetric(
                        vertical: 8.h, horizontal: 10.w),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 10.h,
                      children: [
                        Text(
                          widget.templateName,
                          style: FormBuilderTextStyle.bold14style
                              .copyWith(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w700),
                        ),
                        // Skip the subtitle when it repeats the heading
                        // (e.g. Skilled Nursing Supervisory Visit).
                        if (widget.formTitle != widget.templateName)
                          Text(
                            widget.formTitle,
                            style: FormBuilderTextStyle.bold14style
                                .copyWith(fontSize: 16),
                          ),
                      ],
                    ),
                  );
                  final scrollHeader =
                      compact || constraints.maxHeight < 400;
                  final isRnLivingArrangements =
                      widget.formId == 1 && widget.subFormId == 5;
                  // Include the question gutter and card padding around M1100.
                  final livingSituationColumnWidth =
                      Question10005002.rnStartOfCareTableMinWidth + 20.w + 48;
                  final minTwoColumnWidth = isRnLivingArrangements
                      ? 2 * livingSituationColumnWidth
                      : 960.0;
                  // Leave room for the 350-pixel comment panel and its inset.
                  final minSideBySideCommentWidth = isRnLivingArrangements
                      ? livingSituationColumnWidth + 365
                      : 760.0;
                  final formList = ListView(
                    // One list (and scroll position) per section:
                    // a page opened by Previous / Next page or Save
                    // starts at its top, or where it was left.
                    // Was a ValueKey for form 23 only.
                    key: PageStorageKey<Object>((
                      'oasis-section',
                      widget.patientFormID,
                      widget.subFormId,
                    )),
                    children: [
                      if (scrollHeader) ...[toolbar, heading],
                      ...lockedForView(context, [
                        ...wideWidgets,
                        FormQuestionColumns(
                          leading: comprehensiveQtn,
                          trailing: nonComprehensiveQtn,
                          minTwoColumnWidth: minTwoColumnWidth,
                        ),
                      ]),
                      // Under the form, outside the view-only lock:
                      // Previous page / Next page work on every form.
                      _bottomBar(),
                    ],
                  );
                  final reflowComments =
                      const {47, 51, 55, 60}.contains(widget.formId);
                  final comments = _selectedQuestionId == null
                      ? null
                      : QuestionCommentPanel(
                          key: ValueKey(_selectedQuestionId),
                          reflowContent: reflowComments,
                          patientFormId: widget.patientFormID,
                          questionId: _selectedQuestionId!,
                          questionTitle: _selectedQuestionTitle ?? '',
                          initialComments: _preloadedCommentsByQuestion[
                                  _selectedQuestionId] ??
                              [],
                          commentUsers: _commentUsers,
                          reloadToken: _commentReloadToken,
                          onCommentResolved: _resolvePreloadedComment,
                          onCommentDeleted: _deletePreloadedComment,
                          onClose: () => setState(() {
                            _selectedQuestionId = null;
                            _selectedQuestionTitle = null;
                          }),
                          onCommentAdded: (qId, comment, index) async {
                            final usrId =
                                await TokenManager.getuserId();
                            if (!mounted) return;
                            setState(() {
                              _pendingComments.add({
                                'question_id': qId,
                                'comment': comment,
                                "created_at":
                                    DateTime.now().toIso8601String(),
                                "modified_at":
                                    DateTime.now().toIso8601String(),
                                "user_id": usrId,
                                "resolution_status": false,
                                "index": index,
                              });
                            });
                            _commentsUpdated();
                            if (!context.mounted || _isLocalForm)
                              return;
                            // A comment is saved as soon as it is sent,
                            // with the whole form (like Save).
                            await _saveWithComments();
                          },
                        );
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (!scrollHeader) ...[toolbar, heading],
                      Expanded(
                        child: comments == null
                            ? formList
                            : reflowComments
                                ? _responsiveCommentsLayout(
                                    formList, comments, constraints.maxWidth)
                            : constraints.maxWidth < minSideBySideCommentWidth
                                ? Column(
                                    children: [
                                      Expanded(child: formList),
                                      Expanded(
                                        child: SizedBox.expand(
                                            child: comments),
                                      ),
                                    ],
                                  )
                                : Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Expanded(child: formList),
                                      Padding(
                                        padding: const EdgeInsets.only(
                                            right: 15),
                                        child: comments,
                                      ),
                                    ],
                                  ),
                      ),
                    ],
                  );
                },
              );
            }

            if (snap.hasError) {
              return Center(child: Text("Error : ${snap.error}"));
            } else {
              return const Center(child: Text("Error"));
            }
              },
            );
          }),
    ));

  }

  Widget _responsiveCommentsLayout(Widget form, Widget comments, double width) {
    final stacked = width < 850;
    return Flex(
      direction: stacked ? Axis.vertical : Axis.horizontal,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(child: form),
        Flexible(
          flex: stacked ? 1 : 0,
          fit: FlexFit.tight,
          child: Padding(
            padding: EdgeInsets.only(right: stacked ? 0 : 15),
            child: comments,
          ),
        ),
      ],
    );
  }

  SideDrawerItem _buildSidebarItem(PatientForm form, PatientSubForm subForm) {
    //Return Static Screens Here With Their Case. [Case is Subform ID]
    switch (subForm.subFormID) {
      case 19:
      case 164:
      case 300:
      case 539:
      case 701:
      case 760:
      case 892:
      case 998:
        return SideDrawerItem(
          itemTitle: subForm.subFormName,
          widget: WoundScreen(
            subFormId: subForm.subFormID,
            formId: form.formID,
            patientFormID: subForm.patientFormID,
            formTitle: subForm.subFormName,
            templateName: form.formName,
          ),
          commentCount: subForm.commentCount
        );
      case 129:
      case 271:
      case 407:
      case 591:
      case 659:
      case 867:
      case 972:
      case 1082:
        return SideDrawerItem(
          itemTitle: subForm.subFormName,
          widget: StaticFunctionalAssessment(
            subFormId: subForm.subFormID,
            formId: form.formID,
            patientFormID: subForm.patientFormID,
            formTitle: subForm.subFormName,
            templateName: form.formName,
          ),
          commentCount: subForm.commentCount
        );
      default:
        return SideDrawerItem(
          itemTitle: subForm.subFormName,
          widget: OasisFormBuilder(
            subFormId: subForm.subFormID,
            formId: form.formID,
            patientFormID: subForm.patientFormID,
            formTitle: subForm.subFormName,
            templateName: form.formName,
            userRole: widget.userRole,
          ),
          commentCount: subForm.commentCount
        );
    }
  }

  Future<int> getForm(
    BuildContext context, {
    required int patientFormID,
    required int subFormId,
    required int generation,
  }) async {
    final result = await FormBuilderManager().getPatientFormByPatientFormID(
      context,
      patientFormId: patientFormID,
      subFormId: subFormId,
    );
    if (!mounted || generation != _formLoadGeneration) return 0;
    final List<QuestionDataModel> response = (result['questions'] as List)
        .cast<QuestionDataModel>()
        .where((q) => !(_isSupervisoryNote && isSupervisoryNotApplicableBox(q)))
        .toList();
    _commentUsers = (result['commentUsers'] as Map<String, dynamic>?) ?? {};
    final formProvider =
        Provider.of<FormBuilderProvider>(context, listen: false);
    formProvider.clear();
    comprehensiveQtn.clear();
    nonComprehensiveQtn.clear();
    wideWidgets.clear();
    formProvider.wrapperQuestions =
        response.map((q) => QuestionWrapper(question: q)).toList();
    // A Physician Order started from the recert prompt: its S-BAR request.
    applyQueuedOrderNote(formProvider, widget.patientFormID);

    _preloadedCommentsByQuestion = {
      for (final w in formProvider.wrapperQuestions)
        if (w.question.preloadedComments.isNotEmpty)
          w.question.id: w.question.preloadedComments,
    };

    for (var wrapper in formProvider.wrapperQuestions) {
      try {
        void onQuestionTap() {
          if (mounted) {
            setState(() {
              _selectedQuestionId = wrapper.question.id;
              _selectedQuestionTitle = wrapper.question.title ?? wrapper.question.code ?? '';
            });
          }
        }

        if (wrapper.question.dynamicType!) {
          if (wrapper.question.questionType == QuestionType.comprehensive) {
            comprehensiveQtn.add(_wrapWithCommentTab(
              _live(wrapper, (c) => DynamicQuestion(questionWrapper: wrapper, highlightColor: c)),
              wrapper.question,
              onQuestionTap,
            ));
          } else if (wrapper.question.questionType == QuestionType.both) {
            wideWidgets.add(_wrapWithCommentTab(
              _live(wrapper, (c) => DynamicQuestion(questionWrapper: wrapper, highlightColor: c)),
              wrapper.question,
              onQuestionTap,
            ));
          } else if (!_isEmptyCardiovascularCard(wrapper.question)) {
            nonComprehensiveQtn.add(_wrapWithCommentTab(
              _live(wrapper, (c) => DynamicQuestion(questionWrapper: wrapper, highlightColor: c)),
              wrapper.question,
              onQuestionTap,
            ));
          }
        } else {
          if (wrapper.question.questionType == QuestionType.comprehensive) {
            comprehensiveQtn.add(_wrapWithCommentTab(
              _live(wrapper, (c) => StaticQuestionBox(
                questionWrapper: wrapper,
                templetName: widget.templateName,
                highlightColor: c,
              )),
              wrapper.question,
              onQuestionTap,
            ));
          } else if (wrapper.question.questionType == QuestionType.both) {
            wideWidgets.add(_wrapWithCommentTab(
              _live(wrapper, (c) => StaticQuestionBox(
                templetName: widget.templateName,
                questionWrapper: wrapper,
                highlightColor: c,
              )),
              wrapper.question,
              onQuestionTap,
            ));
          } else {
            nonComprehensiveQtn.add(_wrapWithCommentTab(
              _live(wrapper, (c) => StaticQuestionBox(
                templetName: widget.templateName,
                questionWrapper: wrapper,
                highlightColor: c,
              )),
              wrapper.question,
              onQuestionTap,
            ));
          }
        }

        //Initializing text editing controllers when there is text field or text area
        if (wrapper.question.answerType == AnswerType.textArea ||
            wrapper.question.answerType == AnswerType.textBox) {
          for (int i = 0; i < wrapper.question.options!.length; i++) {
            wrapper.question.options![i].textEditingController =
                TextEditingController(
                    text: wrapper.question.options![i].value);
          }
        }
        //To get list of upload widgets so that we can handle image upload and delete functionality
        if (wrapper.question.answerType == AnswerType.upload ||
            wrapper.question.subQuestions.any(
              (element) => element.type == AnswerType.upload,
            )) {
          formProvider.addUploadTypeWrapper(wrapper);
        }
        formProvider.addQuestion(wrapper.question);
      } catch (e) {
        print("In conversion error");
        print(e);
      }
    }
    return 1;
  }

  Future<int> getForm2(
    BuildContext context, {
    required int formID,
    required int subFormID,
    required int generation,
  }) async {
    // List<ChartQuestionDataModel> response = await FormBuilderManager()
    //     .getPatientFormByID(context, patientId: patientId);
    List<QuestionDataModel> response =
        await FormBuilderManager().getDummyDataPatientFormByID(
      context,
      patientId: subFormID,
      formId: formID,
    );

    final loadedColumns = await FormBuilderManager()
        .getColumns(patientId: subFormID, formId: formID);
    final loadedTitle = await FormBuilderManager()
        .getFormTitle(patientId: subFormID, formId: formID);
    final loadedTemplate = await FormBuilderManager()
        .getFormTemplateName(patientId: subFormID, formId: formID);
    if (!mounted || generation != _formLoadGeneration) return 0;
    columns = loadedColumns;
    widget.formTitle = loadedTitle;
    widget.templateName = loadedTemplate;
    final formProvider =
        Provider.of<FormBuilderProvider>(context, listen: false);
    formProvider.clear();
    comprehensiveQtn.clear();
    nonComprehensiveQtn.clear();
    wideWidgets.clear();
    formProvider.wrapperQuestions =
        response.map((q) => QuestionWrapper(question: q)).toList();
    // A Physician Order started from the recert prompt: its S-BAR request.
    applyQueuedOrderNote(formProvider, widget.patientFormID);

    _preloadedCommentsByQuestion = {
      for (final w in formProvider.wrapperQuestions)
        if (w.question.preloadedComments.isNotEmpty)
          w.question.id: w.question.preloadedComments,
    };

    for (var wrapper in formProvider.wrapperQuestions) {
      try {
        void onQuestionTap() {
          if (mounted) {
            setState(() {
              _selectedQuestionId = wrapper.question.id;
              _selectedQuestionTitle = wrapper.question.title ?? wrapper.question.code ?? '';
            });
          }
        }

        if (wrapper.question.dynamicType!) {
          if (wrapper.question.questionType == QuestionType.comprehensive) {
            comprehensiveQtn.add(_wrapWithCommentTab(
              _live(wrapper, (c) => DynamicQuestion(questionWrapper: wrapper, highlightColor: c)),
              wrapper.question,
              onQuestionTap,
            ));
          } else if (wrapper.question.questionType == QuestionType.both) {
            wideWidgets.add(_wrapWithCommentTab(
              _live(wrapper, (c) => DynamicQuestion(questionWrapper: wrapper, highlightColor: c)),
              wrapper.question,
              onQuestionTap,
            ));
          } else if (!_isEmptyCardiovascularCard(wrapper.question)) {
            nonComprehensiveQtn.add(_wrapWithCommentTab(
              _live(wrapper, (c) => DynamicQuestion(questionWrapper: wrapper, highlightColor: c)),
              wrapper.question,
              onQuestionTap,
            ));
          }
        } else {
          if (wrapper.question.questionType == QuestionType.comprehensive) {
            comprehensiveQtn.add(_wrapWithCommentTab(
              _live(wrapper, (c) => StaticQuestionBox(
                templetName: widget.templateName,
                questionWrapper: wrapper,
                highlightColor: c,
              )),
              wrapper.question,
              onQuestionTap,
            ));
          } else if (wrapper.question.questionType == QuestionType.both) {
            wideWidgets.add(_wrapWithCommentTab(
              _live(wrapper, (c) => StaticQuestionBox(
                templetName: widget.templateName,
                questionWrapper: wrapper,
                highlightColor: c,
              )),
              wrapper.question,
              onQuestionTap,
            ));
          } else {
            nonComprehensiveQtn.add(_wrapWithCommentTab(
              _live(wrapper, (c) => StaticQuestionBox(
                templetName: widget.templateName,
                questionWrapper: wrapper,
                highlightColor: c,
              )),
              wrapper.question,
              onQuestionTap,
            ));
          }
        }

        //Initializing text editing controllers when there is text field or text area
        if (wrapper.question.answerType == AnswerType.textArea ||
            wrapper.question.answerType == AnswerType.textBox) {
          for (int i = 0; i < wrapper.question.options!.length; i++) {
            wrapper.question.options![i].textEditingController =
                TextEditingController(
                    text: wrapper.question.options![i].value);
          }
        }
        formProvider.addQuestion(wrapper.question);
      } catch (e) {
        print("In conversion error");
        print(e);
      }
    }
    return 1;
  }
}

Future<void> uploadAllImages(BuildContext context, List<QuestionWrapper> questions,
    {List<String> deletedImageUrls = const []}) async {
  for (var qWrapper in questions) {
    // Upload images in main question options
    await _uploadOptions(context, qWrapper.question.options);

    // Upload images inside all sub-questions (recursively)
    await Future.wait(
      qWrapper.subQuestionWrappers.map(
        (subQWrapper) => _uploadSubQuestion(context, subQWrapper),
      ),
    );
  }

  final formBuilderManager = FormBuilderManager();
  for (final url in deletedImageUrls) {
    if (url.trim().isEmpty) continue;
    await formBuilderManager.deleteFiles(context, url: url);
  }
}

Future<void> _uploadSubQuestion(
    BuildContext context, SubQuestionWrapper subQWrapper) async {
  // Upload this sub-question's options
  await _uploadOptions(context, subQWrapper.subQuestion.options);
}

Future<void> _uploadOptions(
    BuildContext context, List<dynamic>? options) async {
  if (options == null) return;
  final formBuilderManager = FormBuilderManager();
  for (var option in options) {
    if (option.image != null) {
      final formData = FormData.fromMap({
        'file': MultipartFile(
          option.image!.openRead(),
          await option.image!.length(),
          filename: 'signature.png',
        ),
      });

      //TODO Don't upload if image is in deleted state
      final url =
          await formBuilderManager.uploadFiles(context, formData: formData);
      if (url?.isNotEmpty ?? false) {
        option.value = url ?? "";
      }
    }
  }

}

/// Next to Save: "Saving…", "Saved 10:42 AM", or why the autosave failed
/// (task 4.1). Rebuilds on its own, so the form never does.
class _AutosaveLine extends StatelessWidget {
  const _AutosaveLine({required this.autosave});

  final FormAutosave autosave;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: autosave,
        builder: (context, _) {
          final text = autosaveLabel(autosave.status, savedAt: autosave.savedAt, error: autosave.error);
          if (text.isEmpty) return const SizedBox.shrink();
          final failed = autosave.status == AutosaveStatus.failed;
          return ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 320),
            child: Tooltip(
              message: failed ? 'Your answers are kept on this screen. It tries again on the next change, or press Save.' : '',
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    failed ? Icons.error_outline : Icons.cloud_done_outlined,
                    size: 16,
                    color: failed ? const Color(0xFFD32F2F) : const Color(0xFF686464),
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      text,
                      overflow: TextOverflow.ellipsis,
                      maxLines: 2,
                      style: TextStyle(
                        fontSize: 12,
                        color: failed ? const Color(0xFFD32F2F) : const Color(0xFF686464),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );
}
