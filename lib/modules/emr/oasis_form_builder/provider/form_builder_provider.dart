import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/question_wapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/enums.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/helpers/physician_order_required.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/helpers/verbal_order_required.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/dynamic/model/question_data_model.dart';

class FormBuilderProvider with ChangeNotifier {
  List<QuestionWrapper> wrapperQuestions = [];
  final List<String> _deletedImageUrlsQueue = [];

  void setQuestions(List<QuestionDataModel> questionModels) {
    wrapperQuestions =
        questionModels.map((q) => QuestionWrapper(question: q)).toList();
    notifyListeners();
  }

  QuestionWrapper? getQuestionById(int id) {
    return wrapperQuestions.firstWhereOrNull((q) => q.question.id == id);
  }

  List<Map<String, dynamic>> toJson() {
    return wrapperQuestions.map((wrapper) => wrapper.toJson()).toList();
  }

  // UNSAVED CHANGES ("Leave this form?" on Back / the top menu)
  //
  // The answers as last saved (or as loaded), kept as text together with
  // the question wrappers they belong to. Loading a section makes new
  // wrappers, which makes the snapshot stale: a stale snapshot means nothing
  // was changed since the section loaded.
  FormAnswersSnapshot? _cleanSnapshot;

  /// The section's answers as they are now.
  FormAnswersSnapshot takeSnapshot() => FormAnswersSnapshot._(
        List<QuestionWrapper>.unmodifiable(wrapperQuestions),
        toJson().toString(),
      );

  /// The answers in [snapshot] are saved (or [takeSnapshot] if none given).
  void markClean([FormAnswersSnapshot? snapshot]) {
    _cleanSnapshot = snapshot ?? takeSnapshot();
  }

  /// Called when the user first touches the form: remembers the answers as
  /// loaded, unless they are already remembered for this section. Taken on
  /// the pointer down, before the tap changes anything.
  void markCleanIfStale() {
    final snapshot = _cleanSnapshot;
    if (snapshot == null || !snapshot._isFor(wrapperQuestions)) markClean();
  }

  /// True when the open section has answers that were changed and not saved.
  bool get hasUnsavedChanges => unsavedAnswers != null;

  /// The open section's answers as text when some were changed and not
  /// saved, else null (autosave, task 4.1).
  String? get unsavedAnswers {
    final snapshot = _cleanSnapshot;
    if (snapshot == null || !snapshot._isFor(wrapperQuestions)) return null;
    final answers = toJson().toString();
    return answers == snapshot._answers ? null : answers;
  }

  /// [markClean] with [snapshot] only while its section is still the open
  /// one: a save that ends after another section opened changes nothing.
  void markCleanIfCurrent(FormAnswersSnapshot snapshot) {
    if (snapshot._isFor(wrapperQuestions)) _cleanSnapshot = snapshot;
  }

  /// Set by the open form: saves its unsaved answers at once (autosave,
  /// task 4.1), so Back and another page keep the last edits. True when
  /// nothing is left unsaved.
  Future<bool> Function()? flushPending;

   List<QuestionDataModel> questions = [];

  void addQuestion(QuestionDataModel question) {
    questions.add(question);
    notifyListeners();
  }
 void addWrapper(QuestionWrapper wrapper) {
    wrapperQuestions.add(wrapper);
    questions.add(wrapper.question);
    notifyListeners();
  }

  void clear() {
    for (final wrapper in wrapperQuestions) {
      wrapper.dispose();
    }
    wrapperQuestions.clear();
    questions.clear();
    uploadTypeQuestions.clear();
    _deletedImageUrlsQueue.clear();
    notifyListeners();
  }

  // FOR UNANSWERED QUESTIONS
  List<Map<String, dynamic>> _unanswered = [];
  List<Map<String, dynamic>> get unanswered => _unanswered;

  void _updateUnanswered() {
    final result = <Map<String, dynamic>>[];

    for (final qWrapper in wrapperQuestions) {
      if (!qWrapper.isAnswered) {
        final code = (qWrapper.question.code?.isNotEmpty ?? false)
            ? qWrapper.question.code
            : null;

        final title = _resolveTitle(qWrapper);

        result.add({"code": code, "title": title});
      }
    }

    _unanswered = result;
    notifyListeners(); // 🔔 notify UI
  }

  /// The section's questions not answered yet (info text aside): the "Not
  /// Attempted Questions" list. Submit needs it empty; Save does not.
  /// Optional questions (see [isOptionalQuestion]) are left out.
  List<QuestionWrapper> get notAttempted => wrapperQuestions
      .where((q) =>
          !q.isAnswered &&
          q.question.answerType != AnswerType.info &&
          !isOptionalQuestion(q.question.id))
      .toList();

  /// A question's title for lists (its own, else its first sub question's).
  String titleOf(QuestionWrapper questionWrapper) => _resolveTitle(questionWrapper);

  String _resolveTitle(QuestionWrapper questionWrapper) {
    if (questionWrapper.question.id == physicianOrderVerbalQuestionId) {
      return verbalChoiceTitle;
    }
    if ((questionWrapper.question.title ?? '').isNotEmpty) {
      return questionWrapper.question.title!;
    }

    for (final sub in questionWrapper.subQuestionWrappers) {
      if (sub.subQuestion.title.isNotEmpty) {
        return sub.subQuestion.title;
      }
    }

    return "Untitled Question";
  }
  List<QuestionWrapper> uploadTypeQuestions = [];

 void addUploadTypeWrapper(QuestionWrapper wrapper) {
    uploadTypeQuestions.add(wrapper);
  }

  void enqueueDeletedImageUrl(String? url) {
    final normalized = url?.trim() ?? "";
    if (normalized.isEmpty) return;
    if (_deletedImageUrlsQueue.contains(normalized)) return;
    _deletedImageUrlsQueue.add(normalized);
  }

  List<String> consumeDeletedImageUrlsQueue() {
    final snapshot = List<String>.from(_deletedImageUrlsQueue);
    _deletedImageUrlsQueue.clear();
    return snapshot;
  }


  @override
  void dispose() {
    for (final questionWrapper in wrapperQuestions) {
      questionWrapper.removeListener(_updateUnanswered);
    }
    super.dispose();
  }
}

/// A section's answers at one moment, see [FormBuilderProvider.takeSnapshot].
class FormAnswersSnapshot {
  FormAnswersSnapshot._(this._wrappers, this._answers);

  final List<QuestionWrapper> _wrappers;
  final String _answers;

  bool _isFor(List<QuestionWrapper> wrappers) {
    if (wrappers.length != _wrappers.length) return false;
    for (var i = 0; i < wrappers.length; i++) {
      if (!identical(wrappers[i], _wrappers[i])) return false;
    }
    return true;
  }
}
