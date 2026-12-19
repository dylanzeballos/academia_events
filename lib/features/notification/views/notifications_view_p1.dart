part of 'notifications_view.dart';

bool _isInvitationNotification(NotificationModel notification) {
  final data = notification.data;
  return notification.type == 'organization_invitation' ||
      data?['route'] == 'my_invitations' ||
      data?['invitation_id'] != null;
}

class NotificationsView extends ConsumerStatefulWidget {
  const NotificationsView({super.key});

  @override
  ConsumerState<NotificationsView> createState() => _NotificationsViewState();
}

class _NotificationsViewState extends ConsumerState<NotificationsView> {
  bool _onlyUnread = false;
  final Set<String> _hidden = <String>{};

  @override
  Widget build(BuildContext context) {
    final notificationsAsync = ref.watch(effectiveNotificationsProvider);
    final unreadCount = ref.watch(unreadNotificationsCountProvider);
    final currentUser = Supabase.instance.client.auth.currentUser;
    final actions = ref.read(notificationActionsProvider);

    return Scaffold(
      backgroundColor: context.scaffoldBg,
      appBar: AppBar(
        title: Text(
          'Centro de Avisos',
          style: TextStyle(
            color: context.textOnBg,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        backgroundColor: context.cardBg,
        elevation: 0,
        centerTitle: false,
        actions: [
          IconButton(
            tooltip: 'Marcar todo como leído',
            icon: const Icon(
              Icons.done_all_rounded,
              size: 20,
              color: AppColors.primary,
            ),
            onPressed: unreadCount == 0 || currentUser == null
                ? null
                : () => actions.markAllAsRead(currentUser.id),
          ),
          PopupMenuButton<String>(
            tooltip: 'Opciones de avisos',
            icon: Icon(Icons.more_vert_rounded, color: context.textMuted),
            onSelected: (value) {
              if (value == 'clear') {
                final current =
                    ref.read(effectiveNotificationsProvider).asData?.value ??
                    const <NotificationModel>[];
                _confirmClearAll(context, actions, currentUser?.id, current);
              }
            },
            itemBuilder: (context) => const [
              PopupMenuItem(
                value: 'clear',
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    Icons.delete_sweep_outlined,
                    color: AppColors.error,
                  ),
                  title: Text('Limpiar todos los avisos'),
                ),
              ),
            ],
          ),
        ],
      ),
      body: notificationsAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
        error: (err, stack) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              'Error al cargar avisos: $err',
              textAlign: TextAlign.center,
              style: TextStyle(color: context.textMuted),
            ),
          ),
        ),
        data: (allNotifications) {
          final notifications = allNotifications
              .where((n) => !_hidden.contains(n.id))
              .toList();
          final unread = notifications.where((n) => !n.isRead).length;
          final visible = _onlyUnread
              ? notifications.where((n) => !n.isRead).toList()
              : notifications;

          return Column(
            children: [
              if (notifications.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                  child: SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<bool>(
                      showSelectedIcon: false,
                      segments: [
                        ButtonSegment(
                          value: false,
                          label: Text('Todas (${notifications.length})'),
                        ),
                        ButtonSegment(
                          value: true,
                          label: Text('No leídas ($unread)'),
                        ),
                      ],
                      selected: {_onlyUnread},
                      onSelectionChanged: (value) {
                        setState(() => _onlyUnread = value.first);
                      },
                    ),
                  ),
                ),
              Expanded(
                child: visible.isEmpty
                    ? _EmptyState(
                        onlyUnread: _onlyUnread,
                        hasAny: notifications.isNotEmpty,
                        onShowAll: () => setState(() => _onlyUnread = false),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        itemCount: visible.length,
                        itemBuilder: (context, index) {
                          final item = visible[index];
                          return Dismissible(
                            key: ValueKey(item.id),
                            direction: DismissDirection.endToStart,
                            background: const _DeleteBackground(),
                            confirmDismiss: (_) => showAppConfirm(
                              context,
                              title: 'Eliminar aviso',
                              message:
                                  '¿Eliminar este aviso? No se puede deshacer.',
                              confirmLabel: 'Eliminar',
                              isDangerous: true,
                            ),
                            onDismissed: (_) {
                              setState(() => _hidden.add(item.id));
                              actions.deleteNotification(item.id);
                            },
                            child: _NotificationCard(
                              notification: item,
                              onTap: () async {
                                if (!item.isRead) {
                                  await actions.markAsRead(item.id);
                                }
                                if (!context.mounted) return;
                                if (_isInvitationNotification(item)) {
                                  context.push(AppRoutes.myInvitations);
                                }
                              },
                              onToggleRead: () {
                                if (item.isRead) {
                                  actions.markAsUnread(item.id);
                                } else {
                                  actions.markAsRead(item.id);
                                }
                              },
                              onDelete: () async {
                                final confirmed = await showAppConfirm(
                                  context,
                                  title: 'Eliminar aviso',
                                  message: '¿Eliminar este aviso? No se puede deshacer.',
                                  confirmLabel: 'Eliminar',
                                  isDangerous: true,
                                );
                                if (confirmed) {
                                  setState(() => _hidden.add(item.id));
                                  actions.deleteNotification(item.id);
                                }
                              },
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _confirmClearAll(
    BuildContext context,
    NotificationActions actions,
    String? userId,
    List<NotificationModel> notifications,
  ) async {
    if (userId == null) return;
    final confirmed = await showAppConfirm(
      context,
      title: 'Limpiar todos los avisos',
      message:
          'Se eliminarán todos los avisos de hoy. Esta acción no se puede '
          'deshacer.',
      confirmLabel: 'Eliminar',
      isDangerous: true,
    );
    if (!confirmed) return;

    setState(() => _hidden.addAll(notifications.map((n) => n.id)));
    await actions.deleteAll(userId);
    if (!context.mounted) return;
    AppFeedback.info(context, 'Avisos eliminados.');
  }
}

class _DeleteBackground extends StatelessWidget {
  const _DeleteBackground();

  @override
  Widget build(BuildContext context) {
    return Container(
      alignment: Alignment.centerRight,
      padding: const EdgeInsets.only(right: 20),
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: AppColors.error.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(14),
      ),
      child: const Icon(
        Icons.delete_outline_rounded,
        color: AppColors.error,
        size: 24,
      ),
    );
  }
}
