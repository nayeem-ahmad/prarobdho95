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
  late bool _callingEnabledOnWeb;
  late bool _messagingEnabled;
  late bool _membersCanPost;
  late bool _feedActivityEnabled;
  late bool _activityNewMember;
  late bool _activityPhoto;
  late bool _activityPhotoOnUpdate;
  late bool _activityProfileUpdated;
  late bool _activityMilestones;
  late bool _activityNewMemberGrouped;
  late int _maxFeedColumns;
  late final TextEditingController _sideWidth;
  late final TextEditingController _twoColumnMin;
  late final TextEditingController _threeColumnMin;
  late final TextEditingController _feedbackVoteLimit;
  late final TextEditingController _groupWindow;
  late final TextEditingController _cooldownHours;
  late final TextEditingController _milestoneTotal;
  late final TextEditingController _milestoneDept;

  @override
  void initState() {
    super.initState();
    _callingEnabled = widget.settings.callingEnabled;
    _callingEnabledOnWeb = widget.settings.callingEnabledOnWeb;
    _messagingEnabled = widget.settings.messagingEnabled;
    _membersCanPost = widget.settings.membersCanPost;
    _feedActivityEnabled = widget.settings.feedActivityEnabled;
    _activityNewMember = widget.settings.activityNewMember;
    _activityPhoto = widget.settings.activityPhoto;
    _activityPhotoOnUpdate = widget.settings.activityPhotoOnUpdate;
    _activityProfileUpdated = widget.settings.activityProfileUpdated;
    _activityMilestones = widget.settings.activityMilestones;
    _activityNewMemberGrouped = widget.settings.activityNewMemberGrouped;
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
    _groupWindow = TextEditingController(
      text: widget.settings.activityGroupWindowHours.toString(),
    );
    _cooldownHours = TextEditingController(
      text: widget.settings.activityProfileCooldownHours.toString(),
    );
    _milestoneTotal = TextEditingController(
      text: widget.settings.activityMilestoneTotalStep.toString(),
    );
    _milestoneDept = TextEditingController(
      text: widget.settings.activityMilestoneDeptStep.toString(),
    );
  }

  @override
  void dispose() {
    _sideWidth.dispose();
    _twoColumnMin.dispose();
    _threeColumnMin.dispose();
    _feedbackVoteLimit.dispose();
    _groupWindow.dispose();
    _cooldownHours.dispose();
    _milestoneTotal.dispose();
    _milestoneDept.dispose();
    super.dispose();
  }

  void _save() {
    widget.onSave(
      AppSettings.fromMap({
        'callingEnabled': _callingEnabled,
        'callingEnabledOnWeb': _callingEnabledOnWeb,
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
        'feedActivityEnabled': _feedActivityEnabled,
        'activityNewMember': _activityNewMember,
        'activityPhoto': _activityPhoto,
        'activityPhotoOnUpdate': _activityPhotoOnUpdate,
        'activityProfileUpdated': _activityProfileUpdated,
        'activityMilestones': _activityMilestones,
        'activityNewMemberGrouped': _activityNewMemberGrouped,
        'activityGroupWindowHours': int.tryParse(_groupWindow.text) ??
            widget.settings.activityGroupWindowHours,
        'activityProfileCooldownHours': int.tryParse(_cooldownHours.text) ??
            widget.settings.activityProfileCooldownHours,
        'activityMilestoneTotalStep': int.tryParse(_milestoneTotal.text) ??
            widget.settings.activityMilestoneTotalStep,
        'activityMilestoneDeptStep': int.tryParse(_milestoneDept.text) ??
            widget.settings.activityMilestoneDeptStep,
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      cacheExtent: 4000,
      children: [
        const Padding(
          padding: EdgeInsets.only(bottom: 4),
          child: Text(
            'Voice & video calling',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
        SwitchListTile(
          key: const Key('settings-calling'),
          contentPadding: EdgeInsets.zero,
          title: const Text('On the app (Android & iOS)'),
          value: _callingEnabled,
          activeThumbColor: AppTheme.primaryColor,
          onChanged: (value) => setState(() => _callingEnabled = value),
        ),
        SwitchListTile(
          key: const Key('settings-calling-web'),
          contentPadding: EdgeInsets.zero,
          title: const Text('On the web'),
          subtitle: const Text('Includes browsers on phones.'),
          value: _callingEnabledOnWeb,
          activeThumbColor: AppTheme.primaryColor,
          onChanged: (value) => setState(() => _callingEnabledOnWeb = value),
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
          'Feed activity',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: AppTheme.primaryColor,
              ),
        ),
        SwitchListTile(
          key: const Key('settings-feed-activity'),
          contentPadding: EdgeInsets.zero,
          title: const Text('Auto activity updates'),
          value: _feedActivityEnabled,
          activeThumbColor: AppTheme.primaryColor,
          onChanged: (value) => setState(() => _feedActivityEnabled = value),
        ),
        SwitchListTile(
          key: const Key('settings-activity-joined'),
          contentPadding: EdgeInsets.zero,
          title: const Text('New member joined'),
          value: _activityNewMember,
          activeThumbColor: AppTheme.primaryColor,
          onChanged: (value) => setState(() => _activityNewMember = value),
        ),
        SwitchListTile(
          key: const Key('settings-activity-joined-grouped'),
          contentPadding: EdgeInsets.zero,
          title: const Text('Group new member cards'),
          value: _activityNewMemberGrouped,
          activeThumbColor: AppTheme.primaryColor,
          onChanged: (value) =>
              setState(() => _activityNewMemberGrouped = value),
        ),
        if (_activityNewMemberGrouped)
          _numberField(
            key: const Key('settings-activity-group-window'),
            label: 'Group window (hours)',
            controller: _groupWindow,
          ),
        SwitchListTile(
          key: const Key('settings-activity-photo'),
          contentPadding: EdgeInsets.zero,
          title: const Text('Profile photo added'),
          value: _activityPhoto,
          activeThumbColor: AppTheme.primaryColor,
          onChanged: (value) => setState(() => _activityPhoto = value),
        ),
        if (_activityPhoto)
          SwitchListTile(
            key: const Key('settings-activity-photo-on-update'),
            contentPadding: EdgeInsets.zero,
            title: const Text('Also on photo update'),
            value: _activityPhotoOnUpdate,
            activeThumbColor: AppTheme.primaryColor,
            onChanged: (value) =>
                setState(() => _activityPhotoOnUpdate = value),
          ),
        SwitchListTile(
          key: const Key('settings-activity-updated'),
          contentPadding: EdgeInsets.zero,
          title: const Text('Profile updated'),
          value: _activityProfileUpdated,
          activeThumbColor: AppTheme.primaryColor,
          onChanged: (value) =>
              setState(() => _activityProfileUpdated = value),
        ),
        if (_activityProfileUpdated)
          _numberField(
            key: const Key('settings-activity-cooldown'),
            label: 'Cooldown (hours)',
            controller: _cooldownHours,
          ),
        SwitchListTile(
          key: const Key('settings-activity-milestones'),
          contentPadding: EdgeInsets.zero,
          title: const Text('Member milestones'),
          value: _activityMilestones,
          activeThumbColor: AppTheme.primaryColor,
          onChanged: (value) => setState(() => _activityMilestones = value),
        ),
        if (_activityMilestones) ...[
          _numberField(
            key: const Key('settings-activity-milestone-total'),
            label: 'Total members every',
            controller: _milestoneTotal,
          ),
          _numberField(
            key: const Key('settings-activity-milestone-dept'),
            label: 'Department members every',
            controller: _milestoneDept,
          ),
        ],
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
