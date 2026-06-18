import 'package:flutter/material.dart';
import '../../data/models/digest_model.dart';

class DigestCard extends StatelessWidget {
  final DigestModel digest;
  final VoidCallback? onTap;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  const DigestCard({
    super.key,
    required this.digest,
    this.onTap,
    this.onEdit,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  _buildStatusIcon(),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      digest.title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  _buildActionButtons(),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                digest.content,
                style: const TextStyle(fontSize: 14),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _buildSyncStatusBadge(),
                  Text(
                    _formatDate(digest.createdAt),
                    style: const TextStyle(
                      fontSize: 12,
                      color: Colors.grey,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActionButtons() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (onEdit != null)
          IconButton(
            icon: const Icon(Icons.edit, size: 18),
            onPressed: onEdit,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
            splashRadius: 20,
            color: Colors.blue.shade400,
            tooltip: 'Editar',
          ),
        if (onDelete != null) ...[
          const SizedBox(width: 4),
          IconButton(
            icon: const Icon(Icons.delete_outline, size: 18),
            onPressed: onDelete,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
            splashRadius: 20,
            color: Colors.red.shade400,
            tooltip: 'Eliminar',
          ),
        ],
      ],
    );
  }

  Widget _buildStatusIcon() {
    IconData iconData;
    Color color;
    String tooltip;

    switch (digest.syncStatus) {
      case 0:
        iconData = Icons.cloud_off;
        color = Colors.orange;
        tooltip = 'Pendiente de sincronización';
        break;
      case 1:
        iconData = Icons.cloud_done;
        color = Colors.green;
        tooltip = 'Sincronizado';
        break;
      case 2:
        iconData = Icons.error_outline;
        color = Colors.red;
        tooltip = 'Error en sincronización';
        break;
      default:
        iconData = Icons.cloud_off;
        color = Colors.grey;
        tooltip = 'Estado desconocido';
    }

    return Tooltip(
      message: tooltip,
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Icon(iconData, color: color, size: 20),
      ),
    );
  }

  Widget _buildSyncStatusBadge() {
    String label;
    Color color;
    IconData icon;

    switch (digest.syncStatus) {
      case 0:
        label = 'Pendiente';
        color = Colors.orange;
        icon = Icons.sync_problem;
        break;
      case 1:
        label = 'Sincronizado';
        color = Colors.green;
        icon = Icons.sync;
        break;
      case 2:
        label = 'Error';
        color = Colors.red;
        icon = Icons.error_outline;
        break;
      default:
        label = 'Desconocido';
        color = Colors.grey;
        icon = Icons.help_outline;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.3), width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              color: color,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inDays > 0) {
      if (difference.inDays == 1) {
        return 'Ayer';
      } else if (difference.inDays < 7) {
        return 'Hace ${difference.inDays} días';
      } else {
        return '${date.day}/${date.month}/${date.year}';
      }
    } else if (difference.inHours > 0) {
      return 'Hace ${difference.inHours}h';
    } else if (difference.inMinutes > 0) {
      return 'Hace ${difference.inMinutes}m';
    } else {
      return 'Ahora';
    }
  }
}