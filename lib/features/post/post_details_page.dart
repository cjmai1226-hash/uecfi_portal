import 'package:flutter/material.dart';

import '../../core/models/portal_access_scope.dart';
import '../../core/models/portal_post.dart';
import '../../core/services/portal_database_service.dart';
import 'post_form_page.dart';

class PostDetailsPage extends StatefulWidget {
  const PostDetailsPage({super.key, required this.post});

  final PortalPost post;

  @override
  State<PostDetailsPage> createState() => _PostDetailsPageState();
}

class _PostDetailsPageState extends State<PostDetailsPage> {
  late final Future<PortalAccessScope> _scopeFuture;

  @override
  void initState() {
    super.initState();
    _scopeFuture = PortalDatabaseService.instance.getCurrentUserAccessScope();
  }

  Future<void> _openEditForm(BuildContext context) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => PostFormPage(initialPost: widget.post),
      ),
    );

    if (saved == true && context.mounted) {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Post Details')),
      body: DecoratedBox(
        decoration: BoxDecoration(color: theme.colorScheme.surface),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 860),
              child: FutureBuilder<PortalAccessScope>(
                future: _scopeFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState != ConnectionState.done) {
                    return const Padding(
                      padding: EdgeInsets.symmetric(vertical: 80),
                      child: Center(child: CircularProgressIndicator()),
                    );
                  }

                  if (snapshot.hasError) {
                    return Center(
                      child: Text(
                        'Error loading post access: ${snapshot.error}',
                      ),
                    );
                  }

                  final scope =
                      snapshot.data ??
                      const PortalAccessScope(
                        role: PortalAccessRole.unknown,
                        designationTitle: 'No administrative role assigned',
                        designationSubtitle:
                            'Administrative access is unavailable.',
                      );
                  final canPublishPosts = scope.canPublishPosts;

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.post.title,
                        style: theme.textTheme.headlineMedium,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Review your published post content.',
                        style: theme.textTheme.bodyLarge,
                      ),
                      const SizedBox(height: 20),
                      Text(
                        'Post Information',
                        style: theme.textTheme.titleLarge,
                      ),
                      const SizedBox(height: 10),
                      Card(
                        elevation: 0,
                        margin: EdgeInsets.zero,
                        clipBehavior: Clip.antiAlias,
                        color: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(24),
                          side: const BorderSide(color: Color(0xFFE5E7EB)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _DetailRow(
                              label: 'Title',
                              value: widget.post.title,
                            ),
                            const Divider(height: 1),
                            _DetailRow(
                              label: 'Target',
                              value: widget.post.target,
                            ),
                            const Divider(height: 1),
                            _DetailRow(
                              label: 'Author',
                              value: widget.post.author,
                            ),
                            const Divider(height: 1),
                            _DetailRow(label: 'Body', value: widget.post.body),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      Align(
                        alignment: Alignment.centerRight,
                        child: ElevatedButton.icon(
                          onPressed: canPublishPosts
                              ? () => _openEditForm(context)
                              : null,
                          icon: const Icon(Icons.edit_rounded),
                          label: Text(
                            canPublishPosts ? 'Edit Post' : 'Edit Disabled',
                          ),
                        ),
                      ),
                    ],
                  );
                },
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
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
      title: Text(
        label,
        style: theme.textTheme.bodyMedium?.copyWith(
          color: theme.colorScheme.secondary,
          fontWeight: FontWeight.w600,
        ),
      ),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Text(
          value,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
            color: theme.colorScheme.onSurface,
          ),
        ),
      ),
    );
  }
}
