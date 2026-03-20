import 'package:flutter/material.dart';

import '../../core/models/portal_access_scope.dart';
import '../../core/models/portal_post.dart';
import '../../core/services/portal_database_service.dart';
import 'post_details_page.dart';
import 'post_form_page.dart';

class PostPage extends StatefulWidget {
  const PostPage({super.key});

  @override
  State<PostPage> createState() => _PostPageState();
}

class _PostPageState extends State<PostPage> {
  String _searchQuery = '';
  late Future<List<PortalPost>> _postsFuture;
  late Future<PortalAccessScope> _scopeFuture;

  @override
  void initState() {
    super.initState();
    _loadPosts();
    _scopeFuture = PortalDatabaseService.instance.getCurrentUserAccessScope();
  }

  void _loadPosts() {
    _postsFuture = PortalDatabaseService.instance.getPosts();
  }

  Future<void> _openPostForm(BuildContext context) async {
    final saved = await Navigator.of(
      context,
    ).push<bool>(MaterialPageRoute<bool>(builder: (_) => const PostFormPage()));

    if (saved == true && mounted) {
      setState(_loadPosts);
    }
  }

  Future<void> _openPostDetails(BuildContext context, PortalPost post) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(builder: (_) => PostDetailsPage(post: post)),
    );

    if (saved == true && mounted) {
      setState(_loadPosts);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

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
                    child: Text('Error loading post access: ${snapshot.error}'),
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

                return FutureBuilder<List<PortalPost>>(
                  future: _postsFuture,
                  builder: (context, postsSnapshot) {
                    if (postsSnapshot.connectionState != ConnectionState.done) {
                      return const Padding(
                        padding: EdgeInsets.symmetric(vertical: 80),
                        child: Center(child: CircularProgressIndicator()),
                      );
                    }

                    if (postsSnapshot.hasError) {
                      return Center(
                        child: Text(
                          'Error loading posts: ${postsSnapshot.error}',
                        ),
                      );
                    }

                    final allPosts = postsSnapshot.data ?? [];
                    final filteredPosts = allPosts.where((post) {
                      if (_searchQuery.isNotEmpty) {
                        final query = _searchQuery.toLowerCase();
                        return post.title.toLowerCase().contains(query) ||
                            post.target.toLowerCase().contains(query) ||
                            post.author.toLowerCase().contains(query);
                      }
                      return true;
                    }).toList();

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Posts', style: theme.textTheme.headlineMedium),
                        const SizedBox(height: 8),
                        Text(
                          'Publish announcements, center updates, and ministry campaigns directly to the portal.',
                          style: theme.textTheme.bodyLarge,
                        ),
                        const SizedBox(height: 16),
                        if (!canPublishPosts)
                          Card(
                            elevation: 0,
                            margin: EdgeInsets.zero,
                            color: const Color(0xFFF8FAFC),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                              side: const BorderSide(color: Color(0xFFE5E7EB)),
                            ),
                            child: const Padding(
                              padding: EdgeInsets.all(16),
                              child: Text(
                                'Posting is disabled for Area Admin and Local Admin accounts.',
                              ),
                            ),
                          ),
                        if (!canPublishPosts) const SizedBox(height: 16),
                        Align(
                          alignment: Alignment.centerRight,
                          child: ElevatedButton.icon(
                            onPressed: canPublishPosts
                                ? () => _openPostForm(context)
                                : null,
                            icon: const Icon(Icons.add_box_rounded),
                            label: const Text('Create Post'),
                          ),
                        ),
                        const SizedBox(height: 16),
                        TextField(
                          onChanged: (value) {
                            setState(() {
                              _searchQuery = value;
                            });
                          },
                          decoration: const InputDecoration(
                            prefixIcon: Icon(Icons.search),
                            hintText: 'Search posts',
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Showing ${filteredPosts.length} posts',
                          style: theme.textTheme.bodyMedium,
                        ),
                        const SizedBox(height: 16),
                        Card(
                          elevation: 0,
                          margin: EdgeInsets.zero,
                          clipBehavior: Clip.antiAlias,
                          color: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(24),
                            side: const BorderSide(color: Color(0xFFE5E7EB)),
                          ),
                          child: filteredPosts.isEmpty
                              ? const Padding(
                                  padding: EdgeInsets.all(32),
                                  child: Center(child: Text('No posts found.')),
                                )
                              : ListView.separated(
                                  shrinkWrap: true,
                                  padding: EdgeInsets.zero,
                                  physics: const NeverScrollableScrollPhysics(),
                                  itemCount: filteredPosts.length,
                                  separatorBuilder: (_, _) =>
                                      const Divider(height: 1),
                                  itemBuilder: (context, index) {
                                    final post = filteredPosts[index];
                                    return _PostTile(
                                      post: post,
                                      canPublishPosts: canPublishPosts,
                                      onTap: () =>
                                          _openPostDetails(context, post),
                                    );
                                  },
                                ),
                        ),
                      ],
                    );
                  },
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _PostTile extends StatelessWidget {
  const _PostTile({
    required this.post,
    required this.canPublishPosts,
    required this.onTap,
  });

  final PortalPost post;
  final bool canPublishPosts;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      title: Text(
        post.title,
        style: const TextStyle(fontWeight: FontWeight.w700),
      ),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Text('${_formatUpdatedAt(post)} • ${post.target}'),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.secondaryContainer,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(canPublishPosts ? 'Published' : 'View only'),
          ),
          const SizedBox(width: 8),
          const Icon(Icons.chevron_right_rounded),
        ],
      ),
    );
  }

  String _formatUpdatedAt(PortalPost post) {
    final timestamp =
        DateTime.tryParse(post.updatedAt) ?? DateTime.tryParse(post.createdAt);
    if (timestamp == null) {
      return 'Recently updated';
    }

    final hour = timestamp.hour % 12 == 0 ? 12 : timestamp.hour % 12;
    final minute = timestamp.minute.toString().padLeft(2, '0');
    final period = timestamp.hour >= 12 ? 'PM' : 'AM';
    final months = const [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${months[timestamp.month - 1]} ${timestamp.day} • $hour:$minute $period';
  }
}
