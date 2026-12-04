# EMR popup inventory (before the redesign)

Every success, error, warning and confirm popup in `symmetry-emr`, where it lives
and how to open it in the app. Line numbers are from the code as of 2026-12-04.
Paths are relative to `lib/modules/emr/presentation/` unless they start with `lib/`.

**Totals:** 357 popup calls in 108 files.
- **159 can be opened in EMR** (sections 1–10 below).
- **193 can't be opened**: they are in screens copied from other modules that EMR
  never shows (section 11). Restyling the shared widgets changes them too, at no extra cost.
- **5 are other kinds of dialog** (filters, detail views): left as they are (section 12).

## The popup widgets (what would be redesigned)

| Widget | File | Used by reachable screens | Now looks like |
|---|---|---|---|
| `AddSuccessPopup`, `AddErrorPopup`, `AddFailePopup`, `EditSuccessPopup`, `CountySuccessPopup`, `CCSuccessPopup`, `offerSuccessPopup`, `VendorSelectNoti` | `shared_widgets/em/company_identity/widgets/whitelabelling/success_popup.dart` (28 screens import this copy) and an identical copy at `lib/presentation/shared/widgets/success_popup.dart` (1 screen) | yes | Blue title bar, 300×150 box, closes after 2 s, errors too |
| `DeletePopup`, `NotAllowDeletePopup`, `ConfirmOasisFormPopup`, `ActionNeededPopup`, `FormChangePopup` | `shared_widgets/em/manage_hr/manage_work_schedule/work_schedule/widgets/delete_popup_const.dart` (10 screens) and a slightly different copy at `lib/presentation/shared/widgets/delete_popup_const.dart` | yes | Blue title bar, Cancel + blue button, same look for delete and non-delete |
| `EMRSuccessPopup`, `EMRFailedPopup`, `EMRUnderDevelopmentPopup` | `screens/emr_tab/emr_const/sucess_failed_popup_const.dart` (13 screens) | yes | EMR's own version; closes after 2 s; titles passed in ("Success", "Failed", "Approved"…) |
| `DeleteSuccessPopup`, `FailedPopup`, `FourNotFourPopup` | `shared_widgets/legacy/error_popups/` | yes | "Deleted Successfully\nThank You." (1 s) / "Error" box |
| `OrderSuccessDialog` | `screens/emr_tab/emr_dashbord/dashboard_right_widget_components/widgets/widgets/widgets/order_success_popup_const.dart` | yes | Own design (order placed) |
| `_LogoutConfirmPopup` | `screens/emr_tab/profile_setting_screen_emr/profile_emr_screen.dart:544` | yes | Own design |
| Plain `AlertDialog` (Material default) | 9 places, listed below | yes | Default grey Material dialog |

---

## 1. Login: forgot / update password

How to open: **Login screen ▸ Forgot password ▸ enter OTP ▸ Update password ▸ Submit.**

| File | Line | Popup | Shows |
|---|---|---|---|
| `lib/presentation/screens/login_module/update_password/widgets/update_password_web.dart` | 231 | AlertDialog | Password reset successfully |
| same | 283 | AlertDialog | Server error message |
| same | 324 | AlertDialog | "Password can only be changed 3 times" style limit message |
| `…/update_password_tab.dart` | 245, 321 | AlertDialog | Same as web (tablet layout) |
| `…/update_password_mobile.dart` | 240 | AlertDialog | Same as web (phone layout) |

## 2. Top bar

| File | Line | Popup | How to open |
|---|---|---|---|
| `shared_widgets/legacy/app_bar/hh_emr_appbar.dart` | 320 | DeletePopup "Log Out" | Top bar ▸ your name ▸ Logout |
| `lib/modules/emr/oasis_form_builder/ui_components/tablet_app_bar.dart` | 256 | DeletePopup "Log Out" | Inside an open OASIS form ▸ top bar ▸ Log out |

## 3. Dashboard: Today's Visits (middle column)

File for the first three rows: `screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/todays_visit_column_widget.dart`

| What you do | File | Lines | Popups |
|---|---|---|---|
| Visit card ▸ **Pause / Resume treatment** | `todays_visit_column_widget.dart` | 986, 1055, 975 | Confirm "Paused/Resumed treatment" (DeletePopup) → "Treatment Paused/Resumed Successfully." / "Something went wrong!" |
| After pausing ▸ choose visit type (ROC / Discharge…) | `…/widgets/roc_disc_pausePopup.dart` | 67, 74 | "Visit type updated successfully" / server error |
| Visit card ▸ **Miss Visit** ▸ add photo / Submit | `…/widgets/widgets/todays_visit_popups/miss_visit_popup.dart` | 97, 244, 294 | EMRFailedPopup "Failed" (photo pick, submit) |
| Miss Visit ▸ choose discharge type | `…/todays_visit_popups/mised_visit_discharge.dart` | 67, 74 | "Visit type updated successfully" / server error |
| Visit card ▸ **Reschedule** ▸ Submit | `…/todays_visit_popups/reschedule_visit_popup.dart` | 111, 131, 144, 166, 192, 199 | Photo pick failed; "Please fill all required fields."; "End time must be at least 30 minutes after start time."; photo upload error; "Visit rescheduled successfully."; server error |
| Visit card ▸ **Start Visit** | `…/todays_visit_popups/view_start_visit.dart` | 183, 581, 589 | Line 183 uses the *success* popup with the title "Error" (bug); 581 "Success"; 589 "Failed" |
| RECERT visit ▸ recert form | `…/todays_visit_popups/recert_popup.dart` | 64 | Server error |
| **New Visit Request** ▸ **Approve all** | `…/widgets/new_visit_request_popup.dart` | 65, 116, 126, 140 | Confirm (AlertDialog) → "Approved" / "Failed" ×2 |
| New Visit Request ▸ one request ▸ **Approve / Approve for different day / Reject** | `…/widgets/widgets/visit_request_components.dart` | 74, 83, 360, 369, 420, 430 | "Rejected" / "Approved" / "Failed" |
| **Needs Corrections** ▸ open a form | `…/widgets/need_correction_popup.dart` | 212 | "Could not open form" |

Start Visit, Miss Visit, Reschedule and Recert also open from **Calendar ▸ a visit ▸ visit details**, and Start Visit from an OASIS form's **Pending forms ▸ Skip & Continue**. They are the same popups.

## 4. Dashboard: right column

| What you do | File | Lines | Popups |
|---|---|---|---|
| **To Do List ▸ +** ▸ Set reminder | `screens/emr_tab/emr_dashbord/dashboard_right_widget_components/widgets/widgets/add_reminder_popup.dart` | 185, 192 | "Reminder Added Successfully" / "Something went wrong!" |
| To Do List ▸ edit a task | `…/widgets/widgets/widgets/edit_checkbox_list_popup.dart` | 237, 244 | "Reminder Updated Successfully." / "Something went wrong!" |
| To Do List ▸ delete a task | `…/dashboard_right_widget_components/order_supply_column_widgets.dart` | 488 | AlertDialog "Are you sure want to delete this task?" |
| **Order Supply ▸ Create new order ▸ Patient** ▸ Submit | `…/widgets/widgets/create_new_order_patient_dialog.dart` | 2092 | Server error |
| Order Supply ▸ Create new order ▸ **Clinician** ▸ Submit | `…/widgets/widgets/create_new_order_clinician_dialog.dart` | 2076 | Server error |
| Either order ▸ success | `…/widgets/widgets/widgets/order_success_popup_const.dart` | 10 | OrderSuccessDialog |

The To Do List add-reminder popup also appears on the QA Coordinator and Coder dashboards.

## 5. Calendar

| What you do | File | Lines | Popups |
|---|---|---|---|
| Calendar ▸ Map view ▸ visit ▸ **Edit details** ▸ Save | `screens/emr_tab/calender_emr_tab/edit_details_popup.dart` | 102, 110 | "Success" / "Failed" |

## 6. Patients (open a patient)

| What you do | File | Lines | Popups |
|---|---|---|---|
| **Forms** tab ▸ tap a form | `screens/emr_tab/patients_tab_emr/widgets/patient_form_tab/patient_form_tab_home.dart` | 149 | AlertDialog "Couldn't open form" |
| Chart / notes ▸ tap a form name | `…/patient_chart_tabs/widget/const_form_tap.dart` | 147 | AlertDialog error |
| **Profile ▸ Insurance ▸ Primary** ▸ document ▸ delete | `…/patient_profile_tab/tab_screen/emr_insurance_tab/emr_primary_tab.dart` | 1521, 1560 | Confirm "Delete Document" → "Deleted" |
| Profile ▸ Insurance ▸ **Secondary** ▸ document ▸ delete | `…/emr_insurance_tab/emr_secondery_tab.dart` | 1093, 1113 | Same |
| Insurance ▸ document ▸ download / view fails | `shared_widgets/hr/onboarding/download_doc_const.dart` | 40, 68, 94, 122 | "Unable to open document." |
| **Profile ▸ Orders** ▸ Add diagnosis ▸ Save | `shared_widgets/scheduler/sm_refferal/widgets/refferal_pending_widgets/widgets/referral_Screen_const.dart` | 374, 380 | "Data Added Successfully" / server error |
| **Protocols ▸ Upload Protocol** ▸ Submit | `…/widgets/widgets/widgets/upload_protocol_popup.dart` | 130, 155, 166 | "Protocol Uploaded Successfully" / "Something went wrong!" ×2 |
| **Alerts** ▸ delete an alert | `…/widgets/widgets/patients_alerts_screen.dart` | 100 | AlertDialog "Delete Alert" confirm |
| Patient chat panel ▸ attach a big file | `…/widgets/widgets/emr_chatbot_tab.dart` | 372 | "File is too large!" |
| Clinical group chat panel ▸ attach a big file | `…/widgets/widgets/emr_clinical_group_chatbot.dart` | 305 | "File is too large!" |

## 7. OASIS / visit forms

File: `lib/modules/emr/oasis_form_builder/oasis_form_builder.dart`.
How to open: **Patients ▸ a patient ▸ Forms ▸ a form**, or **Dashboard ▸ Start Visit**. QA Coordinator and Coder open the same form from **My Task**.

| Button in the form | Lines | Popups |
|---|---|---|
| Change form status | 219, 255, 267 | Confirm "Confirmation" → "Form Status Updated Successfully." / "Something went wrong!" |
| **Approve** (QA) | 314, 332, 342 and 577, 595, 605 | Confirm "Approve" → "Form Approved Successfully." / "Something went wrong!" |
| Mark **F2F Needed** | 390 | `EMRUnderDevelopmentPopup` used as a confirm ("You're about to mark this form as F2F Needed…") |
| **Submit / Review Form** | 722, 788, 809, 830, 842, 866, 909 | Confirm "Review Form/Submit" → Supervisory Note / Reassessment prompts (FormChangePopup) → "Form Submitted Successfully." / "Something went wrong!" |
| **Restart Visit** | 956, 973, 988 | Confirm → "Restart visit Successfully." / "Something went wrong!" |
| Pick visits in the date calendar | 1154 | "Please select more than one visit in date calendar" |

## 8. Timesheet

| What you do | File | Lines | Popups |
|---|---|---|---|
| Timesheet ▸ **Add** event ▸ Save | `screens/emr_tab/timesheet_tab/timesheet_popup/add_event_popup.dart` | 127, 136, 145, 154, 163, 187, 194 | Five "Please enter/select…" messages (shown in the red **Failed** popup), "Event Added Successfully", server error |

## 9. My profile

How to open: **top bar ▸ your name ▸ Settings**.

| What you do | File | Lines | Popups |
|---|---|---|---|
| Edit (pencil) ▸ change photo / Save | `screens/emr_tab/profile_setting_screen_emr/edit_profile_popup.dart` | 146, 184, 195 | Photo upload error, "Success", save error |
| **Document Update ▸ Add** ▸ pick file / camera / Save | `…/add_document_popup.dart` | 122, 146, 173, 195, 227, 244, 254, 264, 292, 301, 312 | "File is too large!", "Unable to pick file", "No camera found", "Unable to access camera", five "Failed", one "Success" |
| Document Update ▸ **Edit** a document ▸ Save | `…/edit_document_popup.dart` | 145, 169, 196, 218, 249, 264, 338, 348, 359, 371 | Same set as Add |
| Document Update ▸ download fails | `lib/app/services/base64/download_file_base64.dart` | 67, 96 | "Unable to download document." |
| **Time Off** ▸ request | `…/time_off_tab.dart` | 98, 108 | "Failed" / "Success" |
| **Logout** button | `…/profile_emr_screen.dart` | 296 | `_LogoutConfirmPopup` |

## 10. Chat and role screens

| What you do | File | Lines | Popups |
|---|---|---|---|
| **Menu ▸ Chat ▸ Administration** ▸ camera / attach / send | `shared_widgets/communication/widgets/chat_tab/widgets/administration_screen_tab.dart` | 1147, 1161, 1296, 1320, 1341, 1361, 1382 | Camera unavailable, no camera, send failed, attach failed, file too large, "Something went wrong while sending" |
| Chat ▸ **Clinician** | `…/clinician_screen_tab.dart` | 1164, 1178, 1313, 1337, 1358, 1378, 1399 | Same |
| Chat ▸ **Patient** | `…/patient_screen_tab.dart` | 1290, 1304, 1431, 1463, 1481, 1504 | Same |
| Chat ▸ **Sales** | `…/sales_screen_tab.dart` | 1160, 1174, 1309, 1333, 1354, 1374, 1395 | Same |
| **QA Coordinator / Coder ▸ My Task ▸ chat box** | `shared_widgets/scheduler/textfield_dropdown_constant/chatbotContainer.dart` | 492, 525, 560, 581, 1465, 1536, 1566, 1659 | Send / attach errors, file and image too large, no camera |

---

## 11. Can't be opened in EMR (copied from other modules)

These files came with code copied from Establishment and RIS. Nothing in EMR's
Dashboard, Calendar, Patients, Timesheet, Chat, Profile or the QA/Coder screens
opens them. I checked every class and function in each file against all EMR
screens. Some of these files are imported, but only for a provider or helper,
never for the screen that shows the popup.

- **Company Identity** (`shared_widgets/em/company_identity/…`, 41 files): Details,
  Zones / Counties / Zip codes, Devices, Insurance contracts and vendors, Vendor
  contracts (DME, Leases, MD, Misc, SNF), Corporate compliance docs, Policies &
  procedures, Org documents, Whitelabelling, Upload/Edit document popups.
- **HR Equipment** (`shared_widgets/hr/manage/…/equipment_child/widgets/add_new_popup.dart`).
- **RIS Intake / Referral** (`shared_widgets/scheduler/sm_Intake/…`, `sm_refferal/…/r_p_eye_pageview_screen.dart`):
  Documentation, Physician info, Patient info, Related party, Initial contact,
  Insurance primary/secondary/save, Orders, Information update, Non-admit,
  Referral eye page.
- **Unused app bars**: `shared_widgets/legacy/app_bar/app_bar_web.dart:684`,
  `sm_app_bar.dart:245`, and the tablet `communication_app_bar.dart:217`.
- **Unused API helper**: `data/api/managers/hr_module_manager/profile_mnager.dart:871`
  (offer-letter download).

## 12. Other dialogs, not result popups (left as they are)

- `…/dashboard_middle_widget_component/widgets/late_documentation_view.dart:115`: filter dialog.
- `…/patients_tab_emr/widgets/widgets/widgets_poc/const_components.dart:13` and `poc_async.dart:196`: Plan of Care "Details" viewers.
- `lib/modules/emr/oasis_form_builder/forms/oasis_ot_other_follow_up/static_widgets/question_530953006.dart:64`: Exercise flowsheet form.
- `…/patient_chart_tabs/subtabs_popup/drug_interaction_popup.dart`: drug interaction content.

## Problems spotted while listing

- `view_start_visit.dart:183` shows an error using the green **success** popup, titled "Error".
- Validation messages ("Please select a date", "Please fill all required fields.") use the red **Failed** popup, so they look like crashes.
- Errors close by themselves after 2 s, often before they can be read.
- Many errors are just "Something went wrong!" or "Failed", with no reason.
- `oasis_form_builder.dart:390` uses the "under development" popup as a real confirm.
