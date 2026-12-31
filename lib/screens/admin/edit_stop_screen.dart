import 'package:flutter/material.dart';

import '../../models/bus_route.dart';
import '../../models/route_stop.dart';
import '../../services/admin_management_service.dart';
import '../../services/api_service.dart';
import '../../utils/app_routes.dart';
import '../../utils/route_validators.dart';

class EditStopScreen extends StatefulWidget {
  const EditStopScreen({
    super.key,
    this.route,
    this.routeId,
    this.stop,
    this.stopId,
    this.adminService,
  });

  final BusRoute? route;
  final int? routeId;
  final RouteStop? stop;
  final int? stopId;

  /// Optional injected service (used by tests).
  final AdminManagementService? adminService;

  @override
  State<EditStopScreen> createState() => _EditStopScreenState();
}

class _EditStopScreenState extends State<EditStopScreen> {
  static const Set<String> _knownErrorFields = {
    'stop_name',
    'location',
    'stop_order',
    'pickup_available',
    'drop_available',
    'arrival_time',
  };

  late final AdminManagementService _service =
      widget.adminService ?? AdminManagementService();

  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _locationController = TextEditingController();
  final _orderController = TextEditingController();

  bool _pickupAvailable = true;
  bool _dropAvailable = true;
  int? _resolvedRouteId;
  int? _resolvedStopId;
  String _resolvedRouteName = '';
  bool _didInitialize = false;
  bool _isLoadingStop = false;
  bool _isSaving = false;
  String? _loadError;
  String? _errorMessage;
  Map<String, String> _fieldErrors = const <String, String>{};

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_didInitialize) return;
    _didInitialize = true;

    var route = widget.route;
    var stop = widget.stop;
    int? routeId = widget.routeId;
    int? stopId = widget.stopId;

    if (route == null && stop == null && routeId == null && stopId == null) {
      final arguments = ModalRoute.of(context)?.settings.arguments;

      if (arguments is RouteStop) {
        stop = arguments;
      } else if (arguments is Map) {
        final argRoute = arguments['route'];
        if (argRoute is BusRoute) {
          route = argRoute;
        }
        final argStop = arguments['stop'];
        if (argStop is RouteStop) {
          stop = argStop;
        }
        final rawRouteId = arguments['routeId'] ?? arguments['id'];
        if (rawRouteId is int) {
          routeId = rawRouteId;
        } else if (rawRouteId is String) {
          routeId = int.tryParse(rawRouteId);
        }
        final rawStopId = arguments['stopId'];
        if (rawStopId is int) {
          stopId = rawStopId;
        } else if (rawStopId is String) {
          stopId = int.tryParse(rawStopId);
        }
      }
    }

    if (stop != null) {
      _resolvedRouteId = route?.id ?? stop.routeId;
      _resolvedStopId = stop.stopId;
      _resolvedRouteName = route?.routeLabel ?? 'Route #$_resolvedRouteId';
      _populateForm(stop);
      return;
    }

    if (stopId != null && stopId > 0) {
      _resolvedStopId = stopId;
      _resolvedRouteName = route?.routeLabel ?? 'Route #${routeId ?? ''}';

      final resolvedRouteId = route?.id ?? routeId;
      if (resolvedRouteId != null && resolvedRouteId > 0) {
        _resolvedRouteId = resolvedRouteId;
        _isLoadingStop = true;
        _fetchStop(resolvedRouteId, stopId);
        return;
      }
    }

    _loadError =
        'No stop selected. Please return to the route stops and try again.';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _locationController.dispose();
    _orderController.dispose();
    super.dispose();
  }

  void _populateForm(RouteStop stop) {
    _nameController.text = stop.stopName;
    _locationController.text = stop.location ?? '';
    _orderController.text = stop.stopOrder.toString();
    _pickupAvailable = stop.pickupAvailable;
    _dropAvailable = stop.dropAvailable;
  }

  Future<void> _fetchStop(int routeId, int stopId) async {
    try {
      final stops = await _service.fetchRouteStops(routeId);
      RouteStop? found;
      for (final stop in stops) {
        if (stop.stopId == stopId) {
          found = stop;
          break;
        }
      }

      if (!mounted) return;

      if (found == null) {
        setState(() {
          _isLoadingStop = false;
          _loadError = 'Stop not found on this route.';
        });
        return;
      }

      setState(() {
        _populateForm(found!);
        _isLoadingStop = false;
        _loadError = null;
      });
    } on ApiException catch (error) {
      if (!mounted) return;

      if (error.statusCode == 401 || error.statusCode == 403) {
        _redirectToLogin();
        return;
      }

      setState(() {
        _isLoadingStop = false;
        _loadError = error.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoadingStop = false;
        _loadError = 'Unable to load stop details. Please try again.';
      });
    }
  }

  void _retryLoadStop() {
    final routeId = _resolvedRouteId;
    final stopId = _resolvedStopId;
    if (routeId == null || stopId == null) return;

    setState(() {
      _isLoadingStop = true;
      _loadError = null;
    });
    _fetchStop(routeId, stopId);
  }

  void _clearServerErrors() {
    if (_errorMessage != null || _fieldErrors.isNotEmpty) {
      setState(() {
        _errorMessage = null;
        _fieldErrors = const <String, String>{};
      });
    }
  }

  Future<void> _saveChanges() async {
    if (_isSaving) return;

    final routeId = _resolvedRouteId;
    final stopId = _resolvedStopId;
    if (routeId == null || stopId == null) {
      setState(() {
        _errorMessage = 'No stop selected. Please return to route stops.';
      });
      return;
    }

    FocusScope.of(context).unfocus();
    _clearServerErrors();

    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      final stop = await _service.updateRouteStop(
        routeId,
        stopId,
        stopName: _nameController.text.trim(),
        location: _locationController.text.trim(),
        stopOrder: int.parse(_orderController.text.trim()),
        pickupAvailable: _pickupAvailable,
        dropAvailable: _dropAvailable,
      );

      if (!mounted) return;

      setState(() {
        _isSaving = false;
        _populateForm(stop);
      });

      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('Stop "${stop.stopName}" updated successfully.'),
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
          ? 'Failed to update stop. Please try again.'
          : error.message;

      setState(() {
        _isSaving = false;
        _fieldErrors = fieldErrors;
        _errorMessage = otherMessages.isEmpty
            ? baseMessage
            : '$baseMessage $otherMessages';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _errorMessage = 'Failed to update stop. Please try again.';
      });
    }
  }

  void _redirectToLogin() {
    if (!mounted) return;

    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);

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
    return Scaffold(
      appBar: AppBar(title: const Text('Edit Stop')),
      body: SafeArea(child: _buildBody(context)),
    );
  }

  Widget _buildBody(BuildContext context) {
    if (_isLoadingStop) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 14),
            Text('Loading stop details...'),
          ],
        ),
      );
    }

    if (_loadError != null) {
      final theme = Theme.of(context);

      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.error_outline,
                size: 56,
                color: theme.colorScheme.error,
              ),
              const SizedBox(height: 16),
              Text(
                'Unable to Load Stop',
                style: theme.textTheme.titleLarge?.copyWith(fontSize: 20),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 10),
              Text(_loadError!, textAlign: TextAlign.center),
              const SizedBox(height: 20),
              if (_resolvedRouteId != null && _resolvedStopId != null)
                ElevatedButton.icon(
                  onPressed: _retryLoadStop,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Retry'),
                ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => Navigator.maybePop(context),
                child: const Text('Back to Route Stops'),
              ),
            ],
          ),
        ),
      );
    }

    return _buildForm(context);
  }

  Widget _buildForm(BuildContext context) {
    final theme = Theme.of(context);
    final isDisabled = _isSaving;

    return SingleChildScrollView(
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

            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: theme.colorScheme.surface,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: theme.colorScheme.primary.withValues(alpha: 0.25),
                ),
              ),
              child: Row(
                children: [
                  Icon(Icons.route_outlined, color: theme.colorScheme.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Route: $_resolvedRouteName',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            TextFormField(
              controller: _nameController,
              enabled: !isDisabled,
              decoration: InputDecoration(
                labelText: 'Stop Name*',
                prefixIcon: const Icon(Icons.place_outlined),
                border: const OutlineInputBorder(),
                errorText: _fieldErrors['stop_name'],
              ),
              validator: RouteValidators.validateStopName,
              onChanged: (_) => _clearServerErrors(),
              textInputAction: TextInputAction.next,
            ),

            const SizedBox(height: 16),

            TextFormField(
              controller: _locationController,
              enabled: !isDisabled,
              decoration: InputDecoration(
                labelText: 'Stop Location / Address*',
                prefixIcon: const Icon(Icons.location_on_outlined),
                border: const OutlineInputBorder(),
                errorText: _fieldErrors['location'],
              ),
              validator: RouteValidators.validateStopLocation,
              onChanged: (_) => _clearServerErrors(),
              textInputAction: TextInputAction.next,
            ),

            const SizedBox(height: 16),

            TextFormField(
              controller: _orderController,
              enabled: !isDisabled,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: false,
              ),
              decoration: InputDecoration(
                labelText: 'Stop Order (Sequence)*',
                hintText: 'e.g. 1',
                prefixIcon: const Icon(Icons.format_list_numbered),
                border: const OutlineInputBorder(),
                errorText: _fieldErrors['stop_order'],
              ),
              validator: RouteValidators.validateStopOrder,
              onChanged: (_) => _clearServerErrors(),
              textInputAction: TextInputAction.done,
            ),

            const SizedBox(height: 16),

            Card(
              margin: EdgeInsets.zero,
              child: Column(
                children: [
                  SwitchListTile(
                    title: const Text('Pickup Point Available'),
                    subtitle: const Text(
                      'Allow employees to board at this stop',
                    ),
                    secondary: const Icon(Icons.person_pin_circle_outlined),
                    value: _pickupAvailable,
                    onChanged: isDisabled
                        ? null
                        : (value) {
                            setState(() {
                              _pickupAvailable = value;
                            });
                            _clearServerErrors();
                          },
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    title: const Text('Drop Point Available'),
                    subtitle: const Text(
                      'Allow employees to alight at this stop',
                    ),
                    secondary: const Icon(Icons.where_to_vote_outlined),
                    value: _dropAvailable,
                    onChanged: isDisabled
                        ? null
                        : (value) {
                            setState(() {
                              _dropAvailable = value;
                            });
                            _clearServerErrors();
                          },
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            SizedBox(
              height: 50,
              child: ElevatedButton(
                onPressed: isDisabled ? null : _saveChanges,
                style: ElevatedButton.styleFrom(
                  backgroundColor: theme.colorScheme.primary,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: theme.colorScheme.primary.withValues(
                    alpha: 0.55,
                  ),
                  disabledForegroundColor: Colors.white,
                ),
                child: isDisabled
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          valueColor: AlwaysStoppedAnimation(Colors.white),
                        ),
                      )
                    : const Text('Save Changes'),
              ),
            ),

            const SizedBox(height: 12),

            SizedBox(
              height: 50,
              child: OutlinedButton(
                onPressed: isDisabled ? null : _cancel,
                child: const Text('Cancel'),
              ),
            ),
          ],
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
