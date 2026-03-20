import 'package:flutter/material.dart';

import '../../shared/widgets/section_panel.dart';
import 'message_form_page.dart';

class MessageDetailsPage extends StatelessWidget {
  const MessageDetailsPage({
    super.key,
    required this.channelName,
    required this.subject,
    required this.body,
    required this.sender,
    required this.sentAt,
  });

  final String channelName;
  final String subject;
  final String body;
  final String sender;
  final String sentAt;

  void _openReplyForm(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => MessageFormPage(
          initialRecipientGroup: channelName,
          initialSubject: 'Re: $subject',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Message Details')),
      body: DecoratedBox(
        decoration: BoxDecoration(color: theme.colorScheme.surface),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 860),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(subject, style: theme.textTheme.headlineMedium),
                  const SizedBox(height: 6),
                  Text(
                    'Review the full message thread context and details.',
                    style: theme.textTheme.bodyLarge,
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Message Information',
                    style: theme.textTheme.titleLarge,
                  ),
                  const SizedBox(height: 10),
                  SectionPanel(
                    child: Column(
                      children: [
                        _DetailRow(label: 'Channel', value: channelName),
                        const Divider(height: 24),
                        _DetailRow(label: 'Subject', value: subject),
                        const Divider(height: 24),
                        _DetailRow(label: 'Sent By', value: sender),
                        const Divider(height: 24),
                        _DetailRow(label: 'Sent At', value: sentAt),
                        const Divider(height: 24),
                        _DetailRow(label: 'Message', value: body),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  Align(
                    alignment: Alignment.centerRight,
                    child: ElevatedButton.icon(
                      onPressed: () => _openReplyForm(context),
                      icon: const Icon(Icons.reply_rounded),
                      label: const Text('Reply'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 140,
            child: Text(
              label,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.secondary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              value,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
