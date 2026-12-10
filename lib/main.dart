import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart' as sqflite_ffi;
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart'
    as sqflite_ffi_web;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (kIsWeb) {
    databaseFactory = sqflite_ffi_web.databaseFactoryFfiWeb;
  } else if (defaultTargetPlatform == TargetPlatform.windows ||
      defaultTargetPlatform == TargetPlatform.linux ||
      defaultTargetPlatform == TargetPlatform.macOS) {
    sqflite_ffi.sqfliteFfiInit();
    sqflite_ffi.databaseFactory = sqflite_ffi.databaseFactoryFfi;
  }

  runApp(const MyApp());
}

Widget _fasilitas(IconData icon, String label) {
  return Expanded(
    child: Column(
      children: [
        Icon(icon, size: 50, color: Colors.blue),
        const SizedBox(height: 8),
        Text(
          label,
          textAlign: TextAlign.center,
          style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w300),
        ),
      ],
    ),
  );
}

Widget _kamarCard(
  BuildContext context,
  String nama,
  String harga,
  String imagePath,
) {
  // Tag Hero dari nama kamar, supaya tiap kartu punya tag BEDA
  final heroTag = 'kamar-$nama';

  return Expanded(
    child: Card(
      margin: const EdgeInsets.all(8),
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          Navigator.push(
            context,
            PageRouteBuilder(
              transitionDuration: const Duration(milliseconds: 600),
              pageBuilder: (context, animation, secondaryAnimation) =>
                  DetailPage(
                    nama: nama,
                    harga: harga,
                    imagePath: imagePath,
                    heroTag: heroTag,
                  ),
              transitionsBuilder:
                  (context, animation, secondaryAnimation, child) {
                    const begin = Offset(0.0, 1.0);
                    const end = Offset.zero;
                    const curve = Curves.easeInOut;
                    var tween = Tween(
                      begin: begin,
                      end: end,
                    ).chain(CurveTween(curve: curve));
                    return SlideTransition(
                      position: animation.drive(tween),
                      child: child,
                    );
                  },
            ),
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Hero(
                tag: heroTag,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.asset(
                    imagePath,
                    width: double.infinity,
                    height: 100,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => Container(
                      height: 100,
                      width: double.infinity,
                      color: Colors.grey.shade300,
                      child: const Center(
                        child: Icon(
                          Icons.image_not_supported,
                          color: Colors.grey,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                nama,
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                harga,
                style: GoogleFonts.poppins(color: Colors.grey, fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

enum StatusPembayaran { menungguKonfirmasi, terkonfirmasi }

class Booking {
  final String id;
  final String namaPemesan;
  final String tipeKamar;
  final int hargaKamar;
  final DateTime dibuatPada;
  final StatusPembayaran statusPembayaran;

  const Booking({
    required this.id,
    required this.namaPemesan,
    required this.tipeKamar,
    required this.hargaKamar,
    required this.dibuatPada,
    required this.statusPembayaran,
  });

  Booking copyWith({StatusPembayaran? statusPembayaran}) {
    return Booking(
      id: id,
      namaPemesan: namaPemesan,
      tipeKamar: tipeKamar,
      hargaKamar: hargaKamar,
      dibuatPada: dibuatPada,
      statusPembayaran: statusPembayaran ?? this.statusPembayaran,
    );
  }

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'nama_pemesan': namaPemesan,
      'tipe_kamar': tipeKamar,
      'harga_kamar': hargaKamar,
      'dibuat_pada': dibuatPada.toIso8601String(),
      'status_pembayaran': statusPembayaran.name,
    };
  }

  factory Booking.fromMap(Map<String, Object?> map) {
    return Booking(
      id: map['id'] as String,
      namaPemesan: map['nama_pemesan'] as String,
      tipeKamar: map['tipe_kamar'] as String,
      hargaKamar: map['harga_kamar'] as int,
      dibuatPada: DateTime.parse(map['dibuat_pada'] as String),
      statusPembayaran: StatusPembayaran.values.byName(
        map['status_pembayaran'] as String,
      ),
    );
  }
}

class BookingDatabase {
  BookingDatabase._();

  static final BookingDatabase instance = BookingDatabase._();

  Future<Database>? _databaseFuture;

  Future<Database> get database async {
    final existing = _databaseFuture;
    if (existing != null) return existing;

    final pending = _openDatabase();
    _databaseFuture = pending;
    try {
      return await pending;
    } catch (_) {
      _databaseFuture = null;
      rethrow;
    }
  }

  Future<Database> _openDatabase() async {
    final databasePath = path.join(
      await getDatabasesPath(),
      'anugerah_booking.db',
    );
    return openDatabase(
      databasePath,
      version: 1,
      onCreate: (database, version) async {
        await database.execute('''
          CREATE TABLE bookings (
            id TEXT PRIMARY KEY,
            nama_pemesan TEXT NOT NULL,
            tipe_kamar TEXT NOT NULL,
            harga_kamar INTEGER NOT NULL,
            dibuat_pada TEXT NOT NULL,
            status_pembayaran TEXT NOT NULL
          )
        ''');
      },
    );
  }

  Future<void> simpanBooking(Booking booking) async {
    final db = await database;
    await db.insert('bookings', booking.toMap());
  }

  Future<List<Booking>> ambilSemuaBooking() async {
    final db = await database;
    final rows = await db.query('bookings', orderBy: 'dibuat_pada DESC');
    return rows.map(Booking.fromMap).toList();
  }

  Future<void> konfirmasiPembayaran(String id) async {
    final db = await database;
    final jumlahBaris = await db.update(
      'bookings',
      {'status_pembayaran': StatusPembayaran.terkonfirmasi.name},
      where: 'id = ? AND status_pembayaran = ?',
      whereArgs: [id, StatusPembayaran.menungguKonfirmasi.name],
    );
    if (jumlahBaris != 1) {
      throw StateError('Booking tidak ditemukan atau sudah dikonfirmasi.');
    }
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(fontFamily: GoogleFonts.poppins().fontFamily),
      home: const Homepage(),
    );
  }
}

class Homeheader extends StatelessWidget {
  const Homeheader({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      // Header biru melengkung, menempel di atas
      width: double.infinity,
      height: 250,
      decoration: const BoxDecoration(
        color: Colors.blue,
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(50),
          bottomRight: Radius.circular(50),
        ),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.home, color: Colors.white, size: 28),
                  const SizedBox(width: 8),
                  // Nama branding Anugerah Co & Living disamping logo
                  Text(
                    'Anugerah Co & Living',
                    style: GoogleFonts.poppins(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.start,
                children: [
                  Text(
                    'Selamat Datang!',
                    style: GoogleFonts.poppins(
                      fontSize: 25,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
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
}

// Body menampilkan gambar kos Anugerah 3 lantai
class Homebody extends StatelessWidget {
  const Homebody({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.only(top: 135),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Gambar kos tammpak depan dan alamat dari anugerah kos
            Align(
              alignment: Alignment.topCenter,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(30),
                child: Stack(
                  children: [
                    Image.asset(
                      'assets/images/Image_kos_anugerah_3_lantai.jpg',
                      width: 375,
                      height: 200,
                      fit: BoxFit.cover,
                    ),
                    Positioned(
                      bottom: 0,
                      left: 0,
                      right: 0,
                      child: Container(
                        color: Colors.black.withOpacity(0.5),
                        padding: const EdgeInsets.all(8.0),
                        child: Text(
                          'Jl.Affandi no.8 Mrican, Caturtunggal,\nDepok, Sleman, Yogyakarta',
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            fontWeight: FontWeight.w300,
                            color: Colors.white,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 20),

            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      // Judul pada bagian fasilitas anugerah co-living
                      Text(
                        'Fasilitas Anugerah Co & Living',
                        style: GoogleFonts.poppins(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(width: 6),
                      const Icon(
                        Icons.info_outline,
                        color: Colors.blue,
                        size: 20,
                      ),
                    ],
                  ),
                ),
                // Fasilitas yang disediakan dan beserta icon dari fasilitas tersebut
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _fasilitas(Icons.wifi, 'Free Wifi 300Mbps'),
                      _fasilitas(Icons.ac_unit_rounded, 'AC Full'),
                      _fasilitas(Icons.bathtub, 'Kamar Mandi Dalam'),
                      _fasilitas(Icons.local_parking, 'Parkir Luas'),
                    ],
                  ),
                ),
              ],
            ),

            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      // 2. Judul pada bagian fasilitas anugerah co-living
                      Text(
                        'Pilihan Kamar Anugerah',
                        style: GoogleFonts.poppins(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(width: 6),
                      const Icon(Icons.bed, color: Colors.blue, size: 20),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _kamarCard(
                        context,
                        'Kamar Kos Standart',
                        'Rp.1.500.000',
                        'assets/images/image_interior_standart.jpg',
                      ),
                      _kamarCard(
                        context,
                        'Kamar Kos Deluxe',
                        'Rp.2.500.000',
                        'assets/images/Image_interior_deluxe.jpg',
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class DetailPage extends StatelessWidget {
  const DetailPage({
    super.key,
    required this.nama,
    required this.harga,
    required this.imagePath,
    required this.heroTag,
  });

  final String nama;
  final String harga;
  final String imagePath;
  final String heroTag;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Kamar'),
        backgroundColor: Colors.blueAccent,
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            Hero(
              tag: heroTag,
              child: Image.asset(
                imagePath,
                height: 250,
                width: double.infinity,
                fit: BoxFit.cover,
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    nama,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    harga,
                    style: const TextStyle(
                      fontSize: 20,
                      color: Colors.blueAccent,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Kamar nyaman di Anugerah Co & Living dengan fasilitas lengkap untuk menunjang kebutuhan tinggal Anda.',
                    style: TextStyle(fontSize: 14, height: 1.5),
                  ),
                  const SizedBox(height: 30),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blueAccent,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const Pembayaran(),
                          ),
                        );
                      },
                      child: const Text(
                        'Continue Payment',
                        style: TextStyle(fontSize: 16, color: Colors.white),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

//Pembayaran page 3

class Pembayaran extends StatefulWidget {
  const Pembayaran({super.key});

  @override
  State<Pembayaran> createState() => _PembayaranState();
}

class _PembayaranState extends State<Pembayaran> {
  final _formKey = GlobalKey<FormState>();
  final _namaController = TextEditingController();
  String _tipeKamar = 'Standard';

  String get _harga {
    if (_tipeKamar == 'Standard') {
      return 'Rp 1.500.000 / bulan';
    } else {
      return 'Rp 2.500.000 / bulan';
    }
  }

  int get _hargaKamar => _tipeKamar == 'Standard' ? 1500000 : 2500000;

  @override
  void dispose() {
    _namaController.dispose();
    super.dispose();
  }

  void _booking() {
    if (!_formKey.currentState!.validate()) return;

    showImagePopup(
      context,
      'assets/images/qr-pembayaran.png',
      onClose: _simpanBooking,
    );
  }

  Future<void> _simpanBooking() async {
    final now = DateTime.now();
    final namaPemesan = _namaController.text.trim();
    final booking = Booking(
      id: now.microsecondsSinceEpoch.toString(),
      namaPemesan: namaPemesan,
      tipeKamar: _tipeKamar,
      hargaKamar: _hargaKamar,
      dibuatPada: now,
      statusPembayaran: StatusPembayaran.menungguKonfirmasi,
    );

    try {
      await BookingDatabase.instance.simpanBooking(booking);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Booking gagal disimpan: $error')),
      );
      return;
    }
    if (!mounted) return;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Booking tersimpan'),
        content: Text(
          'Booking kamar $_tipeKamar atas nama $namaPemesan sudah tersimpan. '
          'Pembayaran menunggu konfirmasi admin.',
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              Navigator.popUntil(context, (route) => route.isFirst);
            },
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Pembayaran'),
        backgroundColor: Colors.blueAccent,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextFormField(
                controller: _namaController,
                decoration: const InputDecoration(
                  labelText: 'Nama',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Nama tidak boleh kosong';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: _tipeKamar,
                decoration: const InputDecoration(
                  labelText: 'Tipe Kamar',
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(value: 'Standard', child: Text('Standard')),
                  DropdownMenuItem(value: 'Deluxe', child: Text('Deluxe')),
                ],
                onChanged: (value) {
                  setState(() {
                    _tipeKamar = value!;
                  });
                },
              ),
              const SizedBox(height: 16),
              Text(
                'Harga: $_harga',
                style: const TextStyle(
                  fontSize: 20,
                  color: Colors.blueAccent,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 30),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blueAccent,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  onPressed: _booking,
                  child: const Text(
                    'Booking Sekarang',
                    style: TextStyle(fontSize: 16, color: Colors.white),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}


// pop up image pembayaran dari qris

void showImagePopup(
  BuildContext context,
  String imagePath, {
  required Future<void> Function() onClose,
}) {
  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (BuildContext dialogContext) {
      return Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(16),
        child: Stack(
          alignment: Alignment.topRight,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.asset(
                imagePath,
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) {
                  return Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text('Gagal memuat gambar'),
                  );
                },
              ),
            ),
            IconButton(
              onPressed: () async {
                Navigator.of(dialogContext).pop();
                await onClose();
              },
              icon: const Icon(Icons.close, color: Colors.white, size: 28),
              style: IconButton.styleFrom(backgroundColor: Colors.black54),
            ),
          ],
        ),
      );
    },
  );
}

class Homepage extends StatelessWidget {
  const Homepage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Anugerah Co & Living'),
        actions: [
          IconButton(
            tooltip: 'Riwayat booking',
            icon: const Icon(Icons.receipt_long),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const RiwayatBookingPage(),
                ),
              );
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Stack(children: [const Homeheader(), const Homebody()]),
      ),
    );
  }
}

class RiwayatBookingPage extends StatefulWidget {
  const RiwayatBookingPage({super.key});

  @override
  State<RiwayatBookingPage> createState() => _RiwayatBookingPageState();
}

class _RiwayatBookingPageState extends State<RiwayatBookingPage> {
  late Future<List<Booking>> _bookingFuture;

  @override
  void initState() {
    super.initState();
    _bookingFuture = BookingDatabase.instance.ambilSemuaBooking();
  }

  Future<void> _muatUlang() async {
    final future = BookingDatabase.instance.ambilSemuaBooking();
    setState(() => _bookingFuture = future);
    try {
      await future;
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal memuat riwayat booking: $error')),
      );
    }
  }

  Future<void> _konfirmasiPembayaran(Booking booking) async {
    final setuju = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Konfirmasi pembayaran'),
        content: Text(
          'Konfirmasi bahwa pembayaran ${booking.namaPemesan} sudah diterima?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Konfirmasi'),
          ),
        ],
      ),
    );
    if (setuju != true || !mounted) return;

    try {
      await BookingDatabase.instance.konfirmasiPembayaran(booking.id);
      await _muatUlang();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal mengonfirmasi pembayaran: $error')),
      );
    }
  }

  String _formatRupiah(int harga) {
    final angka = harga.toString().replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (match) => '.',
    );
    return 'Rp $angka';
  }

  String _formatTanggal(DateTime tanggal) {
    final waktu = tanggal.toLocal();
    return '${waktu.day.toString().padLeft(2, '0')}/'
        '${waktu.month.toString().padLeft(2, '0')}/${waktu.year} '
        '${waktu.hour.toString().padLeft(2, '0')}:'
        '${waktu.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Riwayat Booking')),
      body: FutureBuilder<List<Booking>>(
        future: _bookingFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Gagal memuat riwayat booking: ${snapshot.error}',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: () {
                        setState(
                          () => _bookingFuture =
                              BookingDatabase.instance.ambilSemuaBooking(),
                        );
                      },
                      child: const Text('Coba lagi'),
                    ),
                  ],
                ),
              ),
            );
          }

          final bookings = snapshot.data ?? [];
          if (bookings.isEmpty) {
            return const Center(child: Text('Belum ada riwayat booking.'));
          }

          return RefreshIndicator(
            onRefresh: _muatUlang,
            child: ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: bookings.length,
              itemBuilder: (context, index) {
                final booking = bookings[index];
                final terkonfirmasi =
                    booking.statusPembayaran ==
                    StatusPembayaran.terkonfirmasi;
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          booking.namaPemesan,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Kamar ${booking.tipeKamar} · '
                          '${_formatRupiah(booking.hargaKamar)} / bulan',
                        ),
                        Text('Dibuat: ${_formatTanggal(booking.dibuatPada)}'),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Icon(
                              terkonfirmasi ? Icons.verified : Icons.pending,
                              color: terkonfirmasi
                                  ? Colors.green
                                  : Colors.orange,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                terkonfirmasi
                                    ? 'Pembayaran terkonfirmasi'
                                    : 'Menunggu konfirmasi pembayaran',
                              ),
                            ),
                          ],
                        ),
                        if (!terkonfirmasi) ...[
                          const SizedBox(height: 8),
                          Align(
                            alignment: Alignment.centerRight,
                            child: OutlinedButton.icon(
                              onPressed: () =>
                                  _konfirmasiPembayaran(booking),
                              icon: const Icon(Icons.verified),
                              label: const Text('Konfirmasi (admin)'),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
