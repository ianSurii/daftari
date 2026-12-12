import '../material.dart';
import '../theme/app_colors.dart';

class IconTile extends StatelessWidget {
  const IconTile({super.key, required this.icon, this.color, this.size = 36});
  final IconData icon;
  final Color? color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Container(
      width: size, height: size,
      decoration: BoxDecoration(
        color: color ?? colors.fill,
        borderRadius: BorderRadius.circular(size * 0.28),
      ),
      child: Icon(icon, size: size * 0.55,
        color: color == null ? colors.label : Colors.white),
    );
  }
}
