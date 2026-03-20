import 'package:flutter/material.dart';

import 'message_details_page.dart';
import 'message_form_page.dart';
import '../../shared/widgets/section_panel.dart';

class MessagingPage extends StatelessWidget {
  const MessagingPage({super.key});

  void _openMessageForm(BuildContext context) {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const MessageFormPage()));
  }

  void _openMessageDetails(BuildContext context, _Channel channel) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => MessageDetailsPage(
          channelName: channel.name,
          subject: channel.subject,
          body: channel.preview,
          sender: channel.sender,
          sentAt: channel.sentAt,
        ),
      ),
    );
  }

  void _showFilterSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 6, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                Text(
                  'Filters',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                ),
                SizedBox(height: 12),
                _FilterOption(title: 'All messages'),
                _FilterOption(title: 'Unread'),
                _FilterOption(title: 'Today'),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    const channels = [
      _Channel(
        name: 'District Pastors',
        subject: 'April leadership summit roster',
        preview: 'Confirming the April leadership summit roster.',
        sender: 'Admin Office',
        sentAt: 'Today, 8:30 AM',
        unread: 12,
      ),
      _Channel(
        name: 'Area Secretaries',
        subject: 'Attendance sheet reminder',
        preview: 'Please update the center attendance sheets today.',
        sender: 'National Secretariat',
        sentAt: 'Yesterday, 4:05 PM',
        unread: 5,
      ),
      _Channel(
        name: 'Youth Leaders',
        subject: 'Weekend campaign assets',
        preview: 'Post assets are ready for the weekend campaign.',
        sender: 'Media Team',
        sentAt: 'Monday, 10:15 AM',
        unread: 0,
      ),
    ];

    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFF9FAFB), Color(0xFFF2F4F7)],
        ),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 18, 24, 120),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1100),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Messaging', style: theme.textTheme.headlineMedium),
                const SizedBox(height: 8),
                Text(
                  'Coordinate ministry teams and church officers with organized conversations.',
                  style: theme.textTheme.bodyLarge,
                ),
                const SizedBox(height: 24),
                Align(
                  alignment: Alignment.centerRight,
                  child: ElevatedButton.icon(
                    onPressed: () => _openMessageForm(context),
                    icon: const Icon(Icons.send_rounded),
                    label: const Text('Send a Message'),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    const Expanded(
                      child: TextField(
                        decoration: InputDecoration(
                          prefixIcon: Icon(Icons.search),
                          hintText: 'Search messages',
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    IconButton.filledTonal(
                      onPressed: () => _showFilterSheet(context),
                      tooltip: 'Open filters',
                      icon: const Icon(Icons.tune_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                SectionPanel(
                  padding: const EdgeInsets.all(10),
                  child: Column(
                    children: [
                      for (final channel in channels) ...[
                        _ChannelTile(
                          channel: channel,
                          onTap: () => _openMessageDetails(context, channel),
                        ),
                        if (channel != channels.last)
                          const Divider(indent: 14, endIndent: 14, height: 1),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FilterOption extends StatelessWidget {
  const _FilterOption({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      dense: true,
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.radio_button_unchecked_rounded, size: 20),
      title: Text(title),
    );
  }
}

class _ChannelTile extends StatelessWidget {
  const _ChannelTile({required this.channel, required this.onTap});

  final _Channel channel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      leading: CircleAvatar(
        backgroundColor: const Color(0xFFF3F4F6),
        child: Text(channel.name.characters.first),
      ),
      title: Text(
        channel.name,
        style: const TextStyle(fontWeight: FontWeight.w700),
      ),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Text('${channel.subject} - ${channel.preview}'),
      ),
      trailing: channel.unread == 0
          ? const Icon(Icons.chevron_right)
          : Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFF111827),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                '${channel.unread}',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
    );
  }
}

class _Channel {
  const _Channel({
    required this.name,
    required this.subject,
    required this.preview,
    required this.sender,
    required this.sentAt,
    required this.unread,
  });

  final String name;
  final String subject;
  final String preview;
  final String sender;
  final String sentAt;
  final int unread;
}
