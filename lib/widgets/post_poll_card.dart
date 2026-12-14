import 'package:flutter/material.dart';
import '../models/poll.dart';
import '../theme/app_theme.dart';
import 'post_date_time_field.dart';

class PostPollCard extends StatefulWidget {
  final Poll poll;
  final String currentUserUid;
  final bool canManage;
  final ValueChanged<String> onVote;
  final ValueChanged<String> onAddOption;
  final VoidCallback? onClose;
  final Future<List<String>> Function(List<String> uids)? resolveNames;

  const PostPollCard({
    super.key,
    required this.poll,
    required this.currentUserUid,
    required this.canManage,
    required this.onVote,
    required this.onAddOption,
    this.onClose,
    this.resolveNames,
  });

  @override
  State<PostPollCard> createState() => _PostPollCardState();
}

class _PostPollCardState extends State<PostPollCard> {
  final _addController = TextEditingController();
  String? _expandedOptionId;
  late Poll _poll;

  @override
  void initState() {
    super.initState();
    _poll = widget.poll;
  }

  @override
  void didUpdateWidget(PostPollCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.poll, widget.poll)) {
      _poll = widget.poll;
    }
  }

  @override
  void dispose() {
    _addController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final poll = _poll;
    final closed = poll.isClosed();
    final selected = poll.selectedOptionIds(widget.currentUserUid);
    final votesLabel =
        '${poll.voterCount} ${poll.voterCount == 1 ? 'vote' : 'votes'}';
    final canAdd = !closed &&
        (poll.allowAddOptions || widget.canManage) &&
        poll.options.length < Poll.maxOptions;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.primaryLighter,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.primaryLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Icon(Icons.poll_outlined, size: 18, color: AppTheme.primaryColor),
              Text(
                votesLabel,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              if (poll.allowMultiple)
                Text(
                  'Multiple choice',
                  style: TextStyle(fontSize: 12, color: Colors.grey[700]),
                ),
              if (closed)
                Text(
                  'Voting closed',
                  style: TextStyle(fontSize: 12, color: Colors.grey[700]),
                )
              else if (poll.closesAt != null)
                Text(
                  'Closes ${PostDateTimeField.formatValue(poll.closesAt!)}',
                  style: TextStyle(fontSize: 12, color: Colors.grey[700]),
                ),
            ],
          ),
          const SizedBox(height: 12),
          for (final option in poll.options) ...[
            _OptionRow(
              option: option,
              share: poll.shareOf(option.id),
              selected: selected.contains(option.id),
              closed: closed,
              onTap: closed ? null : () => _handleVote(option.id),
              onShowVoters: option.voterUids.isEmpty
                  ? null
                  : () => setState(() {
                        _expandedOptionId =
                            _expandedOptionId == option.id ? null : option.id;
                      }),
            ),
            if (_expandedOptionId == option.id)
              _VoterNames(
                uids: option.voterUids,
                resolveNames: widget.resolveNames,
              ),
            const SizedBox(height: 8),
          ],
          if (canAdd) ...[
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _addController,
                    decoration: const InputDecoration(
                      hintText: 'Add an option',
                      isDense: true,
                      border: OutlineInputBorder(),
                    ),
                    textCapitalization: TextCapitalization.sentences,
                    onSubmitted: _submitOption,
                  ),
                ),
                const SizedBox(width: 8),
                TextButton(
                  onPressed: () => _submitOption(_addController.text),
                  child: const Text('Add'),
                ),
              ],
            ),
            const SizedBox(height: 4),
          ],
          if (widget.canManage && !closed && widget.onClose != null)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: () {
                  setState(() => _poll = _poll.close());
                  widget.onClose!();
                },
                child: const Text('Close poll'),
              ),
            ),
        ],
      ),
    );
  }

  void _handleVote(String optionId) {
    try {
      final next = _poll.vote(uid: widget.currentUserUid, optionId: optionId);
      setState(() => _poll = next);
      widget.onVote(optionId);
    } on StateError {
      return;
    } on ArgumentError {
      return;
    }
  }

  void _submitOption(String value) {
    final text = value.trim();
    if (text.isEmpty) return;
    try {
      final next = _poll.addOption(
        uid: widget.currentUserUid,
        text: text,
        id: Poll.newOptionId(),
        authorOverride: widget.canManage,
      );
      setState(() => _poll = next);
      widget.onAddOption(text);
      _addController.clear();
    } catch (_) {
      return;
    }
  }
}

class _OptionRow extends StatelessWidget {
  final PollOption option;
  final double share;
  final bool selected;
  final bool closed;
  final VoidCallback? onTap;
  final VoidCallback? onShowVoters;

  const _OptionRow({
    required this.option,
    required this.share,
    required this.selected,
    required this.closed,
    required this.onTap,
    required this.onShowVoters,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Stack(
          children: [
            Positioned.fill(
              child: Align(
                alignment: Alignment.centerLeft,
                child: FractionallySizedBox(
                  widthFactor: share,
                  child: Container(
                    decoration: BoxDecoration(
                      color: selected
                          ? AppTheme.primaryColor.withValues(alpha: 0.22)
                          : AppTheme.primaryLight,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                children: [
                  Icon(
                    selected
                        ? Icons.check_circle
                        : (closed
                            ? Icons.circle_outlined
                            : Icons.radio_button_unchecked),
                    size: 18,
                    color: selected ? AppTheme.primaryColor : Colors.grey[600],
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      option.text,
                      style: TextStyle(
                        fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                      ),
                    ),
                  ),
                  if (onShowVoters != null)
                    InkWell(
                      onTap: onShowVoters,
                      child: Padding(
                        padding: const EdgeInsets.only(left: 8),
                        child: Text(
                          '${option.voterUids.length}',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: Colors.grey[800],
                          ),
                        ),
                      ),
                    )
                  else
                    Text(
                      '${option.voterUids.length}',
                      style: TextStyle(color: Colors.grey[700]),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _VoterNames extends StatelessWidget {
  final List<String> uids;
  final Future<List<String>> Function(List<String> uids)? resolveNames;

  const _VoterNames({required this.uids, required this.resolveNames});

  @override
  Widget build(BuildContext context) {
    if (resolveNames == null) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 4),
        child: Text(
          uids.join(', '),
          style: TextStyle(fontSize: 12, color: Colors.grey[700]),
        ),
      );
    }
    return FutureBuilder<List<String>>(
      future: resolveNames!(uids),
      builder: (context, snapshot) {
        final names = snapshot.data ?? uids;
        return Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 4),
          child: Text(
            names.join(', '),
            style: TextStyle(fontSize: 12, color: Colors.grey[700]),
          ),
        );
      },
    );
  }
}
