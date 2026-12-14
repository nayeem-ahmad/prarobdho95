import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../constants/profile_constants.dart';
import '../models/membership_access.dart';
import '../theme/app_theme.dart';

class MembershipRegistrationScreen extends StatefulWidget {
  const MembershipRegistrationScreen({
    super.key,
    this.initialName,
    this.initialStudentId,
    this.initialDepartment,
    this.rejectionReason,
    this.onSubmit,
    this.onSignOut,
  });

  final String? initialName;
  final String? initialStudentId;
  final String? initialDepartment;
  final String? rejectionReason;
  final Future<void> Function({
    required String studentId,
    required String displayName,
    required String department,
  })? onSubmit;
  final VoidCallback? onSignOut;

  @override
  State<MembershipRegistrationScreen> createState() =>
      _MembershipRegistrationScreenState();
}

class _MembershipRegistrationScreenState
    extends State<MembershipRegistrationScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _studentIdController;
  late final TextEditingController _nameController;
  String? _department;
  bool _submitting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _studentIdController =
        TextEditingController(text: widget.initialStudentId ?? '');
    _nameController = TextEditingController(text: widget.initialName ?? '');
    _department = ProfileConstants.matchDepartment(widget.initialDepartment);
  }

  @override
  void dispose() {
    _studentIdController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _error = null;
    });
    final validation = MembershipAccess.validateRegistration(
      studentId: _studentIdController.text,
      displayName: _nameController.text,
      department: _department,
    );
    _formKey.currentState?.validate();
    if (validation != null) {
      return;
    }
    if (widget.onSubmit == null) {
      return;
    }
    setState(() {
      _submitting = true;
    });
    try {
      await widget.onSubmit!(
        studentId: _studentIdController.text.trim(),
        displayName: _nameController.text.trim(),
        department: _department!,
      );
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _submitting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final rejected = widget.rejectionReason != null &&
        widget.rejectionReason!.trim().isNotEmpty;

    return Scaffold(
      backgroundColor: AppTheme.primaryLighter,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Material(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                child: Container(
                  padding: const EdgeInsets.fromLTRB(28, 32, 28, 28),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: AppTheme.primaryLight),
                  ),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Join Prarobdho 95',
                          textAlign: TextAlign.center,
                          style: textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: AppTheme.primaryColor,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          rejected
                              ? 'Your request was not approved. Update your details and submit again.'
                              : 'Tell us who you are. An admin will approve access to the portal.',
                          textAlign: TextAlign.center,
                          style: textTheme.bodyMedium?.copyWith(
                            color: const Color(0xFF44403C),
                            height: 1.4,
                          ),
                        ),
                        if (rejected) ...[
                          const SizedBox(height: 12),
                          Text(
                            widget.rejectionReason!,
                            textAlign: TextAlign.center,
                            style: textTheme.bodySmall?.copyWith(
                              color: AppTheme.primaryColor,
                            ),
                          ),
                        ],
                        const SizedBox(height: 24),
                        TextFormField(
                          controller: _studentIdController,
                          textInputAction: TextInputAction.next,
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                            LengthLimitingTextInputFormatter(7),
                          ],
                          decoration: const InputDecoration(
                            labelText: 'Student ID',
                            hintText: '95xxxxx',
                            helperText: '7 digits, starting with 95',
                            prefixIcon: Icon(Icons.badge_outlined),
                          ),
                          validator: (value) =>
                              MembershipAccess.validateStudentId(value ?? ''),
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _nameController,
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                            labelText: 'Name',
                            prefixIcon: Icon(Icons.person_outline),
                          ),
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Enter your name';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),
                        DropdownButtonFormField<String>(
                          value: _department,
                          decoration: const InputDecoration(
                            labelText: 'Department',
                            prefixIcon: Icon(Icons.school_outlined),
                          ),
                          items: ProfileConstants.departments
                              .map(
                                (dept) => DropdownMenuItem(
                                  value: dept,
                                  child: Text(dept),
                                ),
                              )
                              .toList(),
                          onChanged: _submitting
                              ? null
                              : (value) {
                                  setState(() {
                                    _department = value;
                                  });
                                },
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Select your department';
                            }
                            return null;
                          },
                        ),
                        if (_error != null) ...[
                          const SizedBox(height: 16),
                          Text(
                            _error!,
                            textAlign: TextAlign.center,
                            style: textTheme.bodySmall?.copyWith(
                              color: AppTheme.primaryColor,
                            ),
                          ),
                        ],
                        const SizedBox(height: 28),
                        SizedBox(
                          height: 52,
                          child: ElevatedButton(
                            onPressed: _submitting ? null : _submit,
                            child: _submitting
                                ? const SizedBox(
                                    height: 22,
                                    width: 22,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.5,
                                    ),
                                  )
                                : const Text('Submit for approval'),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextButton(
                          onPressed: _submitting ? null : widget.onSignOut,
                          child: const Text('Sign out'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
