import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_styles.dart';
import '../../client_qr/widgets/client_qr_tag26_sheet_theme.dart';
import '../controller/institution_controller.dart';

void showAddInstitutionBottomSheet(BuildContext context) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) {
      final bottomInset = MediaQuery.of(sheetContext).viewInsets.bottom;
      return Padding(
        padding: EdgeInsets.only(bottom: bottomInset),
        child: const AddInstitutionBottomSheet(),
      );
    },
  );
}

class AddInstitutionBottomSheet extends StatefulWidget {
  const AddInstitutionBottomSheet({super.key});

  static const codeFieldKey = Key('add_institution_code_field');
  static const nameFieldKey = Key('add_institution_name_field');
  static const saveButtonKey = Key('add_institution_save_button');

  @override
  State<AddInstitutionBottomSheet> createState() => _AddInstitutionBottomSheetState();
}

class _AddInstitutionBottomSheetState extends State<AddInstitutionBottomSheet> {
  final _codeController = TextEditingController();
  final _nameController = TextEditingController();
  bool _isSaving = false;

  @override
  void dispose() {
    _codeController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  void _close() {
    if (_isSaving) return;
    Navigator.of(context).pop();
  }

  void _showMessage(String message) {
    Fluttertoast.showToast(
      msg: message,
      toastLength: Toast.LENGTH_SHORT,
      gravity: ToastGravity.CENTER,
      backgroundColor: AppColors.primary,
      textColor: Colors.white,
      fontSize: 16,
    );
  }

  Future<void> _onSave() async {
    if (_isSaving) return;

    final code = _codeController.text;
    final name = _nameController.text;
    final validationError = InstitutionController.validate(code: code, name: name);
    if (validationError != null) {
      _showMessage(validationError);
      return;
    }

    if (!Get.isRegistered<InstitutionController>()) {
      _showMessage(InstitutionMessages.saveFailed);
      return;
    }

    setState(() => _isSaving = true);
    String? error;
    try {
      error = await Get.find<InstitutionController>().addInstitution(
        code: code,
        name: name,
      );
    } catch (_) {
      error = InstitutionMessages.saveFailed;
    }
    if (!mounted) return;

    if (error != null) {
      setState(() => _isSaving = false);
      _showMessage(error);
      return;
    }

    Navigator.of(context).pop();
    _showMessage(InstitutionMessages.saved);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_isSaving,
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(ClientQrTag26SheetTheme.sheetRadius),
        ),
        child: Material(
          color: ClientQrTag26SheetTheme.sheetBackground,
          child: SafeArea(
            top: false,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const ClientQrTag26SheetHandle(),
                  ClientQrBottomSheetHeader(
                    title: 'Add Institution',
                    onClose: _close,
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      ClientQrTag26SheetTheme.horizontalPadding,
                      ClientQrTag26SheetTheme.headerToFields,
                      ClientQrTag26SheetTheme.horizontalPadding,
                      8,
                    ),
                    child: Column(
                      children: [
                        _LabeledInput(
                          label: 'Institution Code',
                          child: TextField(
                            key: AddInstitutionBottomSheet.codeFieldKey,
                            controller: _codeController,
                            enabled: !_isSaving,
                            keyboardType: TextInputType.number,
                            textInputAction: TextInputAction.next,
                            maxLength: 4,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                              LengthLimitingTextInputFormatter(4),
                            ],
                            cursorColor: AppColors.primary,
                            style: AppStyles.formTextStyle,
                            decoration: ClientQrTag26SheetTheme.inputDecoration(
                              hintText: 'Enter institution code',
                            ).copyWith(counterText: ''),
                          ),
                        ),
                        const SizedBox(height: ClientQrTag26SheetTheme.fieldGap),
                        _LabeledInput(
                          label: 'Institution Name',
                          child: TextField(
                            key: AddInstitutionBottomSheet.nameFieldKey,
                            controller: _nameController,
                            enabled: !_isSaving,
                            keyboardType: TextInputType.text,
                            textInputAction: TextInputAction.done,
                            onSubmitted: (_) => _onSave(),
                            cursorColor: AppColors.primary,
                            style: AppStyles.formTextStyle,
                            decoration: ClientQrTag26SheetTheme.inputDecoration(
                              hintText: 'Enter institution name',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      ClientQrTag26SheetTheme.horizontalPadding,
                      ClientQrTag26SheetTheme.actionGap,
                      ClientQrTag26SheetTheme.horizontalPadding,
                      8,
                    ),
                    child: Column(
                      children: [
                        SizedBox(
                          width: double.infinity,
                          height: ClientQrTag26SheetTheme.buttonHeight,
                          child: ElevatedButton(
                            key: AddInstitutionBottomSheet.saveButtonKey,
                            style: AppStyles.primaryButtonStyle.copyWith(
                              shape: WidgetStateProperty.all(
                                RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(
                                    ClientQrTag26SheetTheme.fieldRadius,
                                  ),
                                ),
                              ),
                            ),
                            onPressed: _isSaving ? null : _onSave,
                            child: _isSaving
                                ? const SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Text('Save Institution', style: AppStyles.buttonText),
                          ),
                        ),
                        const SizedBox(height: 10),
                        TextButton(
                          onPressed: _isSaving ? null : _close,
                          style: TextButton.styleFrom(
                            foregroundColor: AppColors.charcoalLight,
                            padding: const EdgeInsets.symmetric(vertical: 10),
                          ),
                          child: Text(
                            'Cancel',
                            style: AppStyles.formTextStyle.copyWith(
                              fontWeight: FontWeight.w600,
                              color: AppColors.charcoalLight,
                            ),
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
    );
  }
}

class _LabeledInput extends StatelessWidget {
  const _LabeledInput({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppStyles.formTextStyle.copyWith(
            fontWeight: FontWeight.w600,
            fontSize: 14,
          ),
        ),
        const SizedBox(height: ClientQrTag26SheetTheme.labelGap),
        Container(
          decoration: ClientQrTag26SheetTheme.fieldDecoration(),
          child: child,
        ),
      ],
    );
  }
}
