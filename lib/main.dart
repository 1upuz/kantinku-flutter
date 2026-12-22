import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await DatabaseHelper.instance.database;
  runApp(const KantinKu());
}

// --- WARNA & HELPER ---
const orange = Color(0xFFF47B35);
const orangeDark = Color(0xFFD9621E);
const cream = Color(0xFFFFF8F0);
const darkText = Color(0xFF2D2A26);

String rupiah(int angka) {
  return 'Rp ${angka.toString().replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
        (m) => '.',
  )}';
}

String formatTanggal(DateTime t) {
  final jam = t.hour.toString().padLeft(2, '0');
  final mnt = t.minute.toString().padLeft(2, '0');
  return '${t.day}/${t.month}/${t.year} • $jam:$mnt';
}

// --- MODEL ---
class Food {
  final int id;
  final String nama;
  final String kategori;
  final int harga;
  final String gambar;
  final String deskripsi;

  const Food(
      this.id,
      this.nama,
      this.kategori,
      this.harga,
      this.gambar,
      this.deskripsi,
      );
}

const menu = [
  Food(
    1,
    'Nasi Ayam Geprek',
    'Makanan',
    15000,
    'https://images.unsplash.com/photo-1603133872878-684f208fb84b?w=500',
    'Nasi hangat dengan ayam crispy dan sambal geprek pedas mantap.',
  ),
  Food(
    2,
    'Nasi Goreng',
    'Makanan',
    14000,
    'https://images.unsplash.com/photo-1512058564366-18510be2db19?w=500',
    'Nasi goreng spesial dengan telur mata sapi dan kerupuk.',
  ),
  Food(
    3,
    'Mie Goreng',
    'Makanan',
    12000,
    'https://images.unsplash.com/photo-1569718212165-3a8278d5f624?w=500',
    'Mie goreng dengan bumbu khas kantin dan sayuran segar.',
  ),
  Food(
    4,
    'Chicken Katsu',
    'Makanan',
    18000,
    'https://images.unsplash.com/photo-1546833999-b9f581a1996d?w=500',
    'Ayam katsu crispy dengan saus spesial dan nasi pulen.',
  ),
  Food(
    5,
    'Es Teh Manis',
    'Minuman',
    5000,
    'https://images.unsplash.com/photo-1556679343-c7306c1976bc?w=500',
    'Teh manis dingin menyegarkan untuk melepas dahaga.',
  ),
  Food(
    6,
    'Es Jeruk',
    'Minuman',
    7000,
    'https://images.unsplash.com/photo-1513558161293-cdaf765edfd4?w=500',
    'Minuman jeruk peras segar dengan es batu.',
  ),
];

class Pesanan {
  final int id;
  final String username;
  final Map<int, int> barang;
  final int total;
  final String metodeBayar;
  final int uangBayar;
  final int kembalian;
  final DateTime tanggal;
  int status; // 0: Diproses, 1: Siap Diambil, 2: Selesai

  Pesanan({
    required this.id,
    required this.username,
    required this.barang,
    required this.total,
    required this.metodeBayar,
    required this.uangBayar,
    required this.kembalian,
    required this.tanggal,
    this.status = 0,
  });

  Map<String, dynamic> toMap() {
    final jsonBarang = barang.map((k, v) => MapEntry(k.toString(), v));
    return {
      'id': id,
      'username': username,
      'barang': jsonEncode(jsonBarang),
      'total': total,
      'metode_bayar': metodeBayar,
      'uang_bayar': uangBayar,
      'kembalian': kembalian,
      'tanggal': tanggal.toIso8601String(),
      'status': status,
    };
  }

  factory Pesanan.fromMap(Map<String, dynamic> map) {
    final decoded = jsonDecode(map['barang']) as Map<String, dynamic>;
    final barangMap = decoded.map((k, v) => MapEntry(int.parse(k), v as int));
    return Pesanan(
      id: map['id'] as int,
      username: map['username'] as String,
      barang: barangMap,
      total: map['total'] as int,
      metodeBayar: map['metode_bayar'] as String,
      uangBayar: map['uang_bayar'] as int,
      kembalian: map['kembalian'] as int,
      tanggal: DateTime.parse(map['tanggal'] as String),
      status: map['status'] as int,
    );
  }
}

// --- DATABASE SQLITE ---
class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('kantinku.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = p.join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE users (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            username TEXT UNIQUE NOT NULL,
            nama TEXT NOT NULL,
            password TEXT NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE pesanan (
            id INTEGER PRIMARY KEY,
            username TEXT NOT NULL,
            barang TEXT NOT NULL,
            total INTEGER NOT NULL,
            metode_bayar TEXT NOT NULL,
            uang_bayar INTEGER NOT NULL,
            kembalian INTEGER NOT NULL,
            tanggal TEXT NOT NULL,
            status INTEGER NOT NULL
          )
        ''');

        // Akun default untuk pengujian
        await db.insert('users', {
          'username': 'admin',
          'nama': 'Mahasiswa Kantin',
          'password': '1234',
        });
      },
    );
  }

  Future? loginUser(String username, String password) async {
    final db = await database;
    final res = await db.query(
      'users',
      where: 'username = ? AND password = ?',
      whereArgs: [username, password],
    );
    return res.isNotEmpty ? res.first : null;
  }

  Future<bool> registerUser(String username, String nama, String password) async {
    final db = await database;
    try {
      await db.insert('users', {
        'username': username,
        'nama': nama,
        'password': password,
      });
      return true;
    } catch (_) {
      return false; // Username sudah digunakan
    }
  }

  Future<void> tambahPesanan(Pesanan pesanan) async {
    final db = await database;
    await db.insert('pesanan', pesanan.toMap());
  }

  Future<List<Pesanan>> ambilPesanan(String username) async {
    final db = await database;
    final res = await db.query(
      'pesanan',
      where: 'username = ?',
      whereArgs: [username],
      orderBy: 'id DESC',
    );
    return res.map((e) => Pesanan.fromMap(e)).toList();
  }

  Future<void> updateStatusPesanan(int id, int statusBaru) async {
    final db = await database;
    await db.update(
      'pesanan',
      {'status': statusBaru},
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}

// --- APP ROOT ---
class KantinKu extends StatelessWidget {
  const KantinKu({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'KantinKu',
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: cream,
        colorScheme: ColorScheme.fromSeed(
          seedColor: orange,
          primary: orange,
        ),
        fontFamily: 'Roboto',
      ),
      home: const HalamanLogin(),
    );
  }
}

// --- HALAMAN LOGIN & REGISTER ---
class HalamanLogin extends StatefulWidget {
  const HalamanLogin({super.key});

  @override
  State<HalamanLogin> createState() => _HalamanLoginState();
}

class _HalamanLoginState extends State<HalamanLogin> {
  final _userCtrl = TextEditingController();
  final _namaCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _modeDaftar = false;
  bool _sembunyiPass = true;
  bool _loading = false;

  Future<void> _prosesAuth() async {
    final username = _userCtrl.text.trim();
    final password = _passCtrl.text.trim();
    final nama = _namaCtrl.text.trim();

    if (username.isEmpty || password.isEmpty || (_modeDaftar && nama.isEmpty)) {
      _pesan('Semua kolom wajib diisi!', Colors.red);
      return;
    }

    setState(() => _loading = true);

    if (_modeDaftar) {
      final berhasil = await DatabaseHelper.instance.registerUser(username, nama, password);
      setState(() => _loading = false);
      if (berhasil) {
        _pesan('Akun berhasil dibuat! Silakan login.', Colors.green);
        setState(() {
          _modeDaftar = false;
          _passCtrl.clear();
        });
      } else {
        _pesan('Username sudah terdaftar!', Colors.red);
      }
    } else {
      final user = await DatabaseHelper.instance.loginUser(username, password);
      setState(() => _loading = false);
      if (user != null && mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => HalamanUtama(
              username: user['username'] as String,
              namaUser: user['nama'] as String,
            ),
          ),
        );
      } else {
        _pesan('Username atau password salah!', Colors.red);
      }
    }
  }

  void _pesan(String teks, Color warna) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(teks), backgroundColor: warna),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [orange, Color(0xFFFFA964)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: orange.withAlpha(80),
                        blurRadius: 20,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: const Icon(Icons.restaurant, size: 52, color: Colors.white),
                ),
                const SizedBox(height: 18),
                const Text(
                  'KantinKu',
                  style: TextStyle(fontSize: 30, fontWeight: FontWeight.bold, color: darkText),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Pesan makanan kampus tanpa antre',
                  style: TextStyle(color: Colors.grey, fontSize: 14),
                ),
                const SizedBox(height: 30),
                Container(
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withAlpha(15),
                        blurRadius: 20,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _modeDaftar ? 'Buat Akun Baru' : 'Masuk ke Akun',
                        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: darkText),
                      ),
                      const SizedBox(height: 18),
                      if (_modeDaftar) ...[
                        _inputField(_namaCtrl, 'Nama Lengkap', Icons.badge_outlined),
                        const SizedBox(height: 14),
                      ],
                      _inputField(_userCtrl, 'Username', Icons.person_outline),
                      const SizedBox(height: 14),
                      TextField(
                        controller: _passCtrl,
                        obscureText: _sembunyiPass,
                        decoration: InputDecoration(
                          labelText: 'Password',
                          prefixIcon: const Icon(Icons.lock_outline, color: orange),
                          suffixIcon: IconButton(
                            onPressed: () => setState(() => _sembunyiPass = !_sembunyiPass),
                            icon: Icon(_sembunyiPass ? Icons.visibility_off : Icons.visibility),
                          ),
                          filled: true,
                          fillColor: cream,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: _loading ? null : _prosesAuth,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: orange,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 15),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          ),
                          child: _loading
                              ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                          )
                              : Text(
                            _modeDaftar ? 'Daftar Sekarang' : 'Masuk',
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Center(
                        child: TextButton(
                          onPressed: () => setState(() => _modeDaftar = !_modeDaftar),
                          child: Text(
                            _modeDaftar ? 'Sudah punya akun? Masuk' : 'Belum punya akun? Daftar',
                            style: const TextStyle(color: orange, fontWeight: FontWeight.w600),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (!_modeDaftar) ...[
                  const SizedBox(height: 16),
                  Text(
                    'Akun demo: username "admin" | password "1234"',
                    style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _inputField(TextEditingController ctrl, String label, IconData icon) {
    return TextField(
      controller: ctrl,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: orange),
        filled: true,
        fillColor: cream,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }
}

// --- HALAMAN UTAMA ---
class HalamanUtama extends StatefulWidget {
  final String username;
  final String namaUser;

  const HalamanUtama({
    super.key,
    required this.username,
    required this.namaUser,
  });

  @override
  State<HalamanUtama> createState() => _HalamanUtamaState();
}

class _HalamanUtamaState extends State<HalamanUtama> {
  int halaman = 0;
  String kategori = 'Semua';
  String pencarian = '';

  final Map<int, int> keranjang = {};
  List<Pesanan> daftarPesanan = [];

  @override
  void initState() {
    super.initState();
    _muatPesanan();
  }

  Future<void> _muatPesanan() async {
    final data = await DatabaseHelper.instance.ambilPesanan(widget.username);
    setState(() => daftarPesanan = data);
  }

  int get totalKeranjang => keranjang.entries.fold(0, (sum, item) {
    final makanan = menu.firstWhere((m) => m.id == item.key);
    return sum + makanan.harga * item.value;
  });

  int get jumlahKeranjang => keranjang.values.fold(0, (sum, jumlah) => sum + jumlah);

  void tambah(Food food) {
    setState(() {
      keranjang[food.id] = (keranjang[food.id] ?? 0) + 1;
    });
  }

  void ubahJumlah(int id, int perubahan) {
    setState(() {
      final jumlah = (keranjang[id] ?? 0) + perubahan;
      if (jumlah <= 0) {
        keranjang.remove(id);
      } else {
        keranjang[id] = jumlah;
      }
    });
  }

  Future<void> ubahStatus(Pesanan pesanan) async {
    if (pesanan.status < 2) {
      final statusBaru = pesanan.status + 1;
      await DatabaseHelper.instance.updateStatusPesanan(pesanan.id, statusBaru);
      await _muatPesanan();
    }
  }

  void _logout() {
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const HalamanLogin()),
          (route) => false,
    );
  }

  // --- MODAL PEMBAYARAN ---
  void bukaPembayaran() {
    String metode = 'Tunai';
    final bayarCtrl = TextEditingController(text: totalKeranjang.toString());

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final uangBayar = int.tryParse(bayarCtrl.text) ?? 0;
            final kembalian = metode == 'Tunai' ? (uangBayar - totalKeranjang) : 0;

            return Padding(
              padding: EdgeInsets.only(
                left: 22,
                right: 22,
                top: 22,
                bottom: MediaQuery.of(context).viewInsets.bottom + 24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 45,
                      height: 5,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'Pembayaran',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: darkText),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Total yang harus dibayar: ${rupiah(totalKeranjang)}',
                    style: const TextStyle(color: orange, fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  const SizedBox(height: 18),
                  const Text('Pilih Metode Pembayaran', style: TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 10,
                    children: ['Tunai', 'QRIS', 'E-Wallet'].map((m) {
                      final dipilih = metode == m;
                      return ChoiceChip(
                        label: Text(m),
                        selected: dipilih,
                        selectedColor: orange,
                        labelStyle: TextStyle(
                          color: dipilih ? Colors.white : darkText,
                          fontWeight: FontWeight.w600,
                        ),
                        onSelected: (_) {
                          setModalState(() {
                            metode = m;
                            if (m != 'Tunai') {
                              bayarCtrl.text = totalKeranjang.toString();
                            }
                          });
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),
                  if (metode == 'Tunai') ...[
                    TextField(
                      controller: bayarCtrl,
                      keyboardType: TextInputType.number,
                      onChanged: (_) => setModalState(() {}),
                      decoration: InputDecoration(
                        labelText: 'Nominal Uang Tunai (Rp)',
                        prefixIcon: const Icon(Icons.payments_outlined, color: orange),
                        filled: true,
                        fillColor: cream,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Kembalian', style: TextStyle(color: Colors.grey)),
                        Text(
                          kembalian >= 0 ? rupiah(kembalian) : 'Uang kurang!',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: kembalian >= 0 ? Colors.green : Colors.red,
                          ),
                        ),
                      ],
                    ),
                  ] else
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: cream,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            metode == 'QRIS' ? Icons.qr_code_2 : Icons.account_balance_wallet,
                            color: orange,
                            size: 32,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'Pembayaran $metode otomatis terverifikasi sebesar ${rupiah(totalKeranjang)}.',
                              style: const TextStyle(fontSize: 13),
                            ),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 22),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: orange,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 15),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      onPressed: () async {
                        if (metode == 'Tunai' && uangBayar < totalKeranjang) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Nominal uang tunai kurang!'),
                              backgroundColor: Colors.red,
                            ),
                          );
                          return;
                        }

                        final pesananBaru = Pesanan(
                          id: DateTime.now().millisecondsSinceEpoch,
                          username: widget.username,
                          barang: Map<int, int>.from(keranjang),
                          total: totalKeranjang,
                          metodeBayar: metode,
                          uangBayar: metode == 'Tunai' ? uangBayar : totalKeranjang,
                          kembalian: kembalian >= 0 ? kembalian : 0,
                          tanggal: DateTime.now(),
                        );

                        await DatabaseHelper.instance.tambahPesanan(pesananBaru);
                        if (!mounted) return;
                        Navigator.pop(context); // tutup modal pembayaran
                        setState(() {
                          keranjang.clear();
                          halaman = 2;
                        });
                        await _muatPesanan();
                        if (!mounted) return;
                        tampilkanStruk(pesananBaru);
                      },
                      child: const Text(
                        'Konfirmasi & Bayar',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  // --- DIALOG DETAIL STRUK ---
  void tampilkanStruk(Pesanan pesanan) {
    final kode = pesanan.id.toString().substring(pesanan.id.toString().length - 6);
    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.check_circle, color: Colors.green, size: 54),
                const SizedBox(height: 8),
                const Text(
                  'STRUK PEMBAYARAN',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, letterSpacing: 1),
                ),
                const Text('KantinKu • Kampus', style: TextStyle(color: Colors.grey, fontSize: 12)),
                const Divider(height: 24, thickness: 1),
                _barisStruk('No. Pesanan', '#$kode'),
                _barisStruk('Pemesan', widget.namaUser),
                _barisStruk('Tanggal', formatTanggal(pesanan.tanggal)),
                _barisStruk('Metode', pesanan.metodeBayar),
                const Divider(height: 22),
                ...pesanan.barang.entries.map((entry) {
                  final food = menu.firstWhere((m) => m.id == entry.key);
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(child: Text('${food.nama} x${entry.value}')),
                        Text(rupiah(food.harga * entry.value)),
                      ],
                    ),
                  );
                }),
                const Divider(height: 22),
                _barisStruk('Total', rupiah(pesanan.total), bold: true, warna: orange),
                _barisStruk('Dibayar', rupiah(pesanan.uangBayar)),
                _barisStruk('Kembalian', rupiah(pesanan.kembalian)),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: orange,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Tutup Struk'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _barisStruk(String label, String nilai, {bool bold = false, Color? warna}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(color: Colors.grey.shade700, fontWeight: bold ? FontWeight.bold : FontWeight.normal)),
          Text(nilai, style: TextStyle(fontWeight: bold ? FontWeight.bold : FontWeight.w600, color: warna ?? darkText)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      beranda(),
      halamanKeranjang(),
      halamanPesanan(),
      halamanRiwayat(),
    ];

    return Scaffold(
      body: SafeArea(child: pages[halaman]),
      bottomNavigationBar: NavigationBar(
        backgroundColor: Colors.white,
        indicatorColor: orange.withAlpha(45),
        selectedIndex: halaman,
        onDestinationSelected: (i) => setState(() => halaman = i),
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home, color: orange),
            label: 'Beranda',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: jumlahKeranjang > 0,
              label: Text('$jumlahKeranjang'),
              child: const Icon(Icons.shopping_bag_outlined),
            ),
            selectedIcon: Badge(
              isLabelVisible: jumlahKeranjang > 0,
              label: Text('$jumlahKeranjang'),
              child: const Icon(Icons.shopping_bag, color: orange),
            ),
            label: 'Keranjang',
          ),
          const NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long, color: orange),
            label: 'Pesanan',
          ),
          const NavigationDestination(
            icon: Icon(Icons.history),
            selectedIcon: Icon(Icons.history, color: orange),
            label: 'Riwayat',
          ),
        ],
      ),
    );
  }

  Widget beranda() {
    final daftar = menu.where((food) {
      final cocokKategori = kategori == 'Semua' || food.kategori == kategori;
      final cocokCari = food.nama.toLowerCase().contains(pencarian.toLowerCase());
      return cocokKategori && cocokCari;
    }).toList();

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: orange.withAlpha(30),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.restaurant, color: orange, size: 28),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Halo, ${widget.namaUser}',
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: darkText),
                            overflow: TextOverflow.ellipsis,
                          ),
                          const Text('Mau makan apa hari ini?', style: TextStyle(color: Colors.grey, fontSize: 13)),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Keluar',
                      onPressed: _logout,
                      icon: const Icon(Icons.logout, color: Colors.grey),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [orangeDark, orange, Color(0xFFFFB477)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(22),
                    boxShadow: [
                      BoxShadow(
                        color: orange.withAlpha(70),
                        blurRadius: 16,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'LAPAR DI KAMPUS?',
                        style: TextStyle(color: Colors.white70, fontWeight: FontWeight.w600, fontSize: 12),
                      ),
                      SizedBox(height: 6),
                      Text(
                        'Pesan makananmu sekarang!',
                        style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Bayar praktis & tidak perlu antre lama.',
                        style: TextStyle(color: Colors.white, fontSize: 13),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                TextField(
                  onChanged: (v) => setState(() => pencarian = v),
                  decoration: InputDecoration(
                    hintText: 'Cari makanan atau minuman...',
                    prefixIcon: const Icon(Icons.search, color: orange),
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(vertical: 14),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Wrap(
                  spacing: 10,
                  children: ['Semua', 'Makanan', 'Minuman'].map((k) {
                    final aktif = kategori == k;
                    return ChoiceChip(
                      label: Text(k),
                      selected: aktif,
                      selectedColor: orange,
                      backgroundColor: Colors.white,
                      side: BorderSide.none,
                      labelStyle: TextStyle(
                        color: aktif ? Colors.white : darkText,
                        fontWeight: FontWeight.w600,
                      ),
                      onSelected: (_) => setState(() => kategori = k),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 18),
                const Text(
                  'Menu Favorit',
                  style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold, color: darkText),
                ),
                const SizedBox(height: 10),
              ],
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          sliver: SliverGrid(
            delegate: SliverChildBuilderDelegate(
                  (context, index) => kartuMenu(daftar[index]),
              childCount: daftar.length,
            ),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 14,
              crossAxisSpacing: 14,
              childAspectRatio: 0.72,
            ),
          ),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: 24)),
      ],
    );
  }

  Widget kartuMenu(Food food) {
    return GestureDetector(
      onTap: () => detailMenu(food),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withAlpha(12),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
                child: Image.network(
                  food.gambar,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => const Center(
                    child: Icon(Icons.restaurant, size: 48, color: orange),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    food.nama,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.bold, color: darkText),
                  ),
                  Text(food.kategori, style: const TextStyle(color: Colors.grey, fontSize: 12)),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          rupiah(food.harga),
                          style: const TextStyle(color: orange, fontWeight: FontWeight.bold),
                        ),
                      ),
                      InkWell(
                        onTap: () {
                          tambah(food);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('${food.nama} ditambahkan'),
                              duration: const Duration(seconds: 1),
                            ),
                          );
                        },
                        child: const CircleAvatar(
                          radius: 16,
                          backgroundColor: orange,
                          child: Icon(Icons.add, color: Colors.white, size: 18),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void detailMenu(Food food) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Image.network(
                food.gambar,
                height: 190,
                width: double.infinity,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(height: 16),
            Text(food.nama, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: darkText)),
            const SizedBox(height: 8),
            Text(food.deskripsi, style: TextStyle(color: Colors.grey.shade700)),
            const SizedBox(height: 12),
            Text(
              rupiah(food.harga),
              style: const TextStyle(color: orange, fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: orange,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: () {
                  Navigator.pop(context);
                  tambah(food);
                },
                child: const Text('Tambah ke Keranjang', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ),
            const SizedBox(height: 10),
          ],
        ),
      ),
    );
  }

  Widget judulHalaman(String judul) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 18),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(color: Colors.black.withAlpha(10), blurRadius: 8, offset: const Offset(0, 2)),
        ],
      ),
      child: Text(judul, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: darkText)),
    );
  }

  Widget kosong(IconData icon, String judul, String pesan) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: orange.withAlpha(25),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 56, color: orange),
          ),
          const SizedBox(height: 16),
          Text(judul, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: darkText)),
          const SizedBox(height: 6),
          Text(pesan, style: const TextStyle(color: Colors.grey)),
        ],
      ),
    );
  }

  Widget halamanKeranjang() {
    return Column(
      children: [
        judulHalaman('Keranjang Belanja'),
        Expanded(
          child: keranjang.isEmpty
              ? kosong(Icons.shopping_bag_outlined, 'Keranjang Kosong', 'Silakan pilih menu makanan favoritmu.')
              : ListView(
            padding: const EdgeInsets.all(18),
            children: keranjang.entries.map((entry) {
              final food = menu.firstWhere((m) => m.id == entry.key);
              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(color: Colors.black.withAlpha(10), blurRadius: 8, offset: const Offset(0, 3)),
                  ],
                ),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.network(
                        food.gambar,
                        width: 64,
                        height: 64,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const Icon(Icons.restaurant, color: orange),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(food.nama, style: const TextStyle(fontWeight: FontWeight.bold, color: darkText)),
                          const SizedBox(height: 4),
                          Text(rupiah(food.harga), style: const TextStyle(color: orange, fontWeight: FontWeight.w600)),
                        ],
                      ),
                    ),
                    Row(
                      children: [
                        IconButton(
                          onPressed: () => ubahJumlah(food.id, -1),
                          icon: const Icon(Icons.remove_circle_outline, color: Colors.grey),
                        ),
                        Text('${entry.value}', style: const TextStyle(fontWeight: FontWeight.bold)),
                        IconButton(
                          onPressed: () => ubahJumlah(food.id, 1),
                          icon: const Icon(Icons.add_circle, color: orange),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ),
        if (keranjang.isNotEmpty)
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(color: Colors.black.withAlpha(15), blurRadius: 12, offset: const Offset(0, -4)),
              ],
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Total Pembayaran', style: TextStyle(fontWeight: FontWeight.w500)),
                    Text(
                      rupiah(totalKeranjang),
                      style: const TextStyle(color: orange, fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: orange,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    onPressed: bukaPembayaran,
                    child: const Text('Lanjut ke Pembayaran', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget halamanPesanan() {
    final aktif = daftarPesanan.where((p) => p.status < 2).toList();
    return Column(
      children: [
        judulHalaman('Pesanan Saya'),
        Expanded(
          child: aktif.isEmpty
              ? kosong(Icons.receipt_long, 'Belum Ada Pesanan', 'Pesanan aktif akan muncul di sini.')
              : ListView(
            padding: const EdgeInsets.all(18),
            children: aktif.map((p) => kartuPesanan(p, true)).toList(),
          ),
        ),
      ],
    );
  }

  Widget halamanRiwayat() {
    final selesai = daftarPesanan.where((p) => p.status == 2).toList();
    return Column(
      children: [
        judulHalaman('Riwayat Transaksi'),
        Expanded(
          child: selesai.isEmpty
              ? kosong(Icons.history, 'Belum Ada Riwayat', 'Pesanan selesai akan muncul di sini.')
              : ListView(
            padding: const EdgeInsets.all(18),
            children: selesai.map((p) => kartuPesanan(p, false)).toList(),
          ),
        ),
      ],
    );
  }

  Widget kartuPesanan(Pesanan pesanan, bool aktif) {
    const labelStatus = ['Diproses', 'Siap Diambil', 'Selesai'];
    final warnaStatus = pesanan.status == 2 ? Colors.green : orange;
    final kode = pesanan.id.toString().substring(pesanan.id.toString().length - 6);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(color: Colors.black.withAlpha(12), blurRadius: 10, offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Pesanan #$kode', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: warnaStatus.withAlpha(30),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  labelStatus[pesanan.status],
                  style: TextStyle(color: warnaStatus, fontWeight: FontWeight.bold, fontSize: 12),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '${formatTanggal(pesanan.tanggal)} • ${pesanan.metodeBayar}',
            style: const TextStyle(color: Colors.grey, fontSize: 12),
          ),
          const Divider(height: 20),
          ...pesanan.barang.entries.map((entry) {
            final food = menu.firstWhere((m) => m.id == entry.key);
            return Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('${food.nama} x${entry.value}'),
                  Text(rupiah(food.harga * entry.value)),
                ],
              ),
            );
          }),
          const Divider(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Total Pembayaran', style: TextStyle(fontWeight: FontWeight.w500)),
              Text(rupiah(pesanan.total), style: const TextStyle(color: orange, fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => tampilkanStruk(pesanan),
                  icon: const Icon(Icons.receipt, size: 18),
                  label: const Text('Lihat Struk'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: orange,
                    side: const BorderSide(color: orange),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
              if (aktif) ...[
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: orange,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: () => ubahStatus(pesanan),
                    child: Text(
                      pesanan.status == 0 ? 'Siap Diambil' : 'Selesaikan',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}