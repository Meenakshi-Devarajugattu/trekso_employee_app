import 'package:flutter/material.dart';

import '../../services/admin_management_service.dart';
import '../../services/api_service.dart';
import '../../utils/app_routes.dart';

class AddBusScreen extends StatefulWidget {
  const AddBusScreen({super.key, this.adminService});

  /// Optional injected service (used by tests).
  final AdminManagementService? adminService;

  @override
  State<AddBusScreen> createState() => _AddBusScreenState();
}

class _AddBusScreenState extends State<AddBusScreen> {
  static const Set<String> _knownErrorFields = {
    'registration_number',
    'capacity',
    'status',
  };

  late final AdminManagementService _service =
      widget.adminService ?? AdminManagementService();

  final _formKey = GlobalKey<FormState>();
  final _registrationNumberController = TextEditingController();
  final _capacityController = TextEditingController();

  String _selectedStatus = 'active';
  bool _isLoading = false;
  String? _errorMessage;
  Map<String, String> _fieldErrors = const <String, String>{};

  @override
  void dispose() {
    _registrationNumberController.dispose();
    _capacityController.dispose();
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

  String? _validateRegistrationNumber(String? value) {
    final registrationNumber = value?.trim() ?? '';
    if (registrationNumber.isEmpty) {
      return 'Registration number is required';
    }
    if (registrationNumber.length > 50) {
      return 'Registration number must not exceed 50 characters';
    }
    return null;
  }

  String? _validateCapacity(String? value) {
    final rawCapacity = value?.trim() ?? '';
    if (rawCapacity.isEmpty) {
      return 'Capacity is required';
    }

    final capacity = int.tryParse(rawCapacity);
    if (capacity == null) {
      return 'Capacity must be a whole number';
    }
    if (capacity < 1) {
      return 'Capacity must be at least 1 seat';
    }
    if (capacity > 100) {
      return 'Capacity must not exceed 100 seats';
    }
    return null;
  }

  Future<void> _saveBus() async {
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
      final bus = await _service.createBus(
        registrationNumber: _registrationNumberController.text.trim(),
        capacity: int.parse(_capacityController.text.trim()),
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
            content: Text(
              'Bus "${bus.registrationNumber}" registered successfully.',
            ),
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
          ? 'Failed to add bus. Please try again.'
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
        _errorMessage = 'Failed to add bus. Please try again.';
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
        title: const Text('Add Bus'),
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
                  _buildMessageBanner(
                    theme,
                    message: _errorMessage!,
                    isError: true,
                  ),
                  const SizedBox(height: 16),
                ],

                TextFormField(
                  controller: _registrationNumberController,
                  enabled: !_isLoading,
                  decoration: InputDecoration(
                    labelText: 'Registration Number*',
                    hintText: 'e.g. ABC-1234',
                    prefixIcon: const Icon(Icons.label),
                    border: const OutlineInputBorder(),
                    errorText: _fieldErrors['registration_number'],
                  ),
                  validator: _validateRegistrationNumber,
                  onChanged: (_) => _clearServerErrors(),
                  textInputAction: TextInputAction.next,
                ),

                const SizedBox(height: 16),

                TextFormField(
                  controller: _capacityController,
                  enabled: !_isLoading,
                  decoration: InputDecoration(
                    labelText: 'Bus Capacity*',
                    hintText: 'e.g. 40',
                    prefixIcon: const Icon(Icons.people),
                    border: const OutlineInputBorder(),
                    errorText: _fieldErrors['capacity'],
                  ),
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: false,
                  ),
                  validator: _validateCapacity,
                  onChanged: (_) => _clearServerErrors(),
                  textInputAction: TextInputAction.next,
                ),

                const SizedBox(height: 16),

                DropdownButtonFormField<String>(
                  value: _selectedStatus,
                  decoration: InputDecoration(
                    labelText: 'Bus Status*',
                    prefixIcon: const Icon(Icons.directions_transit),
                    border: const OutlineInputBorder(),
                    errorText: _fieldErrors['status'],
                  ),
                  items: const [
                    DropdownMenuItem(value: 'active', child: Text('Active')),
                    DropdownMenuItem(
                      value: 'inactive',
                      child: Text('Inactive'),
                    ),
                    DropdownMenuItem(
                      value: 'maintenance',
                      child: Text('Maintenance'),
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
                      return 'Please select a bus status';
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 24),

                SizedBox(
                  height: 50,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _saveBus,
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
                        : const Text('Save Bus'),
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

  Widget _buildMessageBanner(
    ThemeData theme, {
    required String message,
    required bool isError,
  }) {
    final color = isError ? theme.colorScheme.error : const Color(0xFF2E7D32);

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
          Icon(
            isError ? Icons.error_outline : Icons.check_circle_outline,
            color: color,
          ),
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
