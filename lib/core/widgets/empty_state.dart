import 'package:flutter/material.dart';

/// 通用的「空狀態」元件。
///
/// 當畫面沒有任何資料（例如 0 張貼紙、0 道題目）時，用這個元件取代
/// 空白畫面或令人困惑的提示，讓小朋友清楚知道下一步可以做什麼。
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.actionLabel,
    this.onAction,
    this.compact = false,
  });

  /// 空狀態的插圖（Material icon）。
  final IconData icon;

  /// 標題文字。
  final String title;

  /// 選用的說明文字，通常是一句引導語。
  final String? message;

  /// 選用的引導按鈕文字；與 [onAction] 一起出現。
  final String? actionLabel;

  /// 引導按鈕點擊行為。
  final VoidCallback? onAction;

  /// 精簡模式：使用較小的圖示與字級，適合放在托盤等小型空間。
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final titleStyle = TextStyle(
      fontSize: compact ? 15 : 20,
      fontWeight: FontWeight.w800,
      color: const Color(0xFF4A3728),
    );

    final messageStyle = TextStyle(
      fontSize: compact ? 12 : 15,
      height: 1.4,
      color: const Color(0xFF8A7A64),
    );

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: EdgeInsets.all(compact ? 14 : 18),
              decoration: BoxDecoration(
                color: const Color(0xFFFFD93D).withValues(alpha: 0.4),
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                size: compact ? 34 : 56,
                color: const Color(0xFF4A3728),
              ),
            ),
            SizedBox(height: compact ? 10 : 14),
            Text(title, textAlign: TextAlign.center, style: titleStyle),
            if (message != null) ...[
              SizedBox(height: compact ? 6 : 8),
              Text(message!, textAlign: TextAlign.center, style: messageStyle),
            ],
            if (actionLabel != null && onAction != null) ...[
              SizedBox(height: compact ? 12 : 16),
              FilledButton.icon(
                onPressed: onAction,
                style: FilledButton.styleFrom(
                  minimumSize: const Size(48, 48),
                ),
                icon: const Icon(Icons.auto_awesome),
                label: Text(actionLabel!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
