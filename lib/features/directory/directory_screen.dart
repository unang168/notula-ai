import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:notula_ai/core/database/app_database.dart';
import 'package:notula_ai/core/providers/app_providers.dart';
import 'package:notula_ai/core/theme/app_theme.dart';
import 'package:notula_ai/core/utils/formatters.dart';

class DirectoryScreen extends ConsumerWidget {
  const DirectoryScreen({super.key});

  Future<void> _showPersonSheet(
    BuildContext context,
    WidgetRef ref, {
    PeopleTableData? existing,
  }) async {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final aliasCtrl = TextEditingController(text: existing?.aliases ?? '');
    final deptCtrl = TextEditingController(text: existing?.department ?? '');
    final phoneCtrl = TextEditingController(text: existing?.phoneWa ?? '');
    final emailCtrl = TextEditingController(text: existing?.email ?? '');
    var role = existing?.role ?? 'MANAGER';
    var isSelf = existing?.isSelf ?? false;

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            0,
            20,
            MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      existing == null
                          ? 'Tambah BOD / Manager / PIC'
                          : 'Edit Kontak PIC',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (existing != null)
                      IconButton(
                        icon: const Icon(
                          Icons.delete_outline_rounded,
                          color: AppColors.danger,
                        ),
                        onPressed: () async {
                          Navigator.pop(ctx, false);
                          await ref
                              .read(databaseProvider)
                              .softDeletePerson(existing.id);
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Nama Lengkap *',
                    hintText: 'Contoh: Budi Santoso',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: aliasCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Panggilan / Alias (Pisahkan koma)',
                    hintText: 'Pak Budi, Mas Budi IT (membantu akurasi AI)',
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: role,
                        decoration: const InputDecoration(labelText: 'Peran'),
                        items: const [
                          DropdownMenuItem(
                            value: 'BOD',
                            child: Text('BOD / Direksi'),
                          ),
                          DropdownMenuItem(
                            value: 'MANAGER',
                            child: Text('Manager'),
                          ),
                          DropdownMenuItem(
                            value: 'STAFF',
                            child: Text('Tim / PIC'),
                          ),
                          DropdownMenuItem(
                            value: 'EXTERNAL',
                            child: Text('Eksternal'),
                          ),
                        ],
                        onChanged: (v) {
                          if (v != null) setModalState(() => role = v);
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: deptCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Departemen',
                          hintText: 'Finance / IT / Ops',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: phoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Nomor WhatsApp (untuk Follow-Up 1 Ketuk)',
                    hintText: '0812xxxxxxxx',
                    prefixIcon: Icon(Icons.phone_outlined),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Email (Opsional)',
                    prefixIcon: Icon(Icons.email_outlined),
                  ),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Ini Profil Saya (Manager Pengguna App)'),
                  subtitle: const Text(
                    'AI otomatis menandai tugas Anda ke tab "Tugas Saya".',
                    style: TextStyle(fontSize: 12),
                  ),
                  value: isSelf,
                  onChanged: (v) => setModalState(() => isSelf = v),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () => Navigator.pop(ctx, true),
                    child: const Text('Simpan ke Direktori'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    if (saved == true && nameCtrl.text.trim().isNotEmpty) {
      await ref.read(databaseProvider).upsertPerson(
            id: existing?.id,
            name: nameCtrl.text.trim(),
            aliases: aliasCtrl.text.trim(),
            role: role,
            department: deptCtrl.text.trim(),
            phoneWa: phoneCtrl.text.trim(),
            email: emailCtrl.text.trim(),
            isSelf: isSelf,
          );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final peopleAsync = ref.watch(peopleListProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Direktori BOD & Manager'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showPersonSheet(context, ref),
        backgroundColor: AppColors.primaryButtonBg(context),
        foregroundColor: Colors.white,
        icon: const Icon(Icons.person_add_alt_1_rounded),
        label: const Text('Tambah PIC'),
      ),
      body: peopleAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (people) {
          if (people.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.groups_2_outlined,
                      size: 56,
                      color: Theme.of(context)
                          .colorScheme
                          .onSurfaceVariant
                          .withValues(alpha: 0.45),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Direktori Masih Kosong',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Daftarkan BOD, rekan Manager, dan profil Anda sendiri di sini. AI akan mengenali nama mereka secara akurat dan tombol Follow-Up WA akan langsung terarah ke nomor mereka.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
            itemCount: people.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (_, i) {
              final p = people[i];
              final roleColor = switch (p.role) {
                'BOD' => AppColors.bodAccent(context),
                'MANAGER' => AppColors.primaryAccent(context),
                _ => AppColors.tealAccent(context),
              };
              return Card(
                child: ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  leading: CircleAvatar(
                    backgroundColor: roleColor.withValues(alpha: 0.14),
                    child: Text(
                      p.name.isNotEmpty ? p.name[0].toUpperCase() : '?',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: roleColor,
                      ),
                    ),
                  ),
                  title: Row(
                    children: [
                      Expanded(
                        child: Text(
                          p.name,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                      if (p.isSelf)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primaryAccent(context)
                                .withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            'SAYA',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: AppColors.primaryAccent(context),
                            ),
                          ),
                        ),
                    ],
                  ),
                  subtitle: Text(
                    [
                      AppFormatters.roleLabel(p.role),
                      if (p.department.isNotEmpty) p.department,
                      if (p.phoneWa.isNotEmpty) 'WA: ${p.phoneWa}',
                    ].join(' • '),
                    style: const TextStyle(fontSize: 12),
                  ),
                  trailing: const Icon(Icons.edit_outlined, size: 18),
                  onTap: () => _showPersonSheet(context, ref, existing: p),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
