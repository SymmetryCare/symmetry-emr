import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:symmetry_emr/app/services/api/api_error_message.dart';
import 'package:symmetry_emr/presentation/shared/widgets/status_popup.dart';
import 'package:symmetry_emr/app/services/api/managers/auth/auth_manager.dart';
import 'package:symmetry_emr/app/constants/app_config.dart';
import 'package:symmetry_emr/app/resources/color.dart';
import 'package:symmetry_emr/app/resources/const_string.dart';
import 'package:symmetry_emr/app/resources/font_manager.dart';
import 'package:symmetry_emr/app/resources/login_resources/login_flow_theme_const.dart';
import 'package:symmetry_emr/app/resources/theme_manager.dart';
import 'package:symmetry_emr/app/resources/value_manager.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/hr/manage/widgets/custom_icon_button_constant.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/legacy/tablet_constant/tab_const.dart';
import 'package:symmetry_emr/presentation/screens/login_module/login/login_screen.dart';

class TabUpdatePass extends StatefulWidget {
  final String email;
  final String otp;
  const TabUpdatePass({super.key, required this.email, required this.otp});

  @override
  State<TabUpdatePass> createState() => _TabUpdatePassState();
}

class _TabUpdatePassState extends State<TabUpdatePass> {

  /// Password reset worked: say so, then go to sign in.
  void _showPasswordUpdated() {
    showDialog(
      context: context,
      builder: (_) => const StatusPopup(
        kind: StatusKind.success,
        title: 'Password updated',
        message: 'Your password has been reset. Sign in with your new password.',
        buttonText: 'Continue to sign in',
        autoClose: Duration.zero,
      ),
    ).then((_) {
      if (!mounted) return;
      Navigator.push(context, MaterialPageRoute(builder: (context) => const LoginScreen()));
    });
  }

  void _showPasswordError(String message) {
    if (!mounted) return;
    showDialog(
      context: context,
      builder: (_) => StatusPopup.problem(message, title: "Couldn't update password"),
    );
  }
  final TextEditingController controllerNew = TextEditingController();
  final TextEditingController controllerConfirm = TextEditingController();
  TextEditingController newPasswordController = TextEditingController();
  FocusNode newPasswordFocusNode = FocusNode();
  FocusNode confirmPasswordFocusNode = FocusNode();
  bool _obscureText = true;
  bool _obscureTextconfirm = true;
  String? _errorMessage;
  bool _isUpdatingPassword = false;
  final _formKey = GlobalKey<FormState>();

  Future<void> updatePassword(String email, String otp) async {
    String newPassword = newPasswordController.text;
    try {
      var headers = {'Content-Type': 'application/json'};
      var data = json.encode({
        "email": email,
        "verificationCode": otp,
        "newPassword": newPassword
      });

      var response = await Dio().post(
        '${AppConfig.endpoint}/auth/ResetPassword',
        // http://54.245.136.133:3000/auth/ResetPassword
        data: data,
        options: Options(headers: headers),
      );
      if (response.statusCode == 200) {
        print(AppString.resetsuccessfully);
        print(json.encode(response.data));
        Navigator.pop(context as BuildContext);
      } else {
        print('Failed to change password: ${response.statusMessage}');
        print(json.encode(response.data));
      }
    } catch (e) {
      print('Error occurred: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return LoginBaseConstTab(
        titleText: AppString.login,
        onTap: () {},
        textAction: '',
        //textActionPadding: EdgeInsets.only(right: 10),
        childTab: Material(
            elevation: 4,
            borderRadius: BorderRadius.circular(25),
            child: Container(
                height: MediaQuery.of(context).size.height / 3,
                width: MediaQuery.of(context).size.width / 2,
                decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(25)),
                child: Form(
                  key: _formKey,
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                        horizontal: MediaQuery.of(context).size.width / 30),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          AppString.setnewPassword,
                          style: LoginFlowSubtitle.customTextStyle(context),
                        ),
                        const SizedBox(height: AppSize.s16),

                        ///txtfield
                        TextFormField(
                          style: LoginFlowTextField.customTextStyle(context),
                          focusNode: newPasswordFocusNode,
                          onFieldSubmitted: (_) {
                            FocusScope.of(context)
                                .requestFocus(confirmPasswordFocusNode);
                          },
                          cursorHeight: 22,
                          obscuringCharacter: '*',
                          controller: controllerNew,
                          cursorColor: Colors.black,
                          obscureText: _obscureText,
                          decoration: InputDecoration(
                            contentPadding:
                            const EdgeInsets.only(top: AppPadding.p2),
                            suffixIcon: IconButton(
                              icon: Icon(
                                _obscureText
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                                size: AppSize.s15,
                                color: ColorManager.whitesheed,
                              ),
                              onPressed: () {
                                setState(() {
                                  _obscureText = !_obscureText;
                                });
                              },
                            ),
                            labelText: AppString.newPass,
                            labelStyle: EmailTextStyle.enterEmail(context),
                            hintText: AppString.enternewpass,
                            hintStyle: EmailTextStyle.enterEmail(context),
                            border: UnderlineInputBorder(
                              borderSide:
                              BorderSide(color: ColorManager.black),
                            ),
                            focusedBorder: UnderlineInputBorder(
                              borderSide: BorderSide(
                                  color:
                                  ColorManager.black.withOpacity(0.5),
                                  width: 0.5),
                            ),
                            enabledBorder: UnderlineInputBorder(
                              borderSide:
                              BorderSide(color: ColorManager.grey),
                            ),
                          ),
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return AppString.enterpass;
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: AppSize.s16),
                        TextFormField(
                          focusNode: confirmPasswordFocusNode,
                          onFieldSubmitted: (_) {
                            // _showSuccessDialog();
                          },
                          cursorHeight: 22,
                          obscuringCharacter: '*',
                          controller: controllerConfirm,
                          style: LoginFlowTextField.customTextStyle(context),
                          cursorColor: ColorManager.black,
                          obscureText: _obscureTextconfirm,
                          decoration: InputDecoration(
                            contentPadding: const EdgeInsets.only(top: 2),
                            suffixIcon: IconButton(
                              icon: Icon(
                                _obscureTextconfirm
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                                size: AppSize.s15,
                                color: ColorManager.whitesheed,
                              ),
                              onPressed: () {
                                setState(() {
                                  _obscureTextconfirm =
                                  !_obscureTextconfirm;
                                });
                              },
                            ),
                            labelText: AppString.confmpass,
                            labelStyle: EmailTextStyle.enterEmail(context),
                            hintText: AppString.enterconfmpass,
                            hintStyle: EmailTextStyle.enterEmail(context),
                            border: UnderlineInputBorder(
                              borderSide:
                              BorderSide(color: ColorManager.black),
                            ),
                            focusedBorder: UnderlineInputBorder(
                              borderSide: BorderSide(
                                  color:
                                  ColorManager.black.withOpacity(0.5),
                                  width: 0.5),
                            ),
                            enabledBorder: UnderlineInputBorder(
                              borderSide:
                              BorderSide(color: ColorManager.grey),
                            ),
                          ),
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return AppString.enterconfmpass;
                            }
                            return null;
                          },
                        ),

                        const SizedBox(height: AppSize.s16),

                        ///button
                        Center(
                          child: CustomButton(
                            width: double.infinity,
                            height:
                            MediaQuery.of(context).size.height /
                                25,
                            text: AppString.updatepass,
                            backgroundColor: ColorManager.blueprime,
                            isLoading: _isUpdatingPassword,
                            onPressed: () async {
                              if (_formKey.currentState!.validate()) {
                                if (controllerNew.text !=
                                    controllerConfirm.text) {
                                  setState(() {
                                    _errorMessage =
                                        AppString.passdontmatch;
                                  });
                                  return;
                                }
                                setState(() {
                                  _isUpdatingPassword = true;
                                });
                                try {
                                  final response = await AuthManager().confirmPassword(
                                      widget.email,
                                      widget.otp,
                                      controllerNew.text,
                                      context);
                                  print('${widget.email}');
                                  if (response.success) {
                                    _showPasswordUpdated();
                                  } else {
                                    _showPasswordError(response.message);
                                  }
                                } catch (e) {
                                  _showPasswordError(friendlyApiError(e));
                                  print(
                                      'Error occurred while confirming password: $e');
                                  // Handle error
                                } finally {
                                  setState(() {
                                    _isUpdatingPassword = false;
                                  });
                                }
                              }
                            },
                          ),
                        ),
                        if (_errorMessage != null) ...[
                          const SizedBox(height: AppSize.s8),
                          Text(
                            _errorMessage!,
                            style: LoginFlowErrorMsg.customTextStyle(context),
                          ),
                        ],
                      ],
                    ),
                  ),
                ))));
  }
}
