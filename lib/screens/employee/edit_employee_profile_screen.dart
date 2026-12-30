import 'package:flutter/material.dart';

import '../../models/employee_profile.dart';
import '../../services/api_service.dart';
import '../../services/employee_service.dart';
import '../../utils/app_routes.dart';
import '../../utils/validators.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/profile_text_field.dart';

/// Form for editing only the profile fields the backend permits:
/// phone, address and department. Identity fields are shown read-only.
class EditEmployeeProfileScreen extends StatefulWidget {
  const EditEmployeeProfileScreen({
    super.key,
    required this.profile,
    this.employeeService,
  });

  final EmployeeProfile profile;

  /// Optional injected service (used by tests).
  final EmployeeService? employeeService;

  @override
  State<EditEmployeeProfileScreen> createState() =>
      _EditEmployeeProfileScreenState();
}

class _EditEmployeeProfileScreenState extends State<EditEmployeeProfileScreen> {
  final _formKey = GlobalKey<FormState>();

  late final EmployeeService _employeeService =
      widget.employeeService ?? EmployeeService();

  late final TextEditingController _phoneController;
  late final TextEditingController _addressController;
  late final TextEditingController _departmentController;

  // Read-only identity fields.
  late final TextEditingController _employeeCodeController;
  late final TextEditingController _fullNameController;
  late final TextEditingController _emailController;
  late final TextEditingController _designationController;

  bool _isSaving = false;
  String? _errorMessage;
  Map<String, String> _fieldErrors = const <String, String>{};

  @override
  void initState() {
    super.initState();
    final profile = widget.profile;

    _phoneController = TextEditingController(text: profile.phone ?? '');
    _addressController = TextEditingController(text: profile.address ?? '');
    _departmentController = TextEditingController(
      text: profile.department ?? '',
    );

    _employeeCodeController = TextEditingController(text: profile.employeeCode);
    _fullNameController = TextEditingController(text: profile.fullName);
    _emailController = TextEditingController(text: profile.email);
    _designationController = TextEditingController(
      text: profile.designation ?? '',
    );
  }

  @override
  void dispose() {
    _phoneController.dispose();
    _addressController.dispose();
    _departmentController.dispose();
    _employeeCodeController.dispose();
    _fullNameController.dispose();
    _emailController.dispose();
    _designationController.dispose();
    super.dispose();
  }

  String? _validateMaxLength(
    String? value, {
    required int max,
    required String fieldName,
  }) {
    if (value != null && value.trim().length > max) {
      return '$fieldName must not exceed $max characters';
    }
    return null;
  }

  void _clearServerError() {
    if (_errorMessage != null || _fieldErrors.isNotEmpty) {
      setState(() {
        _errorMessage = null;
        _fieldErrors = const <String, String>{};
      });
    }
  }

  Future<void> _saveChanges() async {
    if (_isSaving) return;

    FocusScope.of(context).unfocus();
    _clearServerError();

    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() => _isSaving = true);

    try {
      final updatedProfile = await _employeeService.updateProfile(
        phone: _phoneController.text.trim(),
        address: _addressController.text.trim(),
        department: _departmentController.text.trim(),
      );

      if (!mounted) return;

      setState(() => _isSaving = false);

      // The ScaffoldMessenger lives above the Navigator, so this success
      // message stays visible on the profile screen after popping back.
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            behavior: SnackBarBehavior.floating,
            backgroundColor: Color(0xFF2E7D32),
            content: Row(
              children: [
                Icon(Icons.check_circle_outline, color: Colors.white),
                SizedBox(width: 8),
                Expanded(child: Text('Employee profile updated successfully.')),
              ],
            ),
          ),
        );

      Navigator.pop(context, updatedProfile);
    } on ApiException catch (error) {
      if (!mounted) return;

      // Expired/invalid session: token was already cleared by the service, so
      // send the employee back to Login instead of leaving a dead form open.
      if (error.statusCode == 401 || error.statusCode == 403) {
        final navigator = Navigator.of(context);
        final messenger = ScaffoldMessenger.of(context);

        setState(() => _isSaving = false);
        navigator.pushNamedAndRemoveUntil(AppRoutes.login, (route) => false);
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(
              content: Text('Session expired. Please log in again.'),
            ),
          );
        return;
      }

      final fieldErrors = <String, String>{
        for (final entry in error.fieldErrors.entries)
          if (entry.value.isNotEmpty) entry.key: entry.value.join(' '),
      };
      final fieldDetails = fieldErrors.values
          .where((message) => message.isNotEmpty)
          .join(' ');

      setState(() {
        _isSaving = false;
        _fieldErrors = fieldErrors;
        _errorMessage =
            fieldDetails.isEmpty || error.message.contains(fieldDetails)
            ? error.message
            : '${error.message} $fieldDetails';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _errorMessage = 'Unable to update profile. Please try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Edit Employee Profile')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_errorMessage != null) ...[
                  _buildErrorMessage(context),
                  const SizedBox(height: 16),
                ],

                _buildSectionTitle(
                  context,
                  title: 'Editable Information',
                  subtitle:
                      'You can update these details. Changes are saved to your profile.',
                ),
                const SizedBox(height: 12),

                ProfileTextField(
                  label: 'Phone Number',
                  hint: 'Enter 10-digit phone number',
                  controller: _phoneController,
                  prefixIcon: Icons.phone_outlined,
                  keyboardType: TextInputType.phone,
                  textInputAction: TextInputAction.next,
                  maxLength: 15,
                  validator: Validators.validatePhone,
                  errorText: _fieldErrors['phone'],
                  enabled: !_isSaving,
                  onChanged: (_) => _clearServerError(),
                ),
                const SizedBox(height: 14),

                ProfileTextField(
                  label: 'Address',
                  hint: 'Enter your address',
                  controller: _addressController,
                  prefixIcon: Icons.location_on_outlined,
                  keyboardType: TextInputType.streetAddress,
                  textInputAction: TextInputAction.next,
                  maxLines: 2,
                  maxLength: 255,
                  validator: (value) =>
                      _validateMaxLength(value, max: 255, fieldName: 'Address'),
                  errorText: _fieldErrors['address'],
                  enabled: !_isSaving,
                  onChanged: (_) => _clearServerError(),
                ),
                const SizedBox(height: 14),

                ProfileTextField(
                  label: 'Department',
                  hint: 'Enter your department',
                  controller: _departmentController,
                  prefixIcon: Icons.apartment_outlined,
                  textInputAction: TextInputAction.done,
                  maxLength: 100,
                  validator: (value) => _validateMaxLength(
                    value,
                    max: 100,
                    fieldName: 'Department',
                  ),
                  errorText: _fieldErrors['department'],
                  enabled: !_isSaving,
                  onChanged: (_) => _clearServerError(),
                ),

                const SizedBox(height: 24),

                _buildSectionTitle(
                  context,
                  title: 'Read-only Information',
                  subtitle:
                      'These details are managed by your administrator and cannot be edited.',
                ),
                const SizedBox(height: 12),

                ProfileTextField(
                  label: 'Employee Code',
                  controller: _employeeCodeController,
                  prefixIcon: Icons.badge_outlined,
                  readOnly: true,
                ),
                const SizedBox(height: 14),

                ProfileTextField(
                  label: 'Full Name',
                  controller: _fullNameController,
                  prefixIcon: Icons.person_outline,
                  readOnly: true,
                ),
                const SizedBox(height: 14),

                ProfileTextField(
                  label: 'Email Address',
                  controller: _emailController,
                  prefixIcon: Icons.email_outlined,
                  readOnly: true,
                ),
                const SizedBox(height: 14),

                ProfileTextField(
                  label: 'Designation',
                  controller: _designationController,
                  prefixIcon: Icons.work_outline,
                  readOnly: true,
                ),

                const SizedBox(height: 28),

                CustomButton(
                  text: 'Save Changes',
                  onPressed: _saveChanges,
                  isLoading: _isSaving,
                ),
                const SizedBox(height: 12),

                SizedBox(
                  height: 50,
                  child: OutlinedButton(
                    onPressed: _isSaving
                        ? null
                        : () => Navigator.maybePop(context),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: theme.colorScheme.primary,
                      side: BorderSide(color: theme.colorScheme.primary),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      textStyle: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    child: const Text('Cancel'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(
    BuildContext context, {
    required String title,
    required String subtitle,
  }) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: theme.textTheme.titleLarge?.copyWith(fontSize: 18)),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  Widget _buildErrorMessage(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: colorScheme.errorContainer,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: colorScheme.error.withValues(alpha: 0.4)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.error_outline, color: colorScheme.error, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              _errorMessage!,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colorScheme.onErrorContainer,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
