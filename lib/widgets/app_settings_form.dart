import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/app_settings.dart';
import '../theme/app_theme.dart';

class AppSettingsForm extends StatefulWidget {
  final AppSettings settings;
  final ValueChanged<AppSettings> onSave;

  const AppSettingsForm({
    super.key,
    required this.settings,
    required this.onSave,
  });

  @override
  State<AppSettingsForm> createState() => _AppSettingsFormState();
}

class _AppSettingsFormState extends State<AppSettingsForm> {
  late bool _callingEnabled;
  late bool _messagingEnabled;
  late bool _membersCanPost;
  late int _maxFeedColumns;
  late final TextEditingController _sideWidth;
  late final TextEditingController _twoColumnMin;
  late final TextEditingController _threeColumnMin;
  late final TextEditingController _feedbackVoteLimit;

  @override
  void initState() {
    super.initState();
    _callingEnabled = widget.settings.callingEnabled;
    _messagingEnabled = widget.settings.messagingEnabled;
    _membersCanPost = widget.settings.membersCanPost;
    _maxFeedColumns = widget.settings.maxFeedColumns;
    _sideWidth = TextEditingController(
      text: widget.settings.sideColumnWidth.round().toString(),
    );
    _twoColumnMin = TextEditingController(
      text: widget.settings.twoColumnMinWindowWidth.round().toString(),
    );
    _threeColumnMin = TextEditingController(
      text: widget.settings.threeColumnMinWindowWidth.round().toString(),
    );
    _feedbackVoteLimit = TextEditingController(
      text: widget.settings.feedbackVoteLimit.toString(),
    );
  }

  @override
  void dispose() {
    _sideWidth.dispose();
    _twoColumnMin.dispose();
    _threeColumnMin.dispose();
    _feedbackVoteLimit.dispose();
    super.dispose();
  }

  void _save() {
    widget.onSave(
      AppSettings.fromMap({
        'callingEnabled': _callingEnabled,
        'messagingEnabled': _messagingEnabled,
        'membersCanPost': _membersCanPost,
        'sideColumnWidth': double.tryParse(_sideWidth.text) ??
            widget.settings.sideColumnWidth,
        'twoColumnMinWindowWidth': double.tryParse(_twoColumnMin.text) ??
            widget.settings.twoColumnMinWindowWidth,
        'maxFeedColumns': _maxFeedColumns,
        'threeColumnMinWindowWidth': double.tryParse(_threeColumnMin.text) ??
            widget.settings.threeColumnMinWindowWidth,
        'feedbackVoteLimit': int.tryParse(_feedbackVoteLimit.text) ??
            widget.settings.feedbackVoteLimit,
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      children: [
        SwitchListTile(
          key: const Key('settings-calling'),
          contentPadding: EdgeInsets.zero,
          title: const Text('Voice & video calling'),
          value: _callingEnabled,
          activeThumbColor: AppTheme.primaryColor,
          onChanged: (value) => setState(() => _callingEnabled = value),
        ),
        SwitchListTile(
          key: const Key('settings-messaging'),
          contentPadding: EdgeInsets.zero,
          title: const Text('Messaging'),
          value: _messagingEnabled,
          activeThumbColor: AppTheme.primaryColor,
          onChanged: (value) => setState(() => _messagingEnabled = value),
        ),
        SwitchListTile(
          key: const Key('settings-members-can-post'),
          contentPadding: EdgeInsets.zero,
          title: const Text('Members can create posts'),
          value: _membersCanPost,
          activeThumbColor: AppTheme.primaryColor,
          onChanged: (value) => setState(() => _membersCanPost = value),
        ),
        _numberField(
          key: const Key('settings-feedback-vote-limit'),
          label: 'Feedback votes per member',
          controller: _feedbackVoteLimit,
        ),
        const SizedBox(height: 16),
        Text(
          'Home columns',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: AppTheme.primaryColor,
              ),
        ),
        const SizedBox(height: 12),
        _numberField(
          key: const Key('settings-side-width'),
          label: 'Side width',
          controller: _sideWidth,
        ),
        _numberField(
          key: const Key('settings-two-column-min'),
          label: 'Second column from',
          controller: _twoColumnMin,
        ),
        const SizedBox(height: 8),
        const Text('Max post columns'),
        const SizedBox(height: 8),
        SegmentedButton<int>(
          key: const Key('settings-max-columns'),
          segments: const [
            ButtonSegment(value: 1, label: Text('1')),
            ButtonSegment(value: 2, label: Text('2')),
            ButtonSegment(value: 3, label: Text('3')),
          ],
          selected: {_maxFeedColumns},
          onSelectionChanged: (value) {
            setState(() => _maxFeedColumns = value.first);
          },
        ),
        if (_maxFeedColumns >= 3)
          _numberField(
            key: const Key('settings-three-column-min'),
            label: 'Third column from',
            controller: _threeColumnMin,
          ),
        const SizedBox(height: 24),
        FilledButton(
          key: const Key('settings-save'),
          onPressed: _save,
          child: const Text('Save'),
        ),
      ],
    );
  }

  Widget _numberField({
    required Key key,
    required String label,
    required TextEditingController controller,
  }) {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: TextField(
        key: key,
        controller: controller,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
        ),
      ),
    );
  }
}
