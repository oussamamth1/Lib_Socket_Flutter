// lib/src/widgets/socket_status_widget.dart - UI Widget
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:socket_io_riverpod/src/socket_manager.dart';
import '../providers/socket_providers.dart';

class SocketStatusWidget extends ConsumerWidget {
  final Widget? connectedIcon;
  final Widget? disconnectedIcon;
  final Widget? reconnectingIcon;
  final TextStyle? textStyle;
  final EdgeInsets? padding;

  const SocketStatusWidget({
    Key? key,
    this.connectedIcon,
    this.disconnectedIcon,
    this.reconnectingIcon,
    this.textStyle,
    this.padding,
  }) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final connectionState = ref.watch(socketConnectionProvider);

    Color backgroundColor;
    String text;
    Widget icon;

    if (connectionState.isReconnecting) {
      backgroundColor = Colors.orange;
      text = 'Reconnecting...';
      icon =
          reconnectingIcon ??
          const CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
            strokeWidth: 2,
          );
    } else if (connectionState.isConnected) {
      backgroundColor = Colors.green;
      text = 'Connected';
      icon = connectedIcon ?? const Icon(Icons.wifi, color: Colors.white);
    } else {
      backgroundColor = Colors.red;
      text = connectionState.error != null ? 'Error' : 'Disconnected';
      icon =
          disconnectedIcon ?? const Icon(Icons.wifi_off, color: Colors.white);
    }

    return Container(
      padding:
          padding ?? const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(width: 16, height: 16, child: icon),
          const SizedBox(width: 8),
          Text(
            text,
            style:
                textStyle ??
                const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
          ),
        ],
      ),
    );
  }
}
