import 'package:flutter/material.dart';

import '../../services/admin_management_service.dart';
import '../../services/api_service.dart';
import '../../utils/app_routes.dart';
import '../../utils/route_validators.dart';

class AddRouteScreen extends StatefulWidget {
  const AddRouteScreen({super.key, this.adminService});

  /// Optional injected service (used by tests).
  final AdminManagementService? adminService;

  @override
  State<AddRouteScreen> createState() => _AddRouteScreenState();
}

class _AddRouteScreenState extends State<AddRouteScreen> {
  static const Set<String> _knownErrorFields = {
    'route_name',
    'route_code',
    'start_location',
    'end_location',
    'description',
    'status',
  };

  late final AdminManagementService _service =
      widget.adminService ?? AdminManagementService();

  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _codeController = TextEditingController();
  final _startController = TextEditingController();
  final _endController = TextEditingController();
  final _descriptionController = TextEditingController();

  String _selectedStatus = 'active';
  bool _isLoading = false;
  String? _errorMessage;
  Map<String, String> _fieldErrors = const <String, String>{};

  @override
  void dispose() {
    _nameController.dispose();
    _codeController.dispose();
    _startController.dispose();
    _endController.dispose();
    _descriptionController.dispose();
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

  String? _validateDestination(String? value) {
    final destination = value?.trim() ?? '';
    if (destination.isEmpty) {
      return 'Destination is required';
    }
    if (destination.length > 150) {
      return 'Destination must not exceed 150 characters';
    }
    if (destination.toLowerCase() ==
        _startController.text.trim().toLowerCase()) {
      return 'Destination must be different from starting point';
    }
    return null;
  }

  Future<void> _saveRoute() async {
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
      final route = await _service.createRoute(
        routeName: _nameController.text.trim(),
        routeCode: _codeController.text.trim(),
        startLocation: _startController.text.trim(),
        endLocation: _endController.text.trim(),
        description: _descriptionController.text.trim(),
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
            content: Text('Route "${route.routeLabel}" created successfully.'),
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
          ? 'Failed to add route. Please try again.'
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
        _errorMessage = 'Failed to add route. Please try again.';
      });
    }
  }

  void _redirectToLogin() {
    if (!mounted) return;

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
        title: const Text('Add Route'),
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
                    labelText: 'Route Name*',
                    hintText: 'e.g. Vijayawada to Guntur Express',
                    prefixIcon: const Icon(Icons.route_outlined),
                    border: const OutlineInputBorder(),
                    errorText: _fieldErrors['route_name'],
                  ),
                  validator: RouteValidators.validateRouteName,
                  onChanged: (_) => _clearServerErrors(),
                  textInputAction: TextInputAction.next,
                ),

                const SizedBox(height: 16),

                TextFormField(
                  controller: _codeController,
                  enabled: !_isLoading,
                  textCapitalization: TextCapitalization.characters,
                  decoration: InputDecoration(
                    labelText: 'Route Code*',
                    hintText: 'e.g. RTE-VJA-GNT',
                    prefixIcon: const Icon(Icons.confirmation_number_outlined),
                    border: const OutlineInputBorder(),
                    errorText: _fieldErrors['route_code'],
                  ),
                  validator: RouteValidators.validateRouteCode,
                  onChanged: (_) => _clearServerErrors(),
                  textInputAction: TextInputAction.next,
                ),

                const SizedBox(height: 16),

                TextFormField(
                  controller: _startController,
                  enabled: !_isLoading,
                  decoration: InputDecoration(
                    labelText: 'Starting Point*',
                    hintText: 'e.g. Vijayawada',
                    prefixIcon: const Icon(Icons.trip_origin),
                    border: const OutlineInputBorder(),
                    errorText: _fieldErrors['start_location'],
                  ),
                  validator: (value) => RouteValidators.validateRouteLocation(
                    value,
                    fieldName: 'Starting point',
                  ),
                  onChanged: (_) {
                    _clearServerErrors();
                  },
                  textInputAction: TextInputAction.next,
                ),

                const SizedBox(height: 16),

                TextFormField(
                  controller: _endController,
                  enabled: !_isLoading,
                  decoration: InputDecoration(
                    labelText: 'Destination*',
                    hintText: 'e.g. Guntur',
                    prefixIcon: const Icon(Icons.location_on_outlined),
                    border: const OutlineInputBorder(),
                    errorText: _fieldErrors['end_location'],
                  ),
                  validator: _validateDestination,
                  onChanged: (_) => _clearServerErrors(),
                  textInputAction: TextInputAction.next,
                ),

                const SizedBox(height: 16),

                TextFormField(
                  controller: _descriptionController,
                  enabled: !_isLoading,
                  maxLines: 3,
                  decoration: InputDecoration(
                    labelText: 'Description (Optional)',
                    hintText: 'Additional route notes',
                    prefixIcon: const Icon(Icons.notes_outlined),
                    border: const OutlineInputBorder(),
                    errorText: _fieldErrors['description'],
                  ),
                  validator: RouteValidators.validateRouteDescription,
                  onChanged: (_) => _clearServerErrors(),
                ),

                const SizedBox(height: 16),

                DropdownButtonFormField<String>(
                  value: _selectedStatus,
                  decoration: InputDecoration(
                    labelText: 'Route Status*',
                    prefixIcon: const Icon(Icons.toggle_on_outlined),
                    border: const OutlineInputBorder(),
                    errorText: _fieldErrors['status'],
                  ),
                  items: const [
                    DropdownMenuItem(value: 'active', child: Text('Active')),
                    DropdownMenuItem(
                      value: 'inactive',
                      child: Text('Inactive'),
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
                      return 'Please select a route status';
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 24),

                SizedBox(
                  height: 50,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _saveRoute,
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
                        : const Text('Save Route'),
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
