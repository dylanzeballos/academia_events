part of 'my_invitations_view.dart';

class MyInvitationsView extends ConsumerWidget {
  const MyInvitationsView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final invitationsAsync = ref.watch(myInvitationsProvider);

    return Scaffold(
      backgroundColor: context.scaffoldBg,
      appBar: AppBar(
        backgroundColor: context.cardBg,
        elevation: 0,
        title: Text(
          'Mis invitaciones',
          style: TextStyle(
            color: context.textOnBg,
            fontWeight: FontWeight.w700,
            fontSize: 18,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Actualizar invitaciones',
            icon: Icon(Icons.refresh_rounded, color: context.textMuted),
            onPressed: () => ref.invalidate(myInvitationsProvider),
          ),
        ],
      ),
      body: invitationsAsync.when(
        loading: () => const _InvitationsSkeleton(),
        error: (e, _) => AppErrorState(
          message: friendlyError(e),
          onRetry: () => ref.invalidate(myInvitationsProvider),
        ),
        data: (invitations) {
          if (invitations.isEmpty) {
            return _EmptyState(
              onRefresh: () async => ref.invalidate(myInvitationsProvider),
            );
          }

          return RefreshIndicator(
            color: AppColors.primary,
            onRefresh: () async => ref.invalidate(myInvitationsProvider),
            child: ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              itemCount: invitations.length + 1,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                if (index == 0) {
                  return _ListHeader(count: invitations.length);
                }
                final invitation = invitations[index - 1];
                return _InvitationCard(invitation: invitation);
              },
            ),
          );
        },
      ),
    );
  }
}

class _ListHeader extends StatelessWidget {
  const _ListHeader({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Invitaciones pendientes',
            style: TextStyle(
              color: context.textOnBg,
              fontSize: 17,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            count == 1
                ? 'Una academia espera tu respuesta.'
                : '$count academias esperan tu respuesta.',
            style: TextStyle(
              color: context.textMuted,
              fontSize: 12.5,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}

class _InvitationCard extends ConsumerStatefulWidget {
  const _InvitationCard({required this.invitation});

  final OrganizationInvitationModel invitation;

  @override
  ConsumerState<_InvitationCard> createState() => _InvitationCardState();
}

enum _InvitationAction { accept, decline }
