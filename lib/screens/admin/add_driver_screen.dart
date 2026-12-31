import 'package:flutter/material.dart';

import '../../services/admin_management_service.dart';
import '../../services/api_service.dart';
import '../../utils/app_routes.dart';
import '../../utils/validators.dart';

class AddDriverScreen extends StatefulWidget {
  const AddDriverScreen({super.key, this.adminService});

  /// Optional injected service (used by tests).
  final AdminManagementService? adminService;

  @override
  State<AddDriverScreen> createState() => _AddDriverScreenState();
}

class _AddDriverScreenState extends State<AddDriverScreen> {
  static const Set<String> _knownErrorFields = {
    'name',
    'phone',
    'email',
    'license_number',
    'license_expiry',
    'experience_years',
    'status',
  };

  late final AdminManagementService _service =
      widget.adminService ?? AdminManagementService();

  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _licenseNumberController = TextEditingController();
  final _licenseExpiryController = TextEditingController();
  final _experienceController = TextEditingController();

  String _selectedStatus = 'available';
  bool _isLoading = false;
  String? _errorMessage;
  Map<String, String> _fieldErrors = const <String, String>{};

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _licenseNumberController.dispose();
    _licenseExpiryController.dispose();
    _experienceController.dispose();
    super.dispose();
  }

  void _clearServerErrors() {
    if (_errorMessage != null || _fieldErrors.isNotEmpty) {
      setState(() {
        _errorMessage = null;
        _fieldErrors = const <String, String>{};
      });
    }
  }

  String? _validateLicenseNumber(String? value) {
    final licenseNumber = value?.trim() ?? '';
    if (licenseNumber.isEmpty) {
      return 'License number is required';
    }
    if (licenseNumber.length > 100) {
      return 'License number must not exceed 100 characters';
    }
    return null;
  }

  String? _validateLicenseExpiry(String? value) {
    final expiry = value?.trim() ?? '';
    if (expiry.isEmpty) {
      return 'License expiry date is required';
    }
    if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(expiry) ||
        DateTime.tryParse(expiry) == null) {
      return 'Use a valid date in YYYY-MM-DD format';
    }
    return null;
  }

  String? _validateExperience(String? value) {
    final rawExperience = value?.trim() ?? '';
    if (rawExperience.isEmpty) {
      return null;
    }

    final experience = int.tryParse(rawExperience);
    if (experience == null) {
      return 'Experience must be a whole number';
    }
    if (experience < 0) {
      return 'Experience cannot be negative';
    }
    if (experience > 60) {
      return 'Experience must not exceed 60 years';
    }
    return null;
  }

  Future<void> _pickLicenseExpiry() async {
    final now = DateTime.now();
    final parsedExpiry = DateTime.tryParse(
      _licenseExpiryController.text.trim(),
    );
    final initialDate =
        parsedExpiry ?? DateTime(now.year + 1, now.month, now.day);

    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(1900),
      lastDate: DateTime(now.year + 30, 12, 31),
    );

    if (picked == null || !mounted) return;

    setState(() {
      _licenseExpiryController.text =
          '${picked.year.toString().padLeft(4, '0')}-'
          '${picked.month.toString().padLeft(2, '0')}-'
          '${picked.day.toString().padLeft(2, '0')}';
    });
    _clearServerErrors();
  }

  Future<void> _saveDriver() async {
    if (_isLoading) return;

    FocusScope.of(context).unfocus();
    _clearServerErrors();

    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final driver = await _service.createDriver(
        name: _nameController.text.trim(),
        phone: _phoneController.text.trim(),
        email: _emailController.text.trim(),
        licenseNumber: _licenseNumberController.text.trim(),
        licenseExpiry: _licenseExpiryController.text.trim(),
        experienceYears: int.tryParse(_experienceController.text.trim()) ?? 0,
        status: _selectedStatus,
      );

      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });

      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('Driver "${driver.name}" added successfully.'),
          ),
        );

      Navigator.maybePop(context, true);
    } on ApiException catch (error) {
      if (!mounted) return;

      if (error.statusCode == 401 || error.statusCode == 403) {
        _redirectToLogin();
        return;
      }

      final fieldErrors = <String, String>{
        for (final entry in error.fieldErrors.entries)
          if (entry.value.isNotEmpty) entry.key: entry.value.join(' '),
      };
      final otherMessages = fieldErrors.entries
          .where((entry) => !_knownErrorFields.contains(entry.key))
          .map((entry) => entry.value)
          .join(' ');
      final baseMessage = error.message.trim().isEmpty
          ? 'Failed to add driver. Please try again.'
          : error.message;

      setState(() {
        _isLoading = false;
        _fieldErrors = fieldErrors;
        _errorMessage = otherMessages.isEmpty
            ? baseMessage
            : '$baseMessage $otherMessages';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'Failed to add driver. Please try again.';
      });
    }
  }

  void _redirectToLogin() {
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);

    setState(() {
      _isLoading = false;
    });

    navigator.pushNamedAndRemoveUntil(AppRoutes.login, (route) => false);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(content: Text('Session expired. Please log in again.')),
      );
  }

  void _cancel() {
    Navigator.maybePop(context);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Add Driver'),
        automaticallyImplyLeading: false,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_errorMessage != null) ...[
                  _buildErrorMessage(theme, _errorMessage!),
                  const SizedBox(height: 16),
                ],

                TextFormField(
                  controller: _nameController,
                  enabled: !_isLoading,
                  decoration: InputDecoration(
                    labelText: 'Driver Name*',
                    hintText: 'e.g. Ramesh Kumar',
                    prefixIcon: const Icon(Icons.person_outline),
                    border: const OutlineInputBorder(),
                    errorText: _fieldErrors['name'],
                  ),
                  validator: Validators.validateName,
                  onChanged: (_) => _clearServerErrors(),
                  textInputAction: TextInputAction.next,
                ),

                const SizedBox(height: 16),

                TextFormField(
                  controller: _phoneController,
                  enabled: !_isLoading,
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(
                    labelText: 'Phone Number*',
                    hintText: 'e.g. 9876543210',
                    prefixIcon: const Icon(Icons.phone_outlined),
                    border: const OutlineInputBorder(),
                    errorText: _fieldErrors['phone'],
                  ),
                  validator: Validators.validatePhone,
                  onChanged: (_) => _clearServerErrors(),
                  textInputAction: TextInputAction.next,
                ),

                const SizedBox(height: 16),

                TextFormField(
                  controller: _emailController,
                  enabled: !_isLoading,
                  keyboardType: TextInputType.emailAddress,
                  decoration: InputDecoration(
                    labelText: 'Email Address*',
                    hintText: 'e.g. ramesh@example.com',
                    prefixIcon: const Icon(Icons.email_outlined),
                    border: const OutlineInputBorder(),
                    errorText: _fieldErrors['email'],
                  ),
                  validator: Validators.validateEmail,
                  onChanged: (_) => _clearServerErrors(),
                  textInputAction: TextInputAction.next,
                ),

                const SizedBox(height: 16),

                TextFormField(
                  controller: _licenseNumberController,
                  enabled: !_isLoading,
                  decoration: InputDecoration(
                    labelText: 'License Number*',
                    hintText: 'e.g. AP-0120230001234',
                    prefixIcon: const Icon(Icons.credit_card_outlined),
                    border: const OutlineInputBorder(),
                    errorText: _fieldErrors['license_number'],
                  ),
                  validator: _validateLicenseNumber,
                  onChanged: (_) => _clearServerErrors(),
                  textInputAction: TextInputAction.next,
                ),

                const SizedBox(height: 16),

                TextFormField(
                  controller: _licenseExpiryController,
                  enabled: !_isLoading,
                  decoration: InputDecoration(
                    labelText: 'License Expiry*',
                    hintText: 'YYYY-MM-DD',
                    prefixIcon: const Icon(Icons.event_outlined),
                    suffixIcon: IconButton(
                      tooltip: 'Select license expiry date',
                      icon: const Icon(Icons.calendar_month_outlined),
                      onPressed: _isLoading ? null : _pickLicenseExpiry,
                    ),
                    border: const OutlineInputBorder(),
                    errorText: _fieldErrors['license_expiry'],
                  ),
                  validator: _validateLicenseExpiry,
                  onChanged: (_) => _clearServerErrors(),
                  textInputAction: TextInputAction.next,
                ),

                const SizedBox(height: 16),

                TextFormField(
                  controller: _experienceController,
                  enabled: !_isLoading,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: false,
                  ),
                  decoration: InputDecoration(
                    labelText: 'Experience (Years)',
                    hintText: 'e.g. 5',
                    prefixIcon: const Icon(Icons.workspace_premium_outlined),
                    border: const OutlineInputBorder(),
                    errorText: _fieldErrors['experience_years'],
                  ),
                  validator: _validateExperience,
                  onChanged: (_) => _clearServerErrors(),
                  textInputAction: TextInputAction.next,
                ),

                const SizedBox(height: 16),

                DropdownButtonFormField<String>(
                  value: _selectedStatus,
                  decoration: InputDecoration(
                    labelText: 'Driver Status*',
                    prefixIcon: const Icon(Icons.verified_user_outlined),
                    border: const OutlineInputBorder(),
                    errorText: _fieldErrors['status'],
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: 'available',
                      child: Text('Available'),
                    ),
                    DropdownMenuItem(
                      value: 'assigned',
                      child: Text('Assigned'),
                    ),
                    DropdownMenuItem(
                      value: 'inactive',
                      child: Text('Inactive'),
                    ),
                    DropdownMenuItem(
                      value: 'unavailable',
                      child: Text('Unavailable'),
                    ),
                  ],
                  onChanged: _isLoading
                      ? null
                      : (String? newValue) {
                          if (newValue == null) return;
                          setState(() {
                            _selectedStatus = newValue;
                          });
                          _clearServerErrors();
                        },
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please select a driver status';
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 24),

                SizedBox(
                  height: 50,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _saveDriver,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: theme.colorScheme.primary,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: theme.colorScheme.primary
                          .withValues(alpha: 0.55),
                      disabledForegroundColor: Colors.white,
                    ),
                    child: _isLoading
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              valueColor: AlwaysStoppedAnimation(Colors.white),
                            ),
                          )
                        : const Text('Save Driver'),
                  ),
                ),

                const SizedBox(height: 12),

                SizedBox(
                  height: 50,
                  child: OutlinedButton(
                    onPressed: _isLoading ? null : _cancel,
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

  Widget _buildErrorMessage(ThemeData theme, String message) {
    final color = theme.colorScheme.error;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.error_outline, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: TextStyle(color: color, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}
