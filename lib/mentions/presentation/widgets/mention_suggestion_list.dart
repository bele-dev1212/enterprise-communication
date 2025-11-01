import 'package:enterprise_communication_pro/mentions/data/models/mention_user_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../cubits/mention_suggestion_cubit.dart';
import '../../domain/entities/mention_user.dart' hide UserPresenceExtension;

/// Callbacks for suggestion list interactions
class MentionSuggestionCallbacks {
  final ValueChanged<MentionUser> onUserSelected;
  final VoidCallback? onDismiss;
  final ValueChanged<String>? onSearchChanged;

  const MentionSuggestionCallbacks({
    required this.onUserSelected,
    this.onDismiss,
    this.onSearchChanged,
  });
}

/// Widget for displaying mention user suggestions
class MentionSuggestionList extends StatefulWidget {
  final MentionSuggestionCallbacks callbacks;
  final double maxHeight;
  final bool showSearch;
  final String? initialQuery;
  final List<String>? excludeUsers;
  final List<String>? preferredUsers;

  const MentionSuggestionList({
    super.key,
    required this.callbacks,
    this.maxHeight = 300,
    this.showSearch = true,
    this.initialQuery,
    this.excludeUsers,
    this.preferredUsers,
  });

  @override
  State<MentionSuggestionList> createState() => _MentionSuggestionListState();
}

class _MentionSuggestionListState extends State<MentionSuggestionList> {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _searchController.text = widget.initialQuery ?? '';
    _initializeSuggestions();
  }

  @override
  void didUpdateWidget(covariant MentionSuggestionList oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialQuery != oldWidget.initialQuery) {
      _searchController.text = widget.initialQuery ?? '';
    }
  }

  void _initializeSuggestions() {
    final cubit = context.read<MentionSuggestionCubit>();

    if (widget.initialQuery?.isNotEmpty ?? false) {
      cubit.searchUsers(widget.initialQuery!);
    } else {
      cubit.loadRecentSuggestions();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(maxHeight: widget.maxHeight, minHeight: 100),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.showSearch) _buildSearchBar(),
          Expanded(
            child: BlocBuilder<MentionSuggestionCubit, MentionSuggestionState>(
              builder: (context, state) {
                return _buildContent(context, state);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: TextField(
        controller: _searchController,
        focusNode: _searchFocusNode,
        decoration: InputDecoration(
          hintText: 'Search users...',
          prefixIcon: const Icon(Icons.search),
          suffixIcon: _searchController.text.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: _clearSearch,
                )
              : null,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
          contentPadding: const EdgeInsets.symmetric(horizontal: 12),
        ),
        onChanged: (query) {
          widget.callbacks.onSearchChanged?.call(query);
          _handleSearch(query);
        },
      ),
    );
  }

  Widget _buildContent(BuildContext context, MentionSuggestionState state) {
    if (state is MentionSuggestionLoading) {
      return _buildLoadingState();
    } else if (state is MentionSuggestionError) {
      return _buildErrorState(state);
    } else if (state is MentionSuggestionLoaded) {
      return _buildLoadedState(context, state);
    } else {
      return _buildInitialState();
    }
  }

  Widget _buildLoadingState() {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(16),
        child: CircularProgressIndicator(),
      ),
    );
  }

  Widget _buildErrorState(MentionSuggestionError state) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          Icons.error_outline,
          color: Theme.of(context).colorScheme.error,
          size: 48,
        ),
        const SizedBox(height: 8),
        Text(
          'Failed to load suggestions',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: 4),
        Text(
          state.message,
          style: Theme.of(context).textTheme.bodySmall,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 12),
        ElevatedButton(
          onPressed: () {
            context.read<MentionSuggestionCubit>().retry();
          },
          child: const Text('Retry'),
        ),
      ],
    );
  }

  Widget _buildInitialState() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          Icons.people_outline,
          color: Theme.of(context).colorScheme.onSurface.withOpacity(0.3),
          size: 48,
        ),
        const SizedBox(height: 8),
        Text(
          'Start typing to search users',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: Theme.of(context).colorScheme.onSurface.withOpacity(0.5),
          ),
        ),
      ],
    );
  }

  Widget _buildLoadedState(
    BuildContext context,
    MentionSuggestionLoaded state,
  ) {
    if (state.suggestions.isEmpty) {
      return _buildEmptyState(state);
    }

    return Column(
      children: [
        if (state.isRecent) _buildSectionHeader('Recently Mentioned'),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(8),
            itemCount: state.suggestions.length,
            itemBuilder: (context, index) {
              final user = state.suggestions[index];
              return _buildSuggestionItem(context, user, state.isRecent);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyState(MentionSuggestionLoaded state) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          Icons.search_off,
          color: Theme.of(context).colorScheme.onSurface.withOpacity(0.3),
          size: 48,
        ),
        const SizedBox(height: 8),
        Text(
          state.query.isEmpty
              ? 'No recent users'
              : 'No users found for "${state.query}"',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: Theme.of(context).colorScheme.onSurface.withOpacity(0.5),
          ),
          textAlign: TextAlign.center,
        ),
        if (state.query.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(
            'Try a different search term',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ],
    );
  }

  Widget _buildSectionHeader(String title) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.primary.withOpacity(0.05),
        border: Border(
          bottom: BorderSide(
            color: Theme.of(context).dividerColor.withOpacity(0.1),
          ),
        ),
      ),
      child: Text(
        title,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          fontWeight: FontWeight.bold,
          color: Theme.of(context).colorScheme.primary,
        ),
      ),
    );
  }

  Widget _buildSuggestionItem(
    BuildContext context,
    MentionUser user,
    bool isRecent,
  ) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => widget.callbacks.onUserSelected(user),
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            children: [
              // Avatar
              Stack(
                children: [
                  CircleAvatar(
                    radius: 20,
                    backgroundImage: user.avatarUrl != null
                        ? NetworkImage(user.avatarUrl!)
                        : null,
                    backgroundColor: colorScheme.primaryContainer,
                    child: user.avatarUrl == null
                        ? Text(
                            user.initials,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: colorScheme.onPrimaryContainer,
                            ),
                          )
                        : null,
                  ),
                  // Online indicator
                  if (user.isAvailable)
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                          color: Colors.green,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: theme.scaffoldBackgroundColor,
                            width: 2,
                          ),
                        ),
                      ),
                    ),
                ],
              ),

              const SizedBox(width: 12),

              // User info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user.name,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w500,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),

                    if (user.jobTitle != null || user.department != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        [
                          user.jobTitle,
                          user.department,
                        ].where((text) => text != null).join(' • '),
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontSize: 11,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],

                    if (user.presence != UserPresence.offline) ...[
                      const SizedBox(height: 2),
                      Text(
                        '${UserPresenceExtension(user.presence).emoji} ${user.presence.displayName}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              // Selection indicator
              Icon(
                Icons.arrow_forward_ios,
                size: 14,
                color: colorScheme.onSurface.withOpacity(0.3),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _handleSearch(String query) {
    final cubit = context.read<MentionSuggestionCubit>();

    if (query.isEmpty) {
      cubit.loadRecentSuggestions();
    } else {
      cubit.searchUsers(query);
    }
  }

  void _clearSearch() {
    _searchController.clear();
    widget.callbacks.onSearchChanged?.call('');
    context.read<MentionSuggestionCubit>().loadRecentSuggestions();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }
}

/// Compact version for inline suggestions
class CompactMentionSuggestionList extends StatelessWidget {
  final List<MentionUser> suggestions;
  final ValueChanged<MentionUser> onUserSelected;

  const CompactMentionSuggestionList({
    super.key,
    required this.suggestions,
    required this.onUserSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxHeight: 200),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ListView.builder(
        padding: const EdgeInsets.all(4),
        shrinkWrap: true,
        itemCount: suggestions.length,
        itemBuilder: (context, index) {
          final user = suggestions[index];
          return Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () => onUserSelected(user),
              borderRadius: BorderRadius.circular(4),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 16,
                      backgroundImage: user.avatarUrl != null
                          ? NetworkImage(user.avatarUrl!)
                          : null,
                      child: user.avatarUrl == null
                          ? Text(
                              user.initials,
                              style: const TextStyle(fontSize: 10),
                            )
                          : null,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        user.name,
                        style: Theme.of(context).textTheme.bodyMedium,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
