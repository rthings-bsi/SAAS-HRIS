# PENGUJIAN BLACK BOX DAN WHITE BOX PADA SISTEM INFORMASI SUMBER DAYA MANUSIA (HRIS) HR HUB BERBASIS WEB DAN MOBILE

### *BLACK BOX AND WHITE BOX TESTING OF WEB AND MOBILE-BASED HUMAN RESOURCE INFORMATION SYSTEM (HRIS) HR HUB*

**Penulis:** [Nama Penulis 1], [Nama Penulis 2], [Nama Penulis 3]  
**Afiliasi:** [Program Studi Sistem Informasi / Teknik Informatika, Fakultas Ilmu Komputer, Nama Universitas, Indonesia]  
**Email:** [email.penulis@institusi.ac.id]

---

## ABSTRACT

Human resource operations at PT Steel Pipe Industry of Indonesia Tbk (PT SPINDO), covering daily attendance recording, overtime scheduling, leave administration, and tiered managerial approvals, require reliable software verification before production rollout. Manual tracking and unvalidated business logic expose organizations to payroll inaccuracies, duplicate attendance records, quota miscalculations, and unauthorized cross-role access. To address these risks, this study evaluates HR HUB, an integrated web and mobile Human Resource Information System (HRIS) built on a Laravel 11 REST API backend, Next.js 14 web administration dashboard, and Flutter mobile application. Six core operational modules were tested: Login, Attendance (Clock-In, Clock-Out, and Haversine geofencing), Overtime Submission, Leave Submission, Overtime Approval, and Leave Approval. The evaluation combined White Box Testing using McCabe's Basis Path and Cyclomatic Complexity analysis with Black Box Testing using Equivalence Partitioning, Boundary Value Analysis, and role-based tenant isolation scenarios, reinforced by automated PHPUnit verification. White Box analysis established Cyclomatic Complexity values ranging from V(G) = 4 to V(G) = 6 (mean 5.00), yielding 30 independent basis paths that remain well below McCabe's high-risk threshold of 10. Black Box execution across 47 functional test cases and 68 automated PHPUnit tests (354 assertions) achieved a 100% pass rate with zero logical defects or cross-tenant data leaks. These findings confirm that all six HR HUB modules satisfy functional specifications, structural soundness, and access-control integrity for organizational deployment.

**Keywords:** Human Resource Information System (HRIS), Black Box Testing, White Box Testing, Cyclomatic Complexity, Basis Path Testing, Equivalence Partitioning

## ABSTRAK

Pengelolaan operasional sumber daya manusia pada PT Steel Pipe Industry of Indonesia Tbk (PT SPINDO), yang meliputi pencatatan presensi harian, penjadwalan lembur, administrasi cuti, serta persetujuan berjenjang oleh atasan dan tim HR, menuntut verifikasi perangkat lunak yang terukur sebelum diterapkan pada lingkungan produksi. Pengelolaan manual maupun logika bisnis yang belum teruji berpotensi memicu kesalahan perhitungan gaji, pencatatan presensi ganda, ketidaksesuaian saldo kuota cuti, serta celah akses lintas peran. Penelitian ini mengevaluasi sistem HR HUB, yaitu aplikasi Human Resource Information System (HRIS) berbasis web dan mobile yang dibangun menggunakan arsitektur REST API Laravel 11, panel admin web Next.js 14, dan aplikasi mobile Flutter. Pengujian difokuskan pada enam modul inti: Login, Absensi berbasis Geofencing Haversine, Pengajuan Overtime, Pengajuan Cuti, Approval Overtime, dan Approval Cuti. Metode evaluasi memadukan White Box Testing berbasis Basis Path dan Cyclomatic Complexity McCabe dengan Black Box Testing menggunakan teknik Equivalence Partitioning, Boundary Value Analysis, dan validasi isolasi hak akses, disertai eksekusi uji otomatis PHPUnit. Hasil White Box Testing menunjukkan nilai kompleksitas siklomatik V(G) berkisar antara 4 hingga 6 (rata-rata 5,00) dengan total 30 jalur independen (basis paths) yang seluruhnya berada di bawah ambang risiko kompleksitas McCabe (V(G) <= 10). Pengujian Black Box pada 47 skenario fungsional serta 68 pengujian otomatis PHPUnit (354 assertions) memperoleh tingkat keberhasilan 100% tanpa anomali logika maupun kebocoran data lintas tenant. Hasil tersebut membuktikan bahwa keenam modul inti HR HUB telah valid, terstruktur, dan layak digunakan secara operasional.

**Kata Kunci:** Sistem Informasi SDM (HRIS), Pengujian Black Box, Pengujian White Box, Cyclomatic Complexity, Basis Path Testing, Equivalence Partitioning

---

## 1. Pendahuluan

Transformasi digital pada pengelolaan sumber daya manusia menuntut organisasi manufaktur dan korporasi untuk menggantikan pencatatan manual berbasis kertas maupun pesan instan dengan Sistem Informasi Sumber Daya Manusia atau Human Resource Information System (HRIS) yang terintegrasi. Pada PT Steel Pipe Industry of Indonesia Tbk (PT SPINDO), kompleksitas operasional harian mencakup pengelolaan jadwal shift, validasi kehadiran karyawan di area kantor dan pabrik berbasis lokasi geografis, pengajuan lembur tunggal maupun lintas hari, administrasi saldo cuti tahunan, serta mekanisme persetujuan (approval) oleh manajer dan divisi Human Resources (HR). Tanpa sistem yang terverifikasi secara ketat, kesalahan pada satu titik proses, seperti pencatatan jam kerja ganda, kegagalan deteksi keterlambatan, tumpang tindih jadwal lembur, atau pemotongan kuota cuti yang keliru, dapat berdampak langsung pada ketidakakuratan penggajian dan perselisihan administratif kepegawaian.

Untuk menjawab kebutuhan tersebut, dikembangkan sistem HRIS HR HUB dengan arsitektur tiga lapis yang memisahkan layanan inti backend REST API berbasis Laravel 11, antarmuka web administratif berbasis Next.js 14 bagi pengelola (Superadmin, Owner, HR, dan Manager), serta aplikasi mobile berbasis Flutter untuk layanan mandiri karyawan. Sistem ini menerapkan isolasi data tenant berbasis kolom id_companies, autentikasi token Bearer menggunakan Laravel Sanctum, pemisahan logika bisnis ke dalam kelas layanan (Service Classes), serta validasi lokasi berbasis rumus Haversine dan deteksi lokasi palsu (mock location). Meskipun seluruh modul telah diimplementasikan sesuai rancangan arsitektur, perangkat lunak tidak dapat langsung dioperasikan pada lingkungan produksi sebelum melalui tahapan pengujian perangkat lunak yang sistematis untuk mengidentifikasi potensi cacat fungsional maupun kesalahan struktur logika internal (Pressman & Maxim, 2020; Sommerville, 2016).

Dalam disiplin rekayasa perangkat lunak, pengujian umumnya dibagi menjadi dua pendekatan komplementer, yakni Black Box Testing dan White Box Testing (Myers et al., 2011; ISO/IEC/IEEE, 2021). Black Box Testing mengevaluasi perilaku perangkat lunak dari sudut pandang pengguna akhir terhadap spesifikasi masukan dan keluaran tanpa memeriksa struktur kode internal, sehingga efektif mendeteksi ketidaksesuaian antarmuka, kesalahan validasi input, dan pelanggaran aturan bisnis (Cholifah et al., 2018; Priyaungga et al., 2020). Sebaliknya, White Box Testing memeriksa alur kendali internal kode sumber melalui pemodelan Flowchart, Flowgraph, perhitungan Cyclomatic Complexity, dan penelusuran jalur independen (Basis Path Testing) untuk menjamin setiap percabangan keputusan telah dieksekusi dan terbebas dari cacat logika tersembunyi (McCabe, 1976; Praniffa et al., 2023).

Sebagian besar studi pengujian sistem informasi SDM atau absensi terdahulu di Indonesia masih berfokus pada pengujian fungsional Black Box semata (Mulyati et al., 2022) atau hanya menerapkan pengujian White Box pada cakupan alur terbatas seperti proses login dan transaksi tunggal tanpa verifikasi otomatis terukur (Praniffa et al., 2023; Ndaumanu, 2023). Penelitian ini mengisi celah tersebut dengan merancang dan mengeksekusi evaluasi terpadu White Box Testing dan Black Box Testing pada enam modul operasional paling kritis dalam sistem HRIS HR HUB: (1) Login, (2) Absensi atau Presensi berbasis Geofencing, (3) Pengajuan Overtime (tunggal, batch multi-hari, revisi, dan pembatalan), (4) Pengajuan Cuti, (5) Approval Overtime, serta (6) Approval Cuti. Seluruh rancangan uji diverifikasi langsung terhadap kode produksi aktual dan didukung oleh bukti empiris eksekusi suite pengujian otomatis PHPUnit untuk menjamin validitas fungsional, keamanan hak akses lintas peran dan tenant, serta tingkat kompleksitas kode yang terkendali.

## 2. Tinjauan Pustaka

Pengujian perangkat lunak merupakan tahapan krusial dalam Software Development Life Cycle (SDLC) yang bertujuan memverifikasi kesesuaian implementasi terhadap spesifikasi kebutuhan sekaligus menemukan kegagalan sebelum sistem diserahkan kepada pengguna akhir (Pressman & Maxim, 2020). Sommerville (2016) menegaskan bahwa proses verifikasi dan validasi perangkat lunak harus mencakup pengujian komponen, pengujian integrasi, hingga pengujian sistem agar kesalahan pada satu modul tidak menjalar ke modul hilir. Standar internasional ISO/IEC/IEEE 29119-4:2021 mengelompokkan teknik perancangan uji ke dalam kategori berbasis spesifikasi (specification-based atau black-box) dan berbasis struktur (structure-based atau white-box), yang keduanya dianjurkan untuk dipadukan pada sistem transaksi bisnis dengan aturan validasi kompleks (ISO/IEC/IEEE, 2021).

Pada ranah White Box Testing, Myers et al. (2011) menjelaskan bahwa pengujian struktural menuntut pengetahuan menyeluruh atas struktur kontrol program, meliputi percabangan kondisional, perulangan, serta penanganan eksepsi. Salah satu metrik kuantitatif paling fundamental dalam pengujian struktural adalah Cyclomatic Complexity yang diperkenalkan oleh McCabe (1976). Nilai kompleksitas siklomatik V(G) yang diturunkan dari Control Flow Graph (Flowgraph) menyatakan batas atas jumlah jalur eksekusi independen secara linier (basis set) yang wajib diuji agar seluruh pernyataan dan cabang logika tereksekusi minimal satu kali. McCabe (1976) menetapkan nilai V(G) <= 10 sebagai ambang batas modul terstruktur berisiko rendah; nilai di atas batas tersebut mengindikasikan kompleksitas percabangan yang tinggi dan menyulitkan pemeliharaan.

Penerapan kombinasi White Box dan Black Box Testing pada sistem informasi berbasis web telah dilaporkan secara konsisten dalam berbagai studi empiris terkini. Praniffa et al. (2023) menguji sistem informasi parkir berbasis web di UIN Sultan Syarif Kasim Riau menggunakan kombinasi Flowgraph White Box pada modul login (2 jalur) dan parkir (3 jalur) serta skenario Black Box pada enam halaman antarmuka, yang menyimpulkan bahwa seluruh hak akses dan fungsi berjalan valid sesuai perancangan. Pendekatan serupa diperluas oleh Fedianto et al. (2024) pada sistem jaringan dokumentasi dan informasi menggunakan perpaduan Black Box dan Basis Path White Box, serta oleh Pratama dan Nur'aini (2024) pada sistem informasi pengajuan dan monitoring kerja praktik yang memanfaatkan Flowgraph, perhitungan Cyclomatic Complexity, dan identifikasi Independent Path untuk memastikan tidak ada jalur logika mati (dead path). Ndaumanu (2023) juga membuktikan bahwa teknik Basis Path Testing pada sistem informasi perpustakaan berbasis web efektif memetakan percabangan keputusan secara terukur.

Sementara itu, pengujian Black Box berbasis Equivalence Partitioning (EP) dan Boundary Value Analysis (BVA) menjadi metode standar untuk memvalidasi antarmuka dan aturan masukan secara efisien. Cholifah et al. (2018) menyatakan bahwa pengujian Black Box memudahkan evaluasi kesesuaian spesifikasi fungsional tanpa bergantung pada detail implementasi kode melalui penentuan kelas partisi input dan nilai batas. Fauzi et al. (2020) dan Priyaungga et al. (2020) menerapkan teknik Equivalence Partitions pada sistem manajemen parkir dan perpustakaan untuk mengelompokkan masukan valid maupun tidak valid secara sistematis, sejalan dengan penelitian Ilham et al. (2021) pada sistem parkir PT KISP yang memastikan respons sistem terhadap berbagai kondisi operasional. Pada domain kepegawaian, Mulyati et al. (2022) menguji aplikasi sistem informasi absensi karyawan PT Prakarsa Mitra Andalan menggunakan metode Black Box guna memastikan keandalan fungsi pencatatan kehadiran sebelum operasional harian.

Khusus pada fitur presensi modern berbasis perangkat bergerak, validasi lokasi menggunakan Geofencing dan rumus Haversine merupakan komponen algoritmis yang rawan kesalahan apabila tidak diuji pada nilai batas radius dan kondisi kecurangan lokasi. Crisna (2022) dan Listiawan et al. (2023) mengimplementasikan formula Haversine untuk menghitung jarak lengkung permukaan bumi antara koordinat perangkat karyawan dan titik kantor guna mencegah presensi di luar lokasi kerja. Mughni dan Devi (2023) turut menunjukkan bahwa integrasi geofencing berbasis mobile meningkatkan akurasi kehadiran, tetapi memerlukan pengujian komprehensif pada batas radius, perizinan GPS, dan integritas data waktu. Berdasarkan sintesis literatur tersebut, penelitian ini memadukan ketelitian White Box Basis Path McCabe, cakupan Black Box EP dan BVA, serta eksekusi otomatis PHPUnit terhadap enam modul transaksi saling terkait dalam sistem HRIS HR HUB (Login, Absensi Geofencing, Overtime, Cuti, Approval Overtime, dan Approval Cuti) sehingga melampaui pengujian manual deskriptif yang umum ditemukan pada studi sebelumnya.

## 3. Metodologi Penelitian

Penelitian ini menerapkan pendekatan pengujian perangkat lunak hibrida yang mengintegrasikan White Box Testing (structural testing), Black Box Testing (functional testing), dan verifikasi empiris melalui pengujian otomatis PHPUnit pada lingkungan basis data terisolasi. Alur penelitian mengikuti tahapan sistematis: (1) analisis spesifikasi kebutuhan dan arsitektur kode sumber HRIS HR HUB, (2) pemetaan diagram alir (Flowchart) dan graf alir kendali (Flowgraph) pada setiap modul inti, (3) perhitungan Cyclomatic Complexity V(G) dan ekstraksi himpunan jalur independen (Basis Paths), (4) perancangan matriks skenario uji Black Box berbasis Equivalence Partitioning, Boundary Value Analysis, dan otorisasi peran, serta (5) eksekusi pengujian dan validasi hasil aktual terhadap hasil yang diharapkan.

### 3.1 Objek dan Arsitektur Sistem HRIS HR HUB

Objek pengujian adalah aplikasi HRIS HR HUB untuk studi kasus PT Steel Pipe Industry of Indonesia Tbk (PT SPINDO, Jl. Kalibutuh No. 189-191, Surabaya; koordinat referensi kantor -7.257500, 112.752100 dengan radius geofencing 100 meter serta Shift Reguler Operasional 08:00-17:00 WIB dan toleransi keterlambatan 15 menit). Arsitektur backend menggunakan PHP 8.2 dan Laravel 11 dengan autentikasi Laravel Sanctum Bearer Token, validasi request berbasis FormRequest, dan pemisahan logika bisnis pada lapisan Service Classes. Antarmuka pengelolaan dibangun dengan Next.js 14 (App Router, TypeScript, TanStack Query), sedangkan aplikasi karyawan dibangun dengan Flutter (Riverpod, Dio, Geolocator, dan Camera). Seluruh entitas data tenant diisolasi secara ketat menggunakan kunci asing id_companies dan seluruh endpoint REST API menggunakan kontrak respons baku JSON: {success, message, data, errors}. Pemetaan enam modul yang diuji beserta komponen kodenya dirangkum pada Tabel 1.

**Tabel 1. Pemetaan Enam Modul Uji Sistem HRIS HR HUB beserta Endpoint dan Komponen Kode**

| No | Modul Uji | Endpoint REST API Utama | Komponen Backend (Controller / Service / Request) | Antarmuka Pengguna |
|---|---|---|---|---|
| 1 | Login & Autentikasi | POST /api/v1/auth/login<br>POST /api/v1/auth/logout<br>GET /api/v1/auth/me | AuthController, LoginRequest, Laravel Sanctum Token | Web Admin (/login) &<br>Mobile (LoginScreen) |
| 2 | Absensi / Presensi | GET /api/v1/attendance/today<br>POST /api/v1/attendance/clock-in<br>POST /api/v1/attendance/clock-out<br>GET /api/v1/attendance/history<br>GET /api/v1/attendance/recap | AttendanceController, AttendanceService, GeofenceService, ClockInRequest, ClockOutRequest | Mobile (AttendanceScreen, LocationService, CameraService) & Web Admin (/attendance) |
| 3 | Pengajuan Overtime | POST /api/v1/overtime/request<br>GET /api/v1/overtime/my-requests<br>PUT /api/v1/overtime/requests/{id}<br>POST /api/v1/overtime/requests/{id}/cancel | OvertimeController, OvertimeService, ApplyOvertimeRequest, UpdateOvertimeRequest | Web Admin (/overtime) &<br>Mobile (OvertimeScreen) |
| 4 | Pengajuan Cuti | GET /api/v1/leave/types<br>GET /api/v1/leave/balance<br>POST /api/v1/leave/request<br>GET /api/v1/leave/my-requests | LeaveController, LeaveService, ApplyLeaveRequest, StoreLeaveTypeRequest | Web Admin (/leaves) &<br>Mobile (LeaveScreen) |
| 5 | Approval Overtime | GET /api/v1/overtime/approvals<br>POST /api/v1/overtime/approvals/{id}/action | OvertimeController::approvals & takeApprovalAction, OvertimeService::processApproval, OvertimeApprovalActionRequest | Web Admin (/overtime - Tab Approval) & Mobile Manager |
| 6 | Approval Cuti | GET /api/v1/leave/approvals<br>POST /api/v1/leave/approvals/{id}/action | LeaveController::approvals & takeApprovalAction, LeaveService::processApproval, ApprovalActionRequest | Web Admin (/leaves - Tab Approval) & Mobile Manager |

### 3.2 Metode White Box Testing (Basis Path dan Cyclomatic Complexity)

Pengujian White Box pada penelitian ini menggunakan metode Basis Path Testing yang diusulkan oleh McCabe (1976) dan distandarkan oleh Pressman dan Maxim (2020). Setiap fungsi utama dari enam modul dikonversi dari kode sumber aktual (Controller, FormRequest, dan Service Class) menjadi Flowchart terstruktur yang memetakan setiap proses berurutan dan titik percabangan keputusan. Selanjutnya, Flowchart ditransformasikan menjadi Control Flow Graph (Flowgraph) yang terdiri atas simpul (Node, N) dan busur berarah (Edge, E), dengan setiap simpul keputusan biner (Predicate Node, P) memiliki tepat dua busur keluar (cabang True dan False).

Nilai Cyclomatic Complexity V(G) untuk setiap Flowgraph dihitung dan diverifikasi silang melalui tiga persamaan ekuivalen McCabe (1976) guna menjamin akurasi matematis graf:

$$
V(G) = E - N + 2
$$

$$
V(G) = P + 1
$$

$$
V(G) = R
$$

Keterangan: E adalah jumlah busur (edges), N adalah jumlah simpul (nodes) pada graf terhubung tunggal, P adalah jumlah simpul predikat (predicate nodes) dengan dua keluaran, dan R adalah jumlah wilayah tertutup ditambah satu wilayah luar (regions) pada representasi graf planar. Nilai V(G) menentukan jumlah pasti jalur independen (Independent Basis Paths) yang wajib diuji, yaitu lintasan dari simpul awal (Start) ke simpul akhir (End) yang memperkenalkan minimal satu busur baru yang belum pernah dilalui oleh jalur-jalur sebelumnya. Sesuai pedoman McCabe (1976), nilai V(G) antara 1 hingga 10 dikategorikan sebagai prosedur sederhana dengan risiko rendah, 11 hingga 20 berisiko sedang, 21 hingga 50 berisiko tinggi, dan di atas 50 sangat kompleks serta rawan cacat.

### 3.3 Metode Black Box Testing (Equivalence Partitioning, BVA, dan RBAC)

Pengujian Black Box dilakukan untuk memverifikasi fungsionalitas sistem dari perspektif pengguna akhir (Employee, Manager, HR, dan Owner) berdasarkan spesifikasi kontrak API dan perilaku antarmuka Web Admin serta Mobile App tanpa meninjau struktur internal kode (Myers et al., 2011; ISO/IEC/IEEE, 2021). Perancangan skenario uji menggabungkan tiga teknik: (1) Equivalence Partitioning (EP), yaitu membagi domain masukan ke dalam partisi valid dan tidak valid (misalnya input kosong, format tanggal/email salah, ekstensi berkas ditolak, atau status duplikat); (2) Boundary Value Analysis (BVA), yaitu menguji titik batas kritis aturan bisnis seperti batas toleransi keterlambatan tepat 15 menit (08:15:00 vs 08:25:00), batas radius geofencing 100 meter, batas durasi lembur maksimal 24 jam (1.440 menit), dan batas sisa kuota cuti; serta (3) Pengujian Otorisasi Berbasis Peran (Role-Based Access Control / RBAC) dan Isolasi Multi-Tenant untuk memastikan peran karyawan tidak dapat mengakses endpoint persetujuan (HTTP 403) dan pengguna perusahaan lain tidak dapat membaca atau memodifikasi data lintas id_companies (HTTP 404).

### 3.4 Integrasi Pengujian Otomatis PHPUnit

Untuk menghilangkan subjektivitas pengujian manual semata, seluruh skenario jalur logika dan kasus uji fungsional pada backend divalidasi secara empiris melalui eksekusi suite pengujian otomatis PHPUnit menggunakan Laravel Testing Framework (RefreshDatabase, Sanctum::actingAs, dan Storage::fake('public')). Lima kelas pengujian otomatis dijalankan secara langsung pada lingkungan lokal PHP 8.2: AuthApiTest, AttendanceApiTest, GeofenceServiceTest, OvertimeApiTest, dan LeaveApiTest. Selain itu, logika validasi sisi klien pada aplikasi mobile (termasuk deteksi Fake GPS melalui properti position.isMocked pada AttendanceActionNotifier dan pengecekan izin GPS pada GeolocatorLocationService) ditelaah terhadap alur integrasinya dengan endpoint backend.

## 4. Hasil dan Pembahasan

### 4.1 Hasil Pengujian White Box Testing

#### 4.1.1 Modul 1: Login (AuthController::login dan LoginRequest)

Modul Login merupakan gerbang autentikasi utama bagi seluruh peran pengguna pada Web Admin Next.js maupun Mobile App Flutter melalui endpoint POST /api/v1/auth/login. Berdasarkan analisis kode sumber LoginRequest.php dan AuthController.php, permintaan login terlebih dahulu melewati validasi format email wajib berformat valid dan password wajib terisi. Jika validasi lolos, sistem mencari entitas User berdasarkan email serta memverifikasi kecocokan kata sandi menggunakan Hash::check(). Apabila kredensial valid, sistem memeriksa bendera status aktif akun ($user->is_active) sebelum memuat relasi company dan employee.shift serta menerbitkan Laravel Sanctum Bearer Token. Pemetaan Flowchart dan Flowgraph Modul Login disajikan pada Gambar 1.

![Gambar 1. Flowchart dan Flowgraph White Box Modul Login (AuthController::login)](docs/testing_figures/fig1_login_wb.png)

*Gambar 1. Flowchart dan Flowgraph White Box Modul Login (AuthController::login)*

Berdasarkan Flowgraph pada Gambar 1(b), diperoleh jumlah simpul N = 9, jumlah busur E = 11, jumlah simpul predikat P = 3 (simpul 2, 4, dan 6), serta jumlah wilayah planar R = 4 (R1, R2, R3 tertutup dan R4 wilayah luar). Perhitungan Cyclomatic Complexity menghasilkan: V(G) = E - N + 2 = 11 - 9 + 2 = 4; V(G) = P + 1 = 3 + 1 = 4; dan V(G) = R = 4. Dengan demikian, dibutuhkan tepat 4 jalur independen (basis paths) untuk mencapai cakupan cabang 100% pada Modul Login, yaitu Jalur 1 (1-2-3-9), Jalur 2 (1-2-4-5-9), Jalur 3 (1-2-4-6-7-9), dan Jalur 4 (1-2-4-6-8-9). Hasil pengujian setiap jalur ditampilkan pada Tabel 2.

**Tabel 2. Hasil Pengujian White Box Basis Path Modul Login**

| Path | Jalur Flowgraph | Skenario Eksekusi Jalur | Output Aktual / Status HTTP | Hasil |
|---|---|---|---|---|
| Path 1 | 1-2-3-9 | Start -> Input email tidak valid atau password kosong -> Gagal validasi LoginRequest -> Kembalikan error validasi -> End | HTTP 422; success=false; pesan validasi berbahasa Indonesia | Berhasil |
| Path 2 | 1-2-4-5-9 | Start -> Format valid -> Email tidak ditemukan atau Hash::check password salah -> Tolak autentikasi -> End | HTTP 401; message: 'Email atau password salah.' | Berhasil |
| Path 3 | 1-2-4-6-7-9 | Start -> Format valid -> Kredensial cocok -> Cek is_active = false -> Tolak akses akun nonaktif -> End | HTTP 403; message: 'Akun Anda tidak aktif.' | Berhasil |
| Path 4 | 1-2-4-6-8-9 | Start -> Format valid -> Kredensial cocok -> Akun aktif -> Eager load relasi & terbitkan Sanctum Bearer Token -> End | HTTP 200; message: 'Login berhasil.'; token & objek user kembali | Berhasil |

#### 4.1.2 Modul 2: Absensi / Presensi (AttendanceService::clockIn dan GeofenceService)

Modul Absensi menangani pencatatan kehadiran masuk (clock-in) dan pulang (clock-out) karyawan melalui aplikasi mobile Flutter yang berkomunikasi dengan AttendanceController dan AttendanceService. Pada sisi mobile (AttendanceActionNotifier::recordAttendance), aplikasi terlebih dahulu memeriksa status layanan dan izin GPS melalui GeolocatorLocationService serta memblokir perangkat apabila terdeteksi lokasi palsu (position.isMocked == true), sebelum mengambil swafoto kamera secara langsung. Pada sisi backend (POST /api/v1/attendance/clock-in), sistem memverifikasi keberadaan profil karyawan dan kantor cabang penugasan, menghitung jarak geografis menggunakan rumus Haversine pada GeofenceService::calculateDistanceInMeters() dengan jari-jari bumi R = 6.371.000 meter, memeriksa pencegahan clock-in ganda pada tanggal sama, serta menentukan status ketepatan waktu (on_time atau late beserta durasi menit keterlambatan) dibandingkan batas toleransi shift kerja. Mekanisme clock-out (AttendanceService::clockOut) menerapkan validasi geofencing identik dengan pemeriksaan tambahan keberadaan clock-in hari ini, pencegahan double clock-out, dan kalkulasi pulang cepat (early_leave_minutes). Pemetaan Flowchart dan Flowgraph jalur inti Clock-In disajikan pada Gambar 2.

$$
d = 2 * R * arcsin( min(1, sqrt( sin^2((lat2 - lat1)/2) + cos(lat1) * cos(lat2) * sin^2((lon2 - lon1)/2) )) ),  R = 6.371.000 m
$$

![Gambar 2. Flowchart dan Flowgraph White Box Modul Absensi / Clock-In (AttendanceService::clockIn)](docs/testing_figures/fig2_absensi_wb.png)

*Gambar 2. Flowchart dan Flowgraph White Box Modul Absensi / Clock-In (AttendanceService::clockIn)*

Berdasarkan Flowgraph pada Gambar 2(b), diperoleh N = 13 simpul, E = 16 busur, P = 4 simpul predikat (simpul 2, 4, 6, dan 8), serta R = 5 wilayah planar (R1 hingga R4 tertutup dan R5 wilayah luar). Seluruh persamaan McCabe konsisten memberikan V(G) = 16 - 13 + 2 = 5, V(G) = 4 + 1 = 5, dan V(G) = R = 5. Lima jalur independen yang diturunkan adalah Jalur 1 (1-2-3-13), Jalur 2 (1-2-4-5-13), Jalur 3 (1-2-4-6-7-13), Jalur 4 (1-2-4-6-8-10-11-12-13), dan Jalur 5 (1-2-4-6-8-9-11-12-13). Rincian hasil eksekusi seluruh jalur tersebut tercantum pada Tabel 3.

**Tabel 3. Hasil Pengujian White Box Basis Path Modul Absensi (Clock-In)**

| Path | Jalur Flowgraph | Skenario Eksekusi Jalur | Output Aktual / Status HTTP | Hasil |
|---|---|---|---|---|
| Path 1 | 1-2-3-13 | Start -> Input GPS & foto -> Profil karyawan kosong atau perusahaan belum memiliki koordinat cabang penugasan -> Tolak -> End | HTTP 422; 'Karyawan belum memiliki kantor cabang penugasan.' | Berhasil |
| Path 2 | 1-2-4-5-13 | Start -> Cabang tersedia -> Hitung Haversine -> Jarak perangkat > radius_meters (misal ~10 km > 100 m) -> Tolak -> End | HTTP 422; 'Jarak perangkat Xm, melebihi batas radius kantor (100m).' | Berhasil |
| Path 3 | 1-2-4-6-7-13 | Start -> Cabang ada -> Dalam radius -> Cek database tanggal sama: sudah memiliki clock_in_time -> Tolak duplikat -> End | HTTP 422; 'Anda sudah melakukan clock-in hari ini.' | Berhasil |
| Path 4 | 1-2-4-6-8-10-11-12-13 | Start -> Dalam radius -> Belum clock-in -> Waktu masuk <= cutoff toleransi shift (08:15:00) -> status='on_time', late=0 -> Simpan -> End | HTTP 201; status='on_time', late_duration_minutes=0, foto tersimpan | Berhasil |
| Path 5 | 1-2-4-6-8-9-11-12-13 | Start -> Dalam radius -> Belum clock-in -> Waktu masuk > cutoff toleransi (08:25:00) -> status='late', late=25 mnt -> Simpan -> End | HTTP 201; status='late', late_duration_minutes=25, foto tersimpan | Berhasil |

#### 4.1.3 Modul 3: Pengajuan Overtime (OvertimeController::applyOvertime dan OvertimeService)

Modul Pengajuan Overtime mendukung dua mekanisme pengajuan yang terpadu pada endpoint POST /api/v1/overtime/request, yaitu pengajuan sesi tunggal (applyOvertime) dan pengajuan konsolidasi batch multi-hari maupun lintas pergantian hari/overnight (applyOvertimeBatch) yang diakomodasi melalui array entries[]. Berdasarkan kode sumber ApplyOvertimeRequest.php dan OvertimeService.php, sistem melakukan pengecekan profil karyawan, memvalidasi durasi setiap sesi agar lebih dari 0 menit dan tidak melampaui batas maksimal 24 jam (1.440 menit), serta memeriksa tumpang tindih waktu (overlap) baik antar-sesi dalam satu batch maupun terhadap pengajuan aktif (pending/approved) di database melalui fungsi checkOverlap(). Penyimpanan header OvertimeRequest dan seluruh rincian OvertimeRequestItem dibungkus dalam DB::transaction agar kegagalan pada satu sesi membatalkan seluruh batch secara atomik (rollback). Flowchart dan Flowgraph modul ini diperlihatkan pada Gambar 3.

![Gambar 3. Flowchart dan Flowgraph White Box Modul Pengajuan Overtime (OvertimeService)](docs/testing_figures/fig3_overtime_wb.png)

*Gambar 3. Flowchart dan Flowgraph White Box Modul Pengajuan Overtime (OvertimeService)*

Dari Flowgraph pada Gambar 3(b), tercatat N = 13 simpul, E = 16 busur, P = 4 simpul predikat (simpul 2, 4, 6, dan 8), serta R = 5 wilayah. Perhitungan Cyclomatic Complexity menghasilkan V(G) = 16 - 13 + 2 = 5, V(G) = 4 + 1 = 5, dan V(G) = R = 5. Lima jalur independen yang diuji meliputi Jalur 1 (1-2-3-13), Jalur 2 (1-2-4-5-13), Jalur 3 (1-2-4-6-7-13), Jalur 4 (1-2-4-6-8-10-11-12-13), dan Jalur 5 (1-2-4-6-8-9-11-12-13), sebagaimana dirinci pada Tabel 4.

**Tabel 4. Hasil Pengujian White Box Basis Path Modul Pengajuan Overtime**

| Path | Jalur Flowgraph | Skenario Eksekusi Jalur | Output Aktual / Status HTTP | Hasil |
|---|---|---|---|---|
| Path 1 | 1-2-3-13 | Start -> User terautentikasi tidak memiliki relasi profil karyawan -> Tolak permintaan -> End | HTTP 404; 'Profil karyawan tidak ditemukan.' | Berhasil |
| Path 2 | 1-2-4-5-13 | Start -> Profil ada -> Jam selesai <= jam mulai (19:00-18:00) atau durasi > 1.440 menit -> ValidationException -> End | HTTP 422; error pada end_time ('Jam selesai lembur harus setelah jam mulai') | Berhasil |
| Path 3 | 1-2-4-6-7-13 | Start -> Durasi valid -> Jadwal bentrok dengan sesi lain dalam batch atau record aktif di DB -> Rollback atomik -> End | HTTP 422; pesan tumpang tindih; 0 record baru tersimpan di DB | Berhasil |
| Path 4 | 1-2-4-6-8-10-11-12-13 | Start -> Valid & bebas bentrok -> Pengajuan single session -> applyOvertime() simpan header + 1 item, kirim notifikasi -> End | HTTP 201; status='pending', duration_hours terhitung akurat (misal 3,5 jam) | Berhasil |
| Path 5 | 1-2-4-6-8-9-11-12-13 | Start -> Valid & bebas bentrok -> Pengajuan batch entries[] multi-hari/overnight -> applyOvertimeBatch() simpan header + k item -> End | HTTP 201; 1 header terkonsolidasi + k item, total durasi & lampiran valid | Berhasil |

#### 4.1.4 Modul 4: Pengajuan Cuti (LeaveController::applyLeave dan LeaveService::applyLeave)

Modul Pengajuan Cuti melayani permohonan lima kategori cuti standar (Cuti Tahunan 12 hari, Cuti Sakit 14 hari, Izin Khusus 5 hari, Cuti Melahirkan 90 hari, dan Cuti Tanpa Gaji 30 hari) melalui endpoint POST /api/v1/leave/request. Berdasarkan analisis LeaveService.php dan ApplyLeaveRequest.php, alur kendali modul ini memiliki lima gerbang keputusan berurutan: pengecekan keberadaan profil karyawan, validasi rentang tanggal inklusif (calculateTotalDays mensyaratkan end_date >= start_date), verifikasi kecukupan sisa kuota tahunan yang memperhitungkan baik hari disetujui (used_days) maupun hari menunggu persetujuan (pending_days) melalui checkQuotaBalance(), deteksi tumpang tindih rentang tanggal dengan pengajuan aktif (checkOverlap()), serta percabangan penyimpanan berkas lampiran surat keterangan ke direktori tenant {id_companies}/leaves sebelum membuat record LeaveRequest berstatus pending dan mengirim notifikasi ke Admin/HR. Flowchart dan Flowgraph modul ini ditampilkan pada Gambar 4.

![Gambar 4. Flowchart dan Flowgraph White Box Modul Pengajuan Cuti (LeaveService::applyLeave)](docs/testing_figures/fig4_cuti_wb.png)

*Gambar 4. Flowchart dan Flowgraph White Box Modul Pengajuan Cuti (LeaveService::applyLeave)*

Sesuai Flowgraph pada Gambar 4(b), modul Pengajuan Cuti memiliki N = 13 simpul, E = 17 busur, P = 5 simpul predikat (simpul 2, 4, 6, 8, dan 10), dan R = 6 wilayah planar (R1 sampai R5 tertutup serta R6 wilayah luar). Nilai kompleksitas siklomatik yang diperoleh adalah V(G) = 17 - 13 + 2 = 6, V(G) = 5 + 1 = 6, dan V(G) = R = 6. Ini merupakan nilai kompleksitas tertinggi di antara keenam modul, namun masih berada jauh di bawah ambang risiko McCabe (V(G) <= 10). Enam jalur independen yang dibentuk adalah Jalur 1 (1-2-3-13), Jalur 2 (1-2-4-5-13), Jalur 3 (1-2-4-6-7-13), Jalur 4 (1-2-4-6-8-9-13), Jalur 5 (1-2-4-6-8-10-12-13), dan Jalur 6 (1-2-4-6-8-10-11-12-13), sebagaimana diuraikan pada Tabel 5.

**Tabel 5. Hasil Pengujian White Box Basis Path Modul Pengajuan Cuti**

| Path | Jalur Flowgraph | Skenario Eksekusi Jalur | Output Aktual / Status HTTP | Hasil |
|---|---|---|---|---|
| Path 1 | 1-2-3-13 | Start -> Akun tanpa profil karyawan (misal admin murni) mengajukan cuti -> Tolak -> End | HTTP 404; 'Profil karyawan tidak ditemukan.' | Berhasil |
| Path 2 | 1-2-4-5-13 | Start -> Profil ada -> end_date mendahului start_date -> Gagal validasi / LeaveException -> End | HTTP 422; 'Tanggal selesai cuti tidak boleh mendahului tanggal mulai cuti.' | Berhasil |
| Path 3 | 1-2-4-6-7-13 | Start -> Tanggal valid -> totalDays > (quota - used - pending) -> LeaveException kuota -> End | HTTP 422; 'Sisa kuota cuti tidak mencukupi. Kuota tersedia: X hari...' | Berhasil |
| Path 4 | 1-2-4-6-8-9-13 | Start -> Kuota cukup -> Rentang tanggal bertabrakan dengan pengajuan pending/approved lain -> LeaveException -> End | HTTP 422; 'Tanggal pengajuan cuti bertabrakan dengan pengajuan cuti lain...' | Berhasil |
| Path 5 | 1-2-4-6-8-10-12-13 | Start -> Valid, kuota cukup, bebas overlap -> Tanpa lampiran -> Simpan LeaveRequest (pending) & notifikasi HR -> End | HTTP 201; status='pending', attachment_url=null, total_days akurat | Berhasil |
| Path 6 | 1-2-4-6-8-10-11-12-13 | Start -> Valid, kuota cukup, bebas overlap -> Dengan lampiran PDF/JPG -> Simpan file tenant & LeaveRequest -> End | HTTP 201; status='pending', attachment_url terisi, berkas ada di disk | Berhasil |

#### 4.1.5 Modul 5: Approval Overtime (OvertimeController::takeApprovalAction dan OvertimeService::processApproval)

Modul Approval Overtime mengatur proses pengambilan keputusan oleh atasan atau HR atas permohonan lembur karyawan melalui endpoint POST /api/v1/overtime/approvals/{id}/action. Berdasarkan kode sumber OvertimeController.php, OvertimeApprovalActionRequest.php, dan OvertimeService::processApproval(), sistem menerapkan empat lapisan validasi terstruktur: verifikasi peran pengguna agar hanya role owner, hr, manager, atau superadmin yang diizinkan, pencarian record yang dibatasi secara ketat oleh isolasi tenant id_companies, pengecekan status awal wajib berstatus pending agar tidak dapat diproses ulang, serta percabangan keputusan persetujuan (approved) atau penolakan (rejected) beserta penyimpanan catatan alasan (rejected_reason), pengiriman notifikasi ke karyawan terkait, dan pelampiran jam presensi aktual harian (attachActualAttendance). Flowchart dan Flowgraph modul ini disajikan pada Gambar 5.

![Gambar 5. Flowchart dan Flowgraph White Box Modul Approval Overtime (OvertimeService::processApproval)](docs/testing_figures/fig5_approval_overtime_wb.png)

*Gambar 5. Flowchart dan Flowgraph White Box Modul Approval Overtime (OvertimeService::processApproval)*

Berdasarkan Flowgraph pada Gambar 5(b), tercatat N = 13 simpul, E = 16 busur, P = 4 simpul predikat (simpul 2, 4, 6, dan 8), serta R = 5 wilayah planar. Nilai Cyclomatic Complexity terkonfirmasi identik pada ketiga rumus: V(G) = 16 - 13 + 2 = 5, V(G) = 4 + 1 = 5, dan V(G) = R = 5. Lima jalur independen meliputi Jalur 1 (1-2-3-13), Jalur 2 (1-2-4-5-13), Jalur 3 (1-2-4-6-7-13), Jalur 4 (1-2-4-6-8-9-11-12-13), dan Jalur 5 (1-2-4-6-8-10-11-12-13). Hasil pengujian seluruh jalur ditunjukkan pada Tabel 6.

**Tabel 6. Hasil Pengujian White Box Basis Path Modul Approval Overtime**

| Path | Jalur Flowgraph | Skenario Eksekusi Jalur | Output Aktual / Status HTTP | Hasil |
|---|---|---|---|---|
| Path 1 | 1-2-3-13 | Start -> Pengguna ber-role employee memanggil endpoint approval lembur -> Tolak otorisasi -> End | HTTP 403; 'Akses ditolak. Anda tidak memiliki izin memproses persetujuan lembur.' | Berhasil |
| Path 2 | 1-2-4-5-13 | Start -> Role valid (Manager/HR) -> ID lembur tidak ditemukan atau milik tenant lain -> Isolasi tenant -> End | HTTP 404; 'Pengajuan lembur tidak ditemukan.' | Berhasil |
| Path 3 | 1-2-4-6-7-13 | Start -> Record ditemukan pada tenant sama -> Status bukan pending (sudah approved/rejected/cancelled) -> Tolak -> End | HTTP 422; 'Pengajuan lembur ini sudah diproses sebelumnya.' | Berhasil |
| Path 4 | 1-2-4-6-8-9-11-12-13 | Start -> Status pending -> Aksi 'approved' -> Update status='approved', approved_by, kirim notifikasi karyawan -> End | HTTP 200; status='approved', approved_by tercatat, notifikasi terkirim | Berhasil |
| Path 5 | 1-2-4-6-8-10-11-12-13 | Start -> Status pending -> Aksi 'rejected' + notes -> Update status='rejected', simpan rejected_reason, kirim notifikasi -> End | HTTP 200; status='rejected', rejected_reason sesuai catatan HR/Manager | Berhasil |

#### 4.1.6 Modul 6: Approval Cuti (LeaveController::takeApprovalAction dan LeaveService::processApproval)

Modul Approval Cuti memproses persetujuan atau penolakan pengajuan cuti karyawan oleh Manager, HR, Owner, atau Superadmin pada endpoint POST /api/v1/leave/approvals/{id}/action. Berdasarkan kode sumber LeaveController.php, ApprovalActionRequest.php, dan LeaveService::processApproval(), alur keputusan memeriksa hak akses peran pemroses, isolasi data berdasarkan id_companies, konsistensi status awal pending guna mencegah perubahan keputusan ganda, serta percabangan aksi approve atau reject. Ketika status berubah menjadi approved, jumlah hari cuti secara otomatis diakumulasikan ke dalam perhitungan getUsedDays() pada saldo cuti karyawan; sebaliknya, ketika berstatus rejected, alasan penolakan disimpan pada kolom rejected_reason dan kuota berstatus pending otomatis terbebas kembali menjadi available_days. Pemetaan Flowchart dan Flowgraph ditampilkan pada Gambar 6.

![Gambar 6. Flowchart dan Flowgraph White Box Modul Approval Cuti (LeaveService::processApproval)](docs/testing_figures/fig6_approval_cuti_wb.png)

*Gambar 6. Flowchart dan Flowgraph White Box Modul Approval Cuti (LeaveService::processApproval)*

Berdasarkan Flowgraph pada Gambar 6(b), diperoleh N = 13 simpul, E = 16 busur, P = 4 simpul predikat (simpul 2, 4, 6, dan 8), serta R = 5 wilayah planar. Seluruh rumus Cyclomatic Complexity menghasilkan nilai konsisten: V(G) = 16 - 13 + 2 = 5, V(G) = 4 + 1 = 5, dan V(G) = R = 5. Lima jalur independen yang dieksekusi adalah Jalur 1 (1-2-3-13), Jalur 2 (1-2-4-5-13), Jalur 3 (1-2-4-6-7-13), Jalur 4 (1-2-4-6-8-9-11-12-13), dan Jalur 5 (1-2-4-6-8-10-11-12-13), dengan hasil uji pada Tabel 7.

**Tabel 7. Hasil Pengujian White Box Basis Path Modul Approval Cuti**

| Path | Jalur Flowgraph | Skenario Eksekusi Jalur | Output Aktual / Status HTTP | Hasil |
|---|---|---|---|---|
| Path 1 | 1-2-3-13 | Start -> Karyawan biasa (role employee) mencoba mengakses aksi approval cuti -> Tolak otorisasi -> End | HTTP 403; 'Akses ditolak. Anda tidak memiliki izin memproses pengajuan cuti.' | Berhasil |
| Path 2 | 1-2-4-5-13 | Start -> Role valid -> ID cuti tidak ada atau milik perusahaan lain (id_companies berbeda) -> Tolak lintas tenant -> End | HTTP 404; 'Pengajuan cuti tidak ditemukan.' | Berhasil |
| Path 3 | 1-2-4-6-7-13 | Start -> Record ditemukan -> Status cuti sudah diproses (approved/rejected) -> Lempar LeaveException -> End | HTTP 422; 'Pengajuan cuti ini sudah diproses sebelumnya.' | Berhasil |
| Path 4 | 1-2-4-6-8-9-11-12-13 | Start -> Status pending -> Aksi 'approved' -> Update status='approved', approved_by, kuota terpakai bertambah, notifikasi -> End | HTTP 200; 'Pengajuan cuti berhasil disetujui.'; saldo used_days bertambah | Berhasil |
| Path 5 | 1-2-4-6-8-10-11-12-13 | Start -> Status pending -> Aksi 'rejected' + notes -> Update status='rejected', rejected_reason tersimpan, kuota pulih -> End | HTTP 200; 'Pengajuan cuti berhasil ditolak.'; available_days pulih | Berhasil |

#### 4.1.7 Rekapitulasi Kompleksitas Siklomatik White Box

**Tabel 8. Rekapitulasi Metrik Cyclomatic Complexity dan Basis Path Testing Enam Modul HRIS HR HUB**

| No | Modul Sistem | N | E | P | R | V(G) | Jalur Diuji | Kategori Risiko McCabe | Status |
|---|---|---|---|---|---|---|---|---|---|
| 1 | Login & Autentikasi | 9 | 11 | 3 | 4 | 4 | 4 / 4 | Rendah (Terstruktur) | Valid |
| 2 | Absensi / Clock-In | 13 | 16 | 4 | 5 | 5 | 5 / 5 | Rendah (Terstruktur) | Valid |
| 3 | Pengajuan Overtime | 13 | 16 | 4 | 5 | 5 | 5 / 5 | Rendah (Terstruktur) | Valid |
| 4 | Pengajuan Cuti | 13 | 17 | 5 | 6 | 6 | 6 / 6 | Rendah (Terstruktur) | Valid |
| 5 | Approval Overtime | 13 | 16 | 4 | 5 | 5 | 5 / 5 | Rendah (Terstruktur) | Valid |
| 6 | Approval Cuti | 13 | 16 | 4 | 5 | 5 | 5 / 5 | Rendah (Terstruktur) | Valid |
| Total | 6 Modul Inti (Rata-rata V(G)) | 74 | 92 | 24 | 30 | 5,00 | 30 / 30 (100%) | Seluruhnya V(G) <= 10 | Valid |

### 4.2 Hasil Pengujian Black Box Testing

Pengujian Black Box dilaksanakan pada antarmuka Web Admin Next.js, Mobile App Flutter, dan kontrak endpoint REST API Laravel terhadap 47 skenario uji fungsional yang mencakup partisi masukan valid maupun tidak valid (Equivalence Partitioning), pengujian nilai batas (Boundary Value Analysis), validasi hak akses peran (RBAC), serta isolasi data antar-tenant. Berbeda dari pelaporan pengujian umum yang menggunakan data generik, setiap kasus uji pada Tabel 9 hingga Tabel 14 memuat nilai masukan konkret yang selaras dengan aturan FormRequest dan respons aktual sistem HR HUB.

#### 4.2.1 Pengujian Black Box Modul Login dan Logout

**Tabel 9. Hasil Pengujian Black Box Modul Login dan Manajemen Sesi (7 Skenario)**

| Kode | Skenario Pengujian (Teknik) | Data Uji / Test Case | Hasil yang Diharapkan | Hasil Aktual | Kesimpulan |
|---|---|---|---|---|---|
| BB-1.1 | Login Owner/Admin dengan kredensial valid (EP Valid) | email: siti@majuterus.com<br>password: secret123 | Sistem menerbitkan Bearer Token Sanctum, HTTP 200, redirect ke /dashboard | Sesuai harapan (HTTP 200, token & relasi company kembali) | Valid |
| BB-1.2 | Login Employee dengan profil pegawai aktif (EP Valid) | email: ahmad.fauzi@solusidigital.co.id<br>password: password | Sistem menerima login, eager load profil employee, cabang, departemen & shift | Sesuai harapan (HTTP 200, struktur relasi lengkap) | Valid |
| BB-1.3 | Login dengan email atau password kosong (EP Invalid) | email: '' (kosong)<br>password: '' (kosong) | Sistem menolak login dan menampilkan pesan 'Email wajib diisi.' & 'Password wajib diisi.' | Sesuai harapan (HTTP 422, validasi FormRequest aktif) | Valid |
| BB-1.4 | Login dengan format email tidak valid (EP Invalid) | email: admin-bukan-email<br>password: password123 | Sistem menolak input dengan pesan 'Format email tidak valid.' | Sesuai harapan (HTTP 422, error pada field email) | Valid |
| BB-1.5 | Login dengan password salah (EP Invalid) | email: siti@majuterus.com<br>password: wrongpassword | Sistem menolak akses dan mengembalikan pesan 'Email atau password salah.' | Sesuai harapan (HTTP 401, data=null) | Valid |
| BB-1.6 | Login dengan akun berstatus nonaktif (State Test) | email: nonaktif@majuterus.com<br>password: secret123 (is_active=false) | Sistem menolak login meskipun password cocok, pesan 'Akun Anda tidak aktif.' | Sesuai harapan (HTTP 403, sesi tidak diterbitkan) | Valid |
| BB-1.7 | Logout sesi aktif dan akses /auth/me tanpa token (Session Test) | POST /auth/logout dgn Bearer token, lalu GET /auth/me tanpa token | Token dihapus dari DB (count=0) saat logout; akses tanpa token ditolak HTTP 401 | Sesuai harapan (HTTP 200 logout; HTTP 401 unauthenticated) | Valid |

#### 4.2.2 Pengujian Black Box Modul Absensi / Presensi

**Tabel 10. Hasil Pengujian Black Box Modul Absensi, Geofencing, Riwayat dan Rekap (11 Skenario)**

| Kode | Skenario Pengujian (Teknik) | Data Uji / Test Case | Hasil yang Diharapkan | Hasil Aktual | Kesimpulan |
|---|---|---|---|---|---|
| BB-2.1 | Clock-in valid di dalam radius kantor & tepat waktu (EP Valid) | lat: -6.2088, lon: 106.8456 (0m), foto selfie.jpg, waktu: 08:05:00 | Clock-in diterima (HTTP 201), status='on_time', late_duration=0, foto tersimpan | Sesuai harapan (HTTP 201, file tersimpan di storage tenant) | Valid |
| BB-2.2 | Clock-in tepat pada batas toleransi 15 menit (BVA Batas Atas) | Shift 08:00 toleransi 15 mnt; device_time: 2026-10-02 08:15:00 | Sistem tetap mencatat status='on_time' dan late_duration_minutes=0 | Sesuai harapan (HTTP 201, on_time, late=0) | Valid |
| BB-2.3 | Clock-in melewati batas toleransi keterlambatan (BVA +10 mnt) | Shift 08:00 toleransi 15 mnt; device_time: 2026-10-03 08:25:00 | Sistem mencatat status='late' dan late_duration_minutes=25 | Sesuai harapan (HTTP 201, status='late', late=25) | Valid |
| BB-2.4 | Clock-in di luar radius geofencing kantor (EP Invalid / BVA) | lat: -6.3000, lon: 106.8456 (~10.141m > radius 100m), selfie.jpg | Sistem menolak dengan HTTP 422 disertai jarak perangkat dan batas radius (100m) | Sesuai harapan (HTTP 422, record tidak masuk DB) | Valid |
| BB-2.5 | Clock-in ganda pada tanggal yang sama (State / Duplikasi) | Melakukan POST /attendance/clock-in kedua kali pada 2026-10-04 | Sistem menolak dengan pesan 'Anda sudah melakukan clock-in hari ini.' | Sesuai harapan (HTTP 422, mencegah duplikasi) | Valid |
| BB-2.6 | Clock-in tanpa koordinat GPS atau tanpa foto swafoto (EP Invalid) | Payload kosong {} ke POST /api/v1/attendance/clock-in | Sistem menolak HTTP 422 dengan daftar error pada latitude, longitude, photo | Sesuai harapan (HTTP 422, validasi ClockInRequest) | Valid |
| BB-2.7 | Deteksi Fake GPS / Mock Location pada Mobile Flutter (Security) | Position dengan flag position.isMocked = true pada AttendanceActionNotifier | Aplikasi mobile langsung memblokir presensi sebelum membuka kamera / kirim API | Sesuai harapan (error: 'Terdeteksi penggunaan Fake GPS') | Valid |
| BB-2.8 | Clock-out sebelum melakukan clock-in hari ini (Sequence Test) | POST /attendance/clock-out pada tanggal tanpa record clock-in | Sistem menolak dengan pesan 'Presensi clock-in belum ditemukan untuk hari ini.' | Sesuai harapan (HTTP 422) | Valid |
| BB-2.9 | Clock-out normal & pulang lebih awal dari jam shift (EP & BVA) | Shift selesai 17:00; uji clock-out 17:05 (normal) & 16:30 (pulang cepat) | Clock-out 17:05 -> early_leave=0; clock-out 16:30 -> early_leave_minutes=30 | Sesuai harapan (HTTP 200, durasi pulang cepat akurat) | Valid |
| BB-2.10 | Filter riwayat presensi karyawan per bulan & rentang tanggal (EP) | GET /attendance/history?month=2026-10 dan start_date..end_date | Menampilkan riwayat milik karyawan login secara terpaginasi tanpa data tenant lain | Sesuai harapan (HTTP 200, filter & isolasi akurat) | Valid |
| BB-2.11 | Akses rekap presensi berdasarkan role & isolasi tenant (RBAC) | GET /attendance/recap oleh Owner/HR/Manager vs Employee vs Tenant B | Owner/HR/Manager mendapat rekap tenant sendiri (200); Employee ditolak (403); 0 kebocoran | Sesuai harapan (HTTP 200 admin, HTTP 403 employee) | Valid |

#### 4.2.3 Pengujian Black Box Modul Pengajuan Overtime

**Tabel 11. Hasil Pengujian Black Box Modul Pengajuan, Revisi dan Pembatalan Overtime (9 Skenario)**

| Kode | Skenario Pengujian (Teknik) | Data Uji / Test Case | Hasil yang Diharapkan | Hasil Aktual | Kesimpulan |
|---|---|---|---|---|---|
| BB-3.1 | Pengajuan lembur sesi tunggal valid (EP Valid) | date: 2026-10-15, start: 17:00, end: 20:30, reason: Laporan akhir bulan | Pengajuan tersimpan status='pending' dengan duration_hours=3,5 jam | Sesuai harapan (HTTP 201, duration_hours=3.5) | Valid |
| BB-3.2 | Jam selesai lembur mendahului jam mulai (EP Invalid) | date: 2026-10-15, start: 19:00, end: 18:00, reason: Tes jam terbalik | Sistem menolak dengan HTTP 422 pada kolom end_time | Sesuai harapan (HTTP 422, validation error end_time) | Valid |
| BB-3.3 | Durasi satu sesi melebihi batas 24 jam (BVA > 1.440 mnt) | date: 2026-10-20 08:00 s/d end_date: 2026-10-21 09:00 (25 jam) | Sistem menolak dengan pesan 'Durasi satu sesi lembur maksimal 24 jam.' | Sesuai harapan (HTTP 422, validasi batas durasi) | Valid |
| BB-3.4 | Pengajuan lembur tumpang tindih dengan jadwal aktif (Overlap) | Sesi 1: 17:00-20:00 (aktif); Sesi 2: 19:00-21:00 pada tanggal sama | Sistem menolak dengan HTTP 422 karena bentrok rentang waktu | Sesuai harapan (HTTP 422, data bentrok ditolak) | Valid |
| BB-3.5 | Pengajuan batch multi-hari & sesi lintas hari/overnight (EP Valid) | 3 sesi: 20 Okt (17-19), 20 Okt (20-22), 21-22 Okt (23:00-02:00) | 1 header terkonsolidasi (total 7 jam) + 3 item rincian tersimpan & notifikasi HR | Sesuai harapan (HTTP 201, 3 items, total 7 jam) | Valid |
| BB-3.6 | Konflik tumpang tindih pada salah satu sesi dalam batch (Atomicity) | Batch 3 hari dengan sesi ke-2 bentrok terhadap lembur aktif di DB | Seluruh transaksi batch dibatalkan (atomic rollback), 0 record baru tersimpan | Sesuai harapan (HTTP 422, count DB tidak bertambah) | Valid |
| BB-3.7 | Pengajuan multipart batch dengan lampiran PDF <= 5 MB (EP Valid) | entries JSON (2 sesi) + berkas surat_lembur.pdf (128 KB) | Berkas tersimpan pada {id_companies}/overtimes dan attachment_url tersedia | Sesuai harapan (HTTP 201, file eksis di storage) | Valid |
| BB-3.8 | Revisi pengajuan berstatus pending vs sudah approved (State Test) | PUT /overtime/requests/{id} saat pending (ubah jam & file) vs saat approved | Revisi saat pending berhasil (HTTP 200, lampiran lama bersih); saat approved ditolak (422) | Sesuai harapan (HTTP 200 pending; HTTP 422 approved) | Valid |
| BB-3.9 | Pembatalan lembur pending vs approved vs milik karyawan lain (RBAC) | POST /overtime/requests/{id}/cancel untuk pending, approved, dan milik user lain | Pending berubah status='cancelled' (200); approved ditolak (422); milik lain ditolak (404) | Sesuai harapan (HTTP 200 / 422 / 404) | Valid |

#### 4.2.4 Pengujian Black Box Modul Pengajuan Cuti

**Tabel 12. Hasil Pengujian Black Box Modul Pengajuan Cuti dan Manajemen Kuota (8 Skenario)**

| Kode | Skenario Pengujian (Teknik) | Data Uji / Test Case | Hasil yang Diharapkan | Hasil Aktual | Kesimpulan |
|---|---|---|---|---|---|
| BB-4.1 | Melihat daftar jenis cuti dan kalkulasi saldo kuota (EP Valid) | GET /leave/types dan GET /leave/balance (kuota 12, used 2, pending 1) | Menampilkan 5 jenis cuti; saldo Cuti Tahunan: remaining=10, available=9 | Sesuai harapan (HTTP 200, angka saldo tepat) | Valid |
| BB-4.2 | Pengajuan cuti valid disertai berkas lampiran PDF (EP Valid) | Cuti Sakit, 3 hari (H+5 s/d H+7), surat_dokter.pdf (300 KB) | Tersimpan status='pending', total_days=3, attachment_url terisi, notifikasi HR | Sesuai harapan (HTTP 201, nomor LVR terbit) | Valid |
| BB-4.3 | Tanggal selesai cuti sebelum tanggal mulai (EP Invalid) | start_date: 2026-11-25, end_date: 2026-11-23, reason: Urusan keluarga | Sistem menolak dengan pesan 'Tanggal selesai cuti harus sama atau setelah tanggal mulai.' | Sesuai harapan (HTTP 422, validasi tanggal) | Valid |
| BB-4.4 | Pengajuan melebihi sisa kuota cuti tersedia (BVA Kuota) | Kuota tahunan = 2 hari; mengajukan Cuti Tahunan selama 3 hari | Sistem menolak dengan pesan 'Sisa kuota cuti tidak mencukupi...' | Sesuai harapan (HTTP 422, kuota terjaga) | Valid |
| BB-4.5 | Pengajuan cuti tumpang tindih dengan cuti aktif (Overlap) | Cuti 1: H+10 s/d H+12 (pending); Cuti 2: H+11 s/d H+13 | Sistem menolak dengan pesan 'Tanggal pengajuan cuti bertabrakan...' | Sesuai harapan (HTTP 422, anti-overlap aktif) | Valid |
| BB-4.6 | Pengajuan cuti dengan field wajib kosong (EP Invalid) | Payload tanpa start_date, end_date, atau reason | Sistem menolak dengan HTTP 422 dan pesan error spesifik tiap field | Sesuai harapan (HTTP 422, validasi FormRequest) | Valid |
| BB-4.7 | Melihat riwayat pengajuan cuti dengan filter status (EP Valid) | GET /leave/my-requests?status=pending | Menampilkan daftar terpaginasi hanya milik karyawan login berstatus pending + nomor LVR | Sesuai harapan (HTTP 200, filter akurat) | Valid |
| BB-4.8 | Pembuatan master jenis cuti oleh Owner/HR vs Employee (RBAC) | POST /leave/types oleh Owner/HR vs oleh Employee | Owner/HR berhasil membuat jenis cuti (HTTP 201); Employee ditolak (HTTP 403) | Sesuai harapan (HTTP 201 admin; HTTP 403 employee) | Valid |

#### 4.2.5 Pengujian Black Box Modul Approval Overtime

**Tabel 13. Hasil Pengujian Black Box Modul Approval Overtime (6 Skenario)**

| Kode | Skenario Pengujian (Teknik) | Data Uji / Test Case | Hasil yang Diharapkan | Hasil Aktual | Kesimpulan |
|---|---|---|---|---|---|
| BB-5.1 | Manager/HR melihat daftar approval beserta jam aktual presensi (EP) | GET /overtime/approvals oleh Manager/HR dengan filter status/tanggal | Menampilkan daftar lembur tenant sendiri lengkap dengan nomor OVR & actual_clock_in/out | Sesuai harapan (HTTP 200, jam presensi terlampir) | Valid |
| BB-5.2 | Manager menyetujui pengajuan lembur pending (EP Valid) | POST /overtime/approvals/{id}/action; action='approved', notes='Disetujui' | Status berubah 'approved', approved_by terisi ID Manager, notifikasi terkirim | Sesuai harapan (HTTP 200, status='approved') | Valid |
| BB-5.3 | HR menolak pengajuan lembur pending dengan catatan alasan (EP Valid) | POST /overtime/approvals/{id}/action; action='rejected', notes='Tidak urgen' | Status berubah 'rejected', rejected_reason menyimpan alasan penolakan, notifikasi terkirim | Sesuai harapan (HTTP 200, rejected_reason tersimpan) | Valid |
| BB-5.4 | Memproses ulang pengajuan lembur yang sudah diputuskan (State Test) | Mengirim action 'rejected' pada ID lembur yang sudah berstatus 'approved' | Sistem menolak dengan HTTP 422 ('Pengajuan lembur ini sudah diproses sebelumnya.') | Sesuai harapan (HTTP 422, status tidak berubah) | Valid |
| BB-5.5 | Karyawan biasa mencoba mengakses daftar/aksi approval lembur (RBAC) | GET /overtime/approvals dan POST .../action oleh user role='employee' | Sistem menolak seluruh permintaan dengan HTTP 403 Forbidden | Sesuai harapan (HTTP 403, proteksi peran aktif) | Valid |
| BB-5.6 | Manager tenant B mencoba melihat/menyetujui lembur tenant A (Tenant) | Manager PT B memanggil GET approvals & POST action atas ID lembur PT A | Daftar approval kosong (0 item PT A); aksi pada ID PT A ditolak HTTP 404 | Sesuai harapan (HTTP 200 kosong; HTTP 404 aksi) | Valid |

#### 4.2.6 Pengujian Black Box Modul Approval Cuti

**Tabel 14. Hasil Pengujian Black Box Modul Approval Cuti (6 Skenario)**

| Kode | Skenario Pengujian (Teknik) | Data Uji / Test Case | Hasil yang Diharapkan | Hasil Aktual | Kesimpulan |
|---|---|---|---|---|---|
| BB-6.1 | Manager/HR melihat daftar pengajuan cuti bawahan (EP Valid) | GET /leave/approvals?status=pending oleh Manager/HR | Menampilkan daftar pengajuan cuti tenant sendiri lengkap dengan relasi karyawan | Sesuai harapan (HTTP 200, data tenant terfilter) | Valid |
| BB-6.2 | Manager menyetujui pengajuan cuti pending & update saldo (EP Valid) | POST /leave/approvals/{id}/action; action='approved', notes='Disetujui' | Status menjadi 'approved', approved_by terisi, kuota used_days bertambah otomatis | Sesuai harapan (HTTP 200, saldo terpotong tepat) | Valid |
| BB-6.3 | HR menolak pengajuan cuti pending beserta alasan penolakan (EP) | POST /leave/approvals/{id}/action; action='rejected', notes='Ada rilis sprint' | Status menjadi 'rejected', rejected_reason tersimpan, kuota pending kembali tersedia | Sesuai harapan (HTTP 200, available_days pulih) | Valid |
| BB-6.4 | Memproses ulang cuti yang telah berstatus approved (State Test) | POST /leave/approvals/{id}/action dengan action='rejected' pada cuti approved | Sistem menolak dengan HTTP 422 ('Pengajuan cuti ini sudah diproses sebelumnya.') | Sesuai harapan (HTTP 422, konsistensi status terjaga) | Valid |
| BB-6.5 | Karyawan biasa mencoba melihat atau menyetujui pengajuan cuti (RBAC) | GET /leave/approvals dan POST .../action oleh user role='employee' | Sistem menolak akses dengan HTTP 403 Forbidden | Sesuai harapan (HTTP 403) | Valid |
| BB-6.6 | Manager tenant B mengakses atau menyetujui cuti tenant A (Tenant) | Manager PT B memanggil GET /leave/approvals & POST action ID cuti PT A | Data PT A tidak tampil pada daftar PT B; aksi persetujuan ditolak HTTP 404 | Sesuai harapan (HTTP 200 terisolasi; HTTP 404 aksi) | Valid |

### 4.3 Verifikasi Empiris PHPUnit dan Pembahasan

Sebagai validasi empiris yang dapat direproduksi atas hasil analisis White Box dan Black Box, seluruh lima suite pengujian otomatis PHPUnit yang mencakup keenam modul inti dijalankan secara langsung pada lingkungan backend Laravel 11 dengan basis data uji terisolasi (RefreshDatabase). Eksekusi menghasilkan 68 kasus uji yang seluruhnya lulus (100% pass rate) dengan total 354 assertions dan waktu eksekusi 2,29 detik. Rekapitulasi hasil eksekusi per suite disajikan pada Tabel 15, sedangkan visualisasi perbandingan nilai Cyclomatic Complexity V(G) serta distribusi kasus uji White Box, Black Box, dan PHPUnit ditampilkan pada Gambar 7.

**Tabel 15. Rekapitulasi Eksekusi Pengujian Otomatis PHPUnit pada Enam Modul Inti HRIS HR HUB**

| No | Suite Pengujian PHPUnit | Cakupan Modul Terkait | Jumlah Test | Lulus | Gagal | Status |
|---|---|---|---|---|---|---|
| 1 | Tests\Feature\AuthApiTest | M1: Login, Eager Load Relasi, Akun Nonaktif, Logout, /me | 8 | 8 | 0 | PASS |
| 2 | Tests\Feature\AttendanceApiTest | M2: Today Shift, Clock-In/Out Radius, Toleransi, Early Leave, History, Recap | 20 | 20 | 0 | PASS |
| 3 | Tests\Unit\GeofenceServiceTest | M2: Unit Test Akurasi Rumus Haversine (0m & Monas-Gambir) | 2 | 2 | 0 | PASS |
| 4 | Tests\Feature\OvertimeApiTest | M3 (18 test): Single/Batch/Overnight/Rollback/Revisi/Batal; M5 (6 test): Approval, RBAC, Tenant, Split Payroll | 24 | 24 | 0 | PASS |
| 5 | Tests\Feature\LeaveApiTest | M4 (9 test): Jenis Cuti, Saldo Kuota, Apply/Overlap; M6 (5 test): Approval, RBAC, Tenant Isolation | 14 | 14 | 0 | PASS |
| Total | 5 Suite Pengujian (354 Assertions, Durasi 2,29 detik) | Seluruh 6 Modul Inti HRIS HR HUB | 68 | 68 | 0 | 100% PASS |

![Gambar 7](docs/testing_figures/fig7_summary_metrics.png)

*Gambar 7. Perbandingan Cyclomatic Complexity V(G) terhadap Batas Risiko McCabe dan Distribusi Kasus Uji White Box, Black Box, serta PHPUnit per Modul*

Berdasarkan hasil komparatif pada Tabel 8, Tabel 9 sampai Tabel 15, serta Gambar 7, terdapat tiga temuan teknis utama yang menegaskan keunggulan pendekatan pengujian gabungan White Box dan Black Box pada arsitektur HRIS HR HUB. Pertama, seluruh enam modul inti mempertahankan nilai Cyclomatic Complexity V(G) pada rentang 4 hingga 6 dengan rata-rata 5,00. Mengacu pada klasifikasi McCabe (1976), nilai tersebut tergolong dalam kategori kompleksitas rendah dan terstruktur (V(G) <= 10). Rendahnya kompleksitas percabangan pada lapisan Controller dan Service dicapai berkat pemisahan tanggung jawab arsitektur (separation of concerns), di mana validasi sintaksis input didelegasikan secara khusus ke kelas FormRequest (seperti LoginRequest, ClockInRequest, ApplyOvertimeRequest, dan ApplyLeaveRequest), sementara logika bisnis inti dienkapsulasi di dalam Service Class.

Kedua, pengujian White Box dan Black Box terbukti saling melengkapi dalam memverifikasi integritas bisnis yang tidak cukup diuji oleh salah satu metode saja. Sebagai contoh, pada Modul Pengajuan Overtime, analisis White Box memetakan jalur percabangan antara mode tunggal dan batch serta jalur rollback ketika terjadi konflik jadwal, sedangkan Black Box Boundary Value Analysis dan pengujian otomatis membuktikan bahwa transaksi lintas pergantian hari (23:00-02:00), hari sela pada pengajuan multi-hari (sparse dates), hingga pemecahan jam lembur lintas bulan pada slip gaji berjalan tanpa kesalahan kalkulasi. Demikian pula pada Modul Absensi, uji unit GeofenceServiceTest memverifikasi presisi kalkulasi Haversine (jarak 0 meter untuk titik identik dan ~400-420 meter untuk koordinat Monas-Gambir), sedangkan Black Box mengonfirmasi batas toleransi keterlambatan tepat pada menit ke-15 dan pencegahan pemalsuan GPS (isMocked) pada lapisan mobile.

Ketiga, dibanding penelitian acuan Praniffa et al. (2023) yang menguji dua alur White Box dan enam halaman Black Box secara manual tanpa isolasi multi-tenant, penelitian ini memperluas cakupan ke enam modul transaksi korporat yang saling terhubung serta membuktikan secara kuantitatif ketahanan kontrol akses. Seluruh skenario pelanggaran otorisasi peran (employee mengakses endpoint rekap presensi, master jenis cuti, approval overtime, maupun approval cuti) secara konsisten ditolak dengan kode HTTP 403, sementara seluruh percobaan pembacaan maupun persetujuan lintas tenant (id_companies berbeda) ditolak dengan kode HTTP 404 tanpa membocorkan eksistensi data perusahaan lain.

### 4.4 Keterbatasan Penelitian (Limitations)

Meskipun hasil pengujian menunjukkan tingkat kelulusan 100% pada seluruh 30 jalur White Box, 47 skenario Black Box, dan 68 pengujian otomatis PHPUnit, penelitian ini memiliki beberapa keterbatasan yang perlu dicatat secara transparan. Pertama, pengujian otomatis dieksekusi pada lapisan REST API dan layanan backend menggunakan basis data uji SQLite in-memory (RefreshDatabase); pengujian antarmuka end-to-end otomatis pada peramban Web Admin Next.js (misalnya dengan Playwright atau Cypress) serta pengujian perangkat fisik lintas versi sistem operasi Android dan iOS untuk aplikasi Flutter (fluktuasi akurasi sinyal satelit GPS di dalam ruangan, variasi izin kamera perangkat keras, dan kondisi jaringan seluler tidak stabil) belum diotomatisasi secara penuh dalam siklus uji ini.

Kedua, evaluasi White Box berfokus pada alur kendali keputusan utama (Basis Path Testing) dari masing-masing modul dan belum mencakup analisis mutation testing untuk mengukur ketahanan suite uji terhadap mutasi kode buatan, maupun pengujian non-fungsional seperti uji beban konkuren (load dan stress testing) saat ratusan karyawan melakukan clock-in secara bersamaan pada jam masuk kerja. Keterbatasan ini menjadi landasan rekomendasi pengujian lanjutan sebelum implementasi skala penuh pada seluruh cabang perusahaan.

## 5. Simpulan dan Saran

Penelitian ini telah melaksanakan pengujian perangkat lunak secara sistematis menggunakan kombinasi metode White Box Testing dan Black Box Testing pada enam modul inti sistem HRIS HR HUB untuk PT Steel Pipe Industry of Indonesia Tbk, yaitu Login, Absensi/Presensi, Pengajuan Overtime, Pengajuan Cuti, Approval Overtime, dan Approval Cuti. Berdasarkan hasil analisis struktural, fungsional, dan eksekusi pengujian otomatis, dapat ditarik tiga simpulan utama:

1. Pada pengujian White Box Testing berbasis Basis Path dan Cyclomatic Complexity McCabe, seluruh enam modul inti memiliki tingkat kompleksitas rendah dan terstruktur dengan rentang nilai V(G) = 4 hingga V(G) = 6 (rata-rata 5,00), berada jauh di bawah ambang batas risiko V(G) = 10. Seluruh 30 jalur independen (Login: 4 jalur, Absensi: 5 jalur, Pengajuan Overtime: 5 jalur, Pengajuan Cuti: 6 jalur, Approval Overtime: 5 jalur, dan Approval Cuti: 5 jalur) berhasil dieksekusi 100% sesuai alur logika kode sumber tanpa ditemukan dead path maupun kesalahan percabangan.

2. Pada pengujian Black Box Testing menggunakan teknik Equivalence Partitioning, Boundary Value Analysis, dan pengujian keamanan akses, seluruh 47 skenario uji fungsional memperoleh status Valid (100%). Sistem terbukti akurat dalam memvalidasi radius geofencing Haversine, batas toleransi keterlambatan 15 menit, durasi lembur multi-hari/lintas hari dengan rollback atomik, perhitungan kuota cuti (used_days, pending_days, available_days), pencegahan pemrosesan persetujuan ulang, penegakan hak akses peran (HTTP 403), serta isolasi data lintas tenant berbasis id_companies (HTTP 404).

3. Verifikasi empiris melalui eksekusi lima suite pengujian otomatis PHPUnit menghasilkan 68 pengujian lulus (354 assertions, 0 gagal) dalam waktu 2,29 detik, yang mengonfirmasi bahwa keenam modul inti sistem HRIS HR HUB telah memenuhi persyaratan fungsional dan struktural sehingga siap dioperasikan.

Sebagai saran pengembangan lanjutan, tim pengembang disarankan menambahkan pengujian end-to-end otomatis pada antarmuka Web Admin (Playwright) dan aplikasi Mobile (Flutter Integration Test), melaksanakan uji kinerja beban (load testing) menggunakan k6 atau Apache JMeter untuk simulasi lonjakan presensi serentak pada pukul 08:00 WIB, serta menerapkan mutation testing dan integrasi Continuous Integration (CI) agar setiap perubahan kode di masa mendatang tetap terverifikasi otomatis.

## Pernyataan Akademik dan Deklarasi Etika

**Ketersediaan Data (Data Availability Statement):** Kode sumber aplikasi HRIS HR HUB, skrip pengujian otomatis PHPUnit (AuthApiTest, AttendanceApiTest, GeofenceServiceTest, OvertimeApiTest, dan LeaveApiTest), serta skrip pembangkitan diagram Flowchart dan Flowgraph tersimpan pada repositori internal proyek pengembangan HRIS PT Steel Pipe Industry of Indonesia Tbk dan tersedia untuk keperluan audit akademik atas permintaan yang wajar kepada penulis korespondensi tanpa menyertakan data pribadi karyawan aktual.

**Deklarasi Etika (Ethics Declaration):** Seluruh eksperimen pengujian perangkat lunak dilakukan menggunakan data simulasi (seed data dan factory test data) pada basis data uji terisolasi (SQLite in-memory RefreshDatabase). Penelitian ini tidak melibatkan subjek manusia secara langsung maupun pemrosesan data pribadi riil karyawan, sehingga tidak memerlukan persetujuan komite etik penelitian klinis/sosial.

**Kontribusi Penulis (Author Contributions - CRediT):** [Nama Penulis 1]: Conceptualization, Methodology, Software, Validation, Writing - Original Draft. [Nama Penulis 2]: Software, Formal Analysis, Visualization, Investigation. [Nama Penulis 3]: Data Curation, Writing - Review & Editing, Supervision. (Catatan: Sesuaikan rincian peran CRediT di atas sesuai kontribusi aktual anggota tim.)

**Pernyataan Konflik Kepentingan (Conflict of Interest Statement):** Para penulis menyatakan tidak terdapat konflik kepentingan finansial maupun non-finansial yang dapat memengaruhi objektivitas rancangan pengujian, interpretasi hasil, atau pelaporan dalam karya ilmiah ini.

**Pernyataan Pendanaan (Funding Acknowledgment):** Penelitian dan pengujian sistem ini tidak menerima pendanaan eksternal dari lembaga pemberi hibah publik, komersial, maupun sektor nirlaba (no external funding), serta dilaksanakan secara mandiri sebagai bagian dari kegiatan akademik pengembangan proyek perangkat lunak.

**Keterbukaan Penggunaan AI (AI Disclosure Statement):** Penyusunan naskah laporan akademik ini dibantu oleh perangkat bantu penulisan ilmiah berbasis kecerdasan buatan (AI) untuk perancangan struktur penulisan, verifikasi kelengkapan sitasi, pembuatan skrip visualisasi diagram Flowchart/Flowgraph, serta pemformatan dokumen Word. Seluruh analisis kode sumber, eksekusi suite PHPUnit aktual, verifikasi perhitungan Cyclomatic Complexity, argumen teknis, dan simpulan akhir telah ditelaah, divalidasi, dan menjadi tanggung jawab penuh penulis.

## Daftar Pustaka

- Cholifah, W. N., Yulianingsih, Y., & Sagita, S. M. (2018). Pengujian Black Box Testing pada Aplikasi Action & Strategy Berbasis Android dengan Teknologi Phonegap. *STRING (Satuan Tulisan Riset dan Inovasi Teknologi)*, *3*(2), 206. https://doi.org/10.30998/string.v3i2.3048
- Crisna, M. A. (2022). Aplikasi Presensi Karyawan Menggunakan Geolocation dan Metode Haversine Berbasis Android. *Journal of Technopreneurship and Information System (JTIS)*, *5*(3), 107-115. https://doi.org/10.36085/jtis.v5i3.3793
- Fauzi, F. A., Putra, G. E., Supriyanto, S., Saputra, N. A., & Desyani, T. (2020). Pengujian Terhadap Aplikasi Parking Management Menggunakan Metode Black-Box Berbasis Equivalence Partitions. *Jurnal Teknologi Sistem Informasi dan Aplikasi (JTSI)*, *3*(2), 64-68. https://doi.org/10.32493/jtsi.v3i2.4685
- Fedianto, M. H. S., Aditiawan, F. P., & Al Haromainy, M. M. (2024). Pengujian Sistem Jaringan Dokumentasi dan Informasi Menggunakan Black Box Testing dan White Box Testing. *Jurnal Publikasi Sistem Informasi dan Manajemen Bisnis (JUPSIM)*, *3*(1), 213-221. https://doi.org/10.55606/jupsim.v3i1.2447
- Ilham, A. A., Azmi, A., Ramadhani, A. R., Abeda Falah, D. F., & Saifudin, A. (2021). Pengujian Sistem Informasi Parkir PT KISP Berbasis Desktop dengan Metode Black-Box. *Jurnal Informatika Universitas Pamulang*, *6*(1), 96-101. https://doi.org/10.32493/informatika.v6i1.8547
- ISO/IEC/IEEE. (2021). *ISO/IEC/IEEE 29119-4:2021 Software and systems engineering - Software testing - Part 4: Test techniques* (2nd ed.). International Organization for Standardization.
- Listiawan, I., Zaidir, Winardi, S., & Aini, F. N. (2023). Sistem Informasi Presensi dengan Validasi Radius Lokasi Menggunakan Formula Haversine (Studi Kasus: PT. PICSI). *Jurnal Informatika Komputer, Bisnis dan Manajemen*, *21*(1), 12-23. https://doi.org/10.61805/fahma.v21i1.21
- McCabe, T. J. (1976). A Complexity Measure. *IEEE Transactions on Software Engineering*, *SE-2*(4), 308-320. https://doi.org/10.1109/TSE.1976.233837
- Mughni, M. D., & Devi, P. A. R. (2023). Implementation of Teacher Presence System Using Mobile-Based Geofencing & Haversine Formula Methods. *Applied Technology and Computing Science Journal*, *6*(1), 31-40. https://doi.org/10.33086/atcsj.v6i1.4119
- Mulyati, S., Kusyadi, I., Akbar, S. A. A., Saputra, A., & Hidayat, H. (2022). Pengujian Aplikasi Sistem Informasi Absensi Karyawan PT Prakarsa Mitra Andalan Menggunakan Metode Black Box. *Jurnal Teknologi Sistem Informasi dan Aplikasi (JTSI)*, *5*(2), 115-119. https://doi.org/10.32493/jtsi.v5i2.17595
- Myers, G. J., Sandler, C., & Badgett, T. (2011). *The Art of Software Testing* (3rd ed.). John Wiley & Sons. ISBN 978-1-118-03196-4.
- Ndaumanu, R. I. (2023). Pengujian Sistem Informasi Perpustakaan Berbasis Website dengan Basis Path Testing. *Justek: Jurnal Sains dan Teknologi*, *6*(1), 123-134. https://doi.org/10.31764/justek.v6i1.13808
- Praniffa, A. C., Syahri, A., Sandes, F., Fariha, U., & Giansyah, Q. A. (2023). Pengujian Black Box dan White Box Sistem Informasi Parkir Berbasis Web. *Jurnal Testing dan Implementasi Sistem Informasi (JTISI)*, *1*(1), 1-16. https://doi.org/10.55583/jtisi.v1i1.321
- Pratama, M. A., & Nur'aini, S. (2024). Pengujian White-Box Menggunakan Teknik Basis Path pada Sistem Informasi Pengajuan dan Monitoring Kerja Praktik. *Walisongo Journal of Information Technology (WJIT)*, *6*(2), 53-66. https://doi.org/10.21580/wjit.2024.6.2.34408
- Pressman, R. S., & Maxim, B. R. (2020). *Software Engineering: A Practitioner's Approach* (9th ed.). McGraw-Hill Education. ISBN 978-1-260-54800-6.
- Priyaungga, B. A., Aji, D. B., Syahroni, M., Aji, N. T. S., & Saifudin, A. (2020). Pengujian Black Box pada Aplikasi Perpustakaan Menggunakan Teknik Equivalence Partitions. *Jurnal Teknologi Sistem Informasi dan Aplikasi (JTSI)*, *3*(3), 150-157. https://doi.org/10.32493/jtsi.v3i3.5343
- Sommerville, I. (2016). *Software Engineering* (10th ed.). Pearson Education. ISBN 978-0-13-394303-0.
