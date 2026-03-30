import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../theme/app_theme.dart';
import '../../theme/theme_provider.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final accentColor = ref.watch(themeProvider);
    return Scaffold(
      backgroundColor: AppTheme.darkBackground,
      appBar: AppBar(
        title: const Text('Ayarlar', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildSectionHeader('Görünüm & Tema', accentColor),
          _buildThemeCard(ref, accentColor),
          const SizedBox(height: 24),
          _buildSectionHeader('Sistem Ayarları', accentColor),
          ListTile(
            leading: const Icon(Icons.folder_shared_rounded, color: AppTheme.primaryPurple),
            title: const Text('Ağ Klasörleri (SMB/FTP)', style: TextStyle(color: Colors.white)),
            subtitle: const Text('Yakında eklenecek', style: TextStyle(color: Colors.white54)),
            trailing: const Icon(Icons.chevron_right, color: Colors.white54),
            onTap: () {},
          ),
          ListTile(
            leading: const Icon(Icons.visibility_off_rounded, color: AppTheme.primaryPurple),
            title: const Text('Gizli Klasörler', style: TextStyle(color: Colors.white)),
            subtitle: const Text('Şifreli içerik yönetimi yakında', style: TextStyle(color: Colors.white54)),
            trailing: const Icon(Icons.chevron_right, color: Colors.white54),
            onTap: () {},
          ),
          const SizedBox(height: 24),
          _buildSectionHeader('Hakkında', accentColor),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.glassWhite,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppTheme.glassBorder),
            ),
            child: const Column(
              children: [
                Icon(Icons.play_circle_fill_rounded, size: 60, color: AppTheme.accentNeon),
                SizedBox(height: 12),
                Text('WeebPlayer', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white)),
                Text('Sürüm 1.0.0 (Release Build)', style: TextStyle(color: Colors.white54)),
                SizedBox(height: 16),
                Text('Ultimate Media & Anime Hub.\nYapay zeka destekli dosya tanıma ve üstün performanslı video oynatıcı.', textAlign: TextAlign.center, style: TextStyle(color: Colors.white70)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title, Color accent) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12, left: 4),
      child: Text(title, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: accent)),
    );
  }

  Widget _buildThemeCard(WidgetRef ref, Color currentAccent) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.glassWhite,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.glassBorder),
      ),
      child: Column(
        children: [
          ListTile(
            leading: const Icon(Icons.color_lens_rounded, color: AppTheme.primaryPurple),
            title: const Text('Karanlık / Gece Modu', style: TextStyle(color: Colors.white)),
            subtitle: const Text('Mevcut sistem teması kullanılıyor', style: TextStyle(color: Colors.white54)),
            trailing: Switch(
              value: true,
              activeThumbColor: currentAccent,
              onChanged: (v) {},
            ),
          ),
          const Divider(color: AppTheme.glassBorder),
          ListTile(
            title: const Text('Renk Paleti', style: TextStyle(color: Colors.white)),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _colorCircle(ref, currentAccent, AppTheme.accentNeon),
                _colorCircle(ref, currentAccent, Colors.blueAccent),
                _colorCircle(ref, currentAccent, Colors.greenAccent),
                _colorCircle(ref, currentAccent, Colors.orangeAccent),
                _colorCircle(ref, currentAccent, Colors.redAccent),
              ],
            ),
          )
        ],
      ),
    );
  }

  Widget _colorCircle(WidgetRef ref, Color current, Color color) {
    final isSelected = current == color;
    return GestureDetector(
      onTap: () => ref.read(themeProvider.notifier).setColor(color),
      child: Container(
        margin: const EdgeInsets.only(left: 8),
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(color: isSelected ? Colors.white : Colors.white24, width: isSelected ? 3 : 2),
          boxShadow: isSelected ? [BoxShadow(color: color.withValues(alpha: 0.5), blurRadius: 8, spreadRadius: 2)] : [],
        ),
      ),
    );
  }
}

