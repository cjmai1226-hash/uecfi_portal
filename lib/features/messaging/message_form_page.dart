import 'package:flutter/material.dart';

import '../../shared/widgets/section_panel.dart';

class MessageFormPage extends StatefulWidget {
  const MessageFormPage({
    super.key,
    this.initialRecipientGroup,
    this.initialSubject,
  });

  final String? initialRecipientGroup;
  final String? initialSubject;

  @override
  State<MessageFormPage> createState() => _MessageFormPageState();
}

class _MessageFormPageState extends State<MessageFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _recipientGroupController;
  late final TextEditingController _subjectController;
  late final TextEditingController _messageController;

  @override
  void initState() {
    super.initState();
    _recipientGroupController = TextEditingController(
      text: widget.initialRecipientGroup ?? '',
    );
    _subjectController = TextEditingController(
      text: widget.initialSubject ?? '',
    );
    _messageController = TextEditingController();
  }

  @override
  void dispose() {
    _recipientGroupController.dispose();
    _subjectController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  void _sendMessage() {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Message sent successfully.')));
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Send a Message')),
      body: DecoratedBox(
        decoration: BoxDecoration(color: theme.colorScheme.surface),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 860),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Compose Message',
                      style: theme.textTheme.headlineMedium,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Send updates and announcements to church groups.',
                      style: theme.textTheme.bodyLarge,
                    ),
                    const SizedBox(height: 20),
                    Text('Message Details', style: theme.textTheme.titleLarge),
                    const SizedBox(height: 10),
                    SectionPanel(
                      child: Column(
                        children: [
                          TextFormField(
                            controller: _recipientGroupController,
                            decoration: const InputDecoration(
                              labelText: 'Group or Ministry',
                              hintText: 'District Pastors',
                            ),
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return 'Please enter a recipient group.';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _subjectController,
                            decoration: const InputDecoration(
                              labelText: 'Subject',
                              hintText: 'Enter message subject',
                            ),
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return 'Please enter a subject.';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _messageController,
                            maxLines: 6,
                            decoration: const InputDecoration(
                              labelText: 'Message',
                              hintText: 'Write your message here',
                            ),
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return 'Please enter your message.';
                              }
                              return null;
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    Align(
                      alignment: Alignment.centerRight,
                      child: ElevatedButton.icon(
                        onPressed: _sendMessage,
                        icon: const Icon(Icons.send_rounded),
                        label: const Text('Send Message'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
