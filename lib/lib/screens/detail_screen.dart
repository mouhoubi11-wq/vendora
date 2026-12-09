import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../data.dart';
import '../models.dart';
import '../photo_helper.dart';
import '../repository.dart';
import 'chat_screen.dart';

class DetailScreen extends StatefulWidget {
  final Announcement announcement;
  const DetailScreen({super.key, required this.announcement});
  @override
  State<DetailScreen> createState() => _DetailScreenState();
}

class _DetailScreenState extends State<DetailScreen> {
  final _repo = AnnouncementRepository();
  bool _isFav = false;

  @override
  void initState() {
    super.initState();
    _repo.loadFavorites().then((f) {
      if (mounted) setState(() => _isFav = f.contains(widget.announcement.id));
    });
  }

  Future<void> _toggleFav() async {
    await _repo.toggleFavorite(widget.announcement.id);
    final favs = await _repo.loadFavorites();
    if (!mounted) return;
    setState(() => _isFav = favs.contains(widget.announcement.id));
  }

  Future<void> _call() async {
    final phone = widget.announcement.contactPhone.replaceAll(' ', '');
    final uri = Uri(scheme: 'tel', path: phone);
    try {
      final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!ok) throw Exception();
    } catch (_) {
      await Clipboard.setData(ClipboardData(text: phone));
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Numéro copié : $phone')));
    }
  }

  void _openChat() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ChatScreen(announcement: widget.announcement)),
    );
  }

  Future<void> _reportAd() async {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Signaler cette annonce'),
        content: const Text(
            'Pourquoi souhaitez-vous signaler cette annonce ?\n\n• Annonce frauduleuse\n• Prix incorrect ou abusif\n• Produit déjà vendu\n• Contenu inapproprié'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Annuler')),
          FilledButton(
            onPressed: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                content: Text('Annonce signalée. Merci pour votre aide !'),
                backgroundColor: Color(0xFFFF6B35),
              ));
            },
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFFFF6B35)),
            child: const Text('Envoyer le signalement'),
          ),
        ],
      ),
    );
  }

  Future<void> _blockAd() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Masquer / Bloquer cette annonce ?'),
        content: const Text(
            'Vous ne verrez plus jamais cette annonce sur votre application.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Annuler')),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Masquer'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await _repo.blockAd(widget.announcement.id);
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Annonce masquée avec succès'),
        ));
      }
    }
  }

  Future<void> _delete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Supprimer cette annonce ?'),
        content: const Text('Cette action est irréversible.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Annuler')),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await deletePhotos(widget.announcement.photoPaths);
      await _repo.delete(widget.announcement.id);
      if (mounted) Navigator.pop(context);
    }
  }

  Widget _pill(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.5)),
      ),
      child: Text(text,
          style: TextStyle(
              fontSize: 13, fontWeight: FontWeight.bold, color: color)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final a = widget.announcement;
    final cat = categoryById(a.categoryId);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Détails'),
        actions: [
          IconButton(
            icon: Icon(_isFav ? Icons.favorite : Icons.favorite_border,
                color: _isFav ? const Color(0xFFFF3D71) : Colors.white),
            onPressed: _toggleFav,
          ),
          if (a.isMine)
            IconButton(
                icon: const Icon(Icons.delete_outline), onPressed: _delete)
          else
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert),
              color: Colors.white,
              onSelected: (val) {
                if (val == 'report') _reportAd();
                if (val == 'block') _blockAd();
              },
              itemBuilder: (_) => const [
                PopupMenuItem(
                  value: 'report',
                  child: Row(
                    children: [
                      Icon(Icons.flag_outlined, color: Colors.orange, size: 20),
                      SizedBox(width: 10),
                      Text('Signaler l annonce'),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 'block',
                  child: Row(
                    children: [
                      Icon(Icons.block, color: Colors.red, size: 20),
                      SizedBox(width: 10),
                      Text('Masquer cette annonce'),
                    ],
                  ),
                ),
              ],
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (a.photoPaths.isNotEmpty)
            SizedBox(
              height: 250,
              child: PageView.builder(
                itemCount: a.photoPaths.length,
                itemBuilder: (_, i) => ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: Image.file(File(a.photoPaths[i]),
                      fit: BoxFit.cover,
                      cacheWidth: 800,
                      cacheHeight: 800,
                      errorBuilder: (_, __, ___) => Container(
                            color: cat.color.withOpacity(0.3),
                            alignment: Alignment.center,
                            child: const Icon(Icons.broken_image,
                                size: 48, color: Colors.white),
                          )),
                ),
              ),
            )
          else
            Container(
              height: 220,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    cat.color.withOpacity(0.3),
                    cat.color.withOpacity(0.7)
                  ],
                ),
                borderRadius: BorderRadius.circular(18),
              ),
              alignment: Alignment.center,
              child: Text(cat.icon, style: const TextStyle(fontSize: 100)),
            ),
          const SizedBox(height: 18),
          Text(a.title,
              style:
                  const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Text(formatPrice(a.price),
              style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFFFF6B35))),
          const SizedBox(height: 4),
          Text('Publié ${a.timeAgo}',
              style: TextStyle(fontSize: 13, color: Colors.grey.shade600)),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              _pill('${cat.icon} ${cat.name}', cat.color),
              _pill(
                  a.type == 'vente' ? 'Vente' : 'Achat',
                  a.type == 'vente'
                      ? const Color(0xFF2A9D8F)
                      : const Color(0xFF457B9D)),
              _pill('${a.city}', const Color(0xFFF77F00)),
            ],
          ),
          const Divider(height: 36),
          const Text('Description',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
          const SizedBox(height: 8),
          Text(a.description,
              style: const TextStyle(height: 1.6, fontSize: 15)),
          const Divider(height: 36),
          const Text('Contact & Discussion',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
          const SizedBox(height: 8),
          Card(
            child: ListTile(
              leading: Container(
                width: 44,
                height: 44,
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                      colors: [Color(0xFF26D0CE), Color(0xFF2A9D8F)]),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.chat_bubble, color: Colors.white),
              ),
              title: const Text('Discuter avec le vendeur',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              subtitle: const Text('Ouvrir la messagerie instantanée'),
              trailing: const Icon(Icons.arrow_forward_ios, size: 16),
              onTap: _openChat,
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              leading: Container(
                width: 44,
                height: 44,
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                      colors: [Color(0xFFFF6B35), Color(0xFFFF3D71)]),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.phone, color: Colors.white),
              ),
              title: Text(a.contactPhone,
                  style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: const Text('Appuyez pour appeler'),
              trailing: const Icon(Icons.call, color: Color(0xFFFF6B35)),
              onTap: _call,
            ),
          ),
          const SizedBox(height: 26),
          if (!a.isMine) ...[
            FilledButton.icon(
              onPressed: _openChat,
              icon: const Icon(Icons.chat_bubble_outline),
              label: const Text('Envoyer un message'),
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFFF6B35),
                minimumSize: const Size.fromHeight(50),
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _call,
              icon: const Icon(Icons.call),
              label: const Text('Appeler directement'),
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFFFF6B35),
                side: const BorderSide(color: Color(0xFFFF6B35)),
                minimumSize: const Size.fromHeight(50),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
