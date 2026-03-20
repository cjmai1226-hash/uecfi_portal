import 'package:flutter/material.dart';

import '../../core/models/portal_post.dart';
import '../../core/services/portal_database_service.dart';
import '../../shared/widgets/section_panel.dart';

class PostFormPage extends StatefulWidget {
  const PostFormPage({super.key, this.initialPost});

  final PortalPost? initialPost;

  @override
  State<PostFormPage> createState() => _PostFormPageState();
}

class _PostFormPageState extends State<PostFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _targetController;
  late final TextEditingController _bodyController;
  final _databaseService = PortalDatabaseService.instance;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(
      text: widget.initialPost?.title ?? '',
    );
    _targetController = TextEditingController(
      text: widget.initialPost?.target ?? '',
    );
    _bodyController = TextEditingController(
      text: widget.initialPost?.body ?? '',
    );
  }

  @override
  void dispose() {
    _titleController.dispose();
    _targetController.dispose();
    _bodyController.dispose();
    super.dispose();
  }

  Future<void> _savePost() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      if (widget.initialPost == null) {
        await _databaseService.createPost(
          title: _titleController.text,
          target: _targetController.text,
          body: _bodyController.text,
        );
      } else {
        await _databaseService.updatePost(
          postId: widget.initialPost!.id,
          title: _titleController.text,
          target: _targetController.text,
          body: _bodyController.text,
        );
      }

      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Post saved successfully.')));
      Navigator.of(context).pop(true);
    } catch (_) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Failed to save post.')));
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isEditing = widget.initialPost != null;

    return Scaffold(
      appBar: AppBar(title: Text(isEditing ? 'Edit Post' : 'Create Post')),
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
                      isEditing ? 'Update Post' : 'Compose New Post',
                      style: theme.textTheme.headlineMedium,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Publish ministry announcements directly to the portal.',
                      style: theme.textTheme.bodyLarge,
                    ),
                    const SizedBox(height: 20),
                    Text('Post Content', style: theme.textTheme.titleLarge),
                    const SizedBox(height: 10),
                    SectionPanel(
                      child: Column(
                        children: [
                          TextFormField(
                            controller: _titleController,
                            decoration: const InputDecoration(
                              labelText: 'Post Title',
                              hintText: 'Enter post title',
                            ),
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return 'Please enter a post title.';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _targetController,
                            decoration: const InputDecoration(
                              labelText: 'Target Audience',
                              hintText: 'All districts',
                            ),
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return 'Please enter the target audience.';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _bodyController,
                            maxLines: 6,
                            decoration: const InputDecoration(
                              labelText: 'Message Body',
                              hintText: 'Write your announcement here',
                            ),
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return 'Please enter the message body.';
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
                        onPressed: _isSaving ? null : _savePost,
                        icon: const Icon(Icons.save_rounded),
                        label: Text(
                          _isSaving
                              ? 'Saving...'
                              : (isEditing ? 'Save Changes' : 'Save Post'),
                        ),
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
