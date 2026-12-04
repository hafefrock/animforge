# AnimForge Roadmap

AnimForge adalah editor animasi dan video 2D berbasis Godot untuk HP. Godot dipakai sebagai mesin scene, preview, animasi, shader, particle, kamera, dan timeline. AnimForge bukan game; kategori Game Dev hanya merupakan jalur teknis untuk menjalankan proyek Godot di lingkungan Manus.

Repositori utama: https://github.com/hafefrock/animforge

## Visi Produk

Pengguna dapat membuat video bergaya game atau motion graphics dengan dua cara:

1. **Manual:** memasukkan aset, menyusun layer, mengatur timeline, membuat keyframe, mengatur kamera, teks, efek, audio, dan export.
2. **Dengan bantuan AI:** menjelaskan gerakan atau scene menggunakan bahasa biasa, lalu AI membuat draft GDScript, SVG, shader, particle configuration, atau timeline JSON yang masih dapat diedit manual.

AI di AnimForge adalah **code assistant**, bukan generator gambar/video wajib. Aset dapat berasal dari pengguna, aset gratis berlisensi, SVG, drawing procedural, shader, particle, sprite sheet, atau model lokal. Tidak ada ketergantungan pada AI image generation atau AI video generation berbayar.

---

## Prinsip Produk

- **Manual tetap menjadi sumber kebenaran.** Semua hasil AI harus dapat diperiksa, diubah, di-undo, dan diedit melalui UI.
- **Tidak ada AI generation berbayar sebagai dependensi inti.** Editor harus tetap berguna tanpa API image/video generation.
- **Godot adalah mesin visual, bukan satu-satunya mesin media.** Godot menangani scene dan preview; MediaCodec/FFmpeg menangani decoding, encoding, dan render final.
- **Data terstruktur lebih penting daripada kode bebas.** Project dan timeline disimpan sebagai JSON/Resource agar dapat diedit manual maupun oleh AI.
- **Mobile-first.** Android menjadi target awal. UI harus nyaman untuk sentuhan, portrait, dan perangkat dengan resource terbatas.
- **Modular.** Importer, renderer, audio engine, AI assistant, dan native Android bridge dipisahkan agar dapat diganti.
- **Tidak menimpa repositori lama.** Perubahan produk disimpan di repositori `animforge`.

---

## Status Saat Ini

### Tahap 0 — Fondasi Editor Godot

**Status: SELESAI**

Sudah tersedia:

- Project Godot dengan identitas AnimForge.
- Scene utama editor, bukan scene gameplay maze.
- Preview procedural berisi langit malam, bulan, gunung, kota, hujan, kamera, dan karakter code-drawn.
- Timeline dengan track camera, hero/walk, background, dan dialog.
- Scrubbing playhead.
- Play, pause, reset, dan penambahan keyframe manual.
- Panel asset untuk sprite sheet, scene procedural, particle, text, camera, dan audio.
- Inspector sederhana untuk posisi, opacity, dan camera zoom.
- Panel AI code-only yang menghasilkan draft GDScript lokal/deterministik.
- Tombol Apply draft yang memperbarui timeline.
- Layout desktop tiga panel.
- Layout portrait HP dengan panel samping yang disembunyikan otomatis.
- Source check dan exported pack check berhasil.
- Repositori GitHub sudah public.

File penting:

- `scripts/main.gd`
- `scripts/animforge_stage.gd`
- `scripts/animforge_timeline.gd`
- `scenes/main.tscn`
- `project.godot`
- `test/test_suite.gd`
- `tools/verify_exported_pack.gd`

Batasan tahap ini:

- Preview masih menggunakan visual procedural contoh.
- Import file asli belum terhubung ke Android picker.
- Project JSON belum menjadi format penyimpanan utama.
- Export MP4 belum terhubung ke MediaCodec/FFmpeg.
- AI assistant masih berupa draft lokal, belum terhubung ke model AI eksternal atau model lokal.

---

## Tahap 1 — Identitas Editor dan Workspace Mobile

**Status: SELESAI**

Tujuan: mengubah preview dari kesan game editor menjadi aplikasi animation/video editor yang jelas.

Pekerjaan:

- Ganti istilah `hero` menjadi `object`, `layer`, atau `sprite`.
- Buat workspace dengan mode `Edit`, `Preview`, dan `Export`.
- Tambahkan tab/panel mobile untuk Asset, Inspector, Timeline, dan AI.
- Tambahkan media bin dengan thumbnail dan nama asset.
- Tambahkan project title, scene title, dan durasi project.
- Buat stage kosong sebagai default; scene procedural hanya menjadi contoh.
- Sediakan pilihan aspect ratio: 16:9, 9:16, 1:1, dan custom.
- Tampilkan timecode dan frame rate secara konsisten.
- Tambahkan undo/redo UI.
- Hapus semua copy yang masih mengarah ke game maze atau gameplay.

Kriteria selesai:

- Pengguna langsung memahami bahwa aplikasi ini adalah editor animasi/video.
- Workspace portrait dapat dipakai tanpa panel desktop yang terlalu kecil.
- Tidak ada istilah gameplay pada UI utama.
- Check source dan pack tetap lulus.
- Screenshot desktop dan portrait diperiksa setelah implementasi.

Hasil implementasi:

- UI utama sekarang memakai istilah `object`, `layer`, `sprite`, `media bin`, dan `canvas`, tanpa copy gameplay.
- Workspace memiliki mode Edit, Preview, dan Export, metadata scene/durasi/fps, pilihan aspect ratio, serta tombol Undo/Redo.
- Portrait memiliki tab Asset, Inspector, Timeline, dan AI untuk mengalihkan panel tanpa memaksakan tiga kolom desktop.
- Canvas dimulai kosong; scene procedural dimuat melalui tombol `Load example` sebagai contoh yang dapat diganti.
- Source check, preview pack check, test suite (16 checks), dan `git diff --check` berhasil.

---

## Tahap 2 — Format Project dan Scene JSON

**Status: SELESAI**

Tujuan: membuat format data yang menjadi penghubung antara editor manual, AI, Godot, dan renderer.

Format awal yang direncanakan:

```json
{
  "format_version": 1,
  "project": {
    "name": "untitled",
    "width": 1280,
    "height": 720,
    "fps": 30,
    "duration": 12.0
  },
  "assets": [],
  "tracks": [],
  "markers": []
}
```

Pekerjaan:

- Definisikan schema project.
- Definisikan asset reference tanpa menyimpan path absolut perangkat.
- Definisikan layer, track, keyframe, easing, transform, opacity, dan visibility.
- Definisikan camera keyframe.
- Definisikan text, SVG, shader, particle, dan audio layer.
- Buat loader dan saver versioned.
- Validasi JSON sebelum diterapkan ke scene.
- Sediakan migrasi schema untuk versi project lama.
- Tambahkan autosave lokal yang aman.

Kriteria selesai:

- Project dapat disimpan dan dibuka kembali tanpa kehilangan timeline.
- Invalid JSON tidak dapat merusak scene aktif.
- Undo/redo dapat bekerja berbasis snapshot atau operation log.
- AI dapat membaca dan mengubah sebagian project tanpa menimpa bagian lain.

Hasil implementasi tahap ini:

- `scripts/animforge_project.gd` menyediakan format version 1 dengan metadata project, asset reference relatif, track, keyframe, marker, dan tipe layer dasar.
- Validator menolak struktur wajib yang hilang, ukuran/fps/durasi tidak valid, serta path asset absolut.
- Loader, saver, migrasi dasar, dan autosave ke `user://animforge_autosave.json` sudah tersedia sebagai API internal.
- Editor membuat dokumen project aktif saat boot; tombol New, Open, dan Save mengelola autosave snapshot lokal.
- Timeline disinkronkan ke track/keyframe JSON; undo/redo memulihkan snapshot dokumen tanpa menghapus track lain.
- AI Apply menambahkan perubahan terbatas ke project aktif melalui snapshot, sehingga perubahan lain tetap dipertahankan.
- Test round-trip JSON, New/Open timeline, undo/redo, dan validasi schema berhasil; source check, pack check, dan test suite lulus.

Catatan: pemetaan properti animasi yang lebih lengkap dan schema layer khusus akan diperluas pada Tahap 3–6 tanpa mengubah format version 1.

---

## Tahap 3 — Asset Pipeline 2D

**Status: SELESAI**

Tujuan: membuat alur aset 2D yang cocok untuk sprite sheet dan workflow gratis.

Pekerjaan:

- Import PNG, JPG, WebP, SVG, dan sprite sheet.
- Sprite sheet slicer dengan jumlah kolom/baris atau ukuran frame.
- Preview animation clip: idle, walk, run, jump, attack, custom.
- Pengaturan pivot, anchor, scale, filter, dan frame rate.
- Asset relink jika file dipindahkan.
- Salin aset ke folder project dengan metadata sumber.
- Dukungan sprite atlas dan texture region.
- Editor sederhana untuk membuat sprite sheet procedural berbasis grid warna.
- Dukungan asset gratis dengan catatan lisensi.

Kriteria selesai:

- Pengguna dapat memilih file lokal dan melihatnya di media bin.
- Sprite sheet dapat dislice tanpa kode manual.
- Sprite clip dapat dimasukkan ke timeline dan dipreview.
- Asset path tetap relatif dan project dapat dipindahkan.

Hasil implementasi tahap ini:

- `scripts/animforge_asset_pipeline.gd` mendukung PNG, JPG/JPEG, WebP, dan SVG dengan metadata nama, source, license note, pivot, anchor, scale, dan filter.
- File yang dipilih melalui FileDialog disalin ke `user://animforge_assets` dan project menyimpan path relatif `assets/<filename>`.
- Media bin sekarang dinamis, dapat memilih asset, menampilkan status clip, serta memiliki slicer grid kolom/baris dan FPS.
- Sprite sheet dapat menghasilkan clip custom dengan region frame dan durasi per frame; relink mengganti nama/path relatif tanpa mengubah asset ID.
- Generator procedural grid menyediakan sprite sheet code-only dengan metadata lisensi original.
- Source check, pack check, `git diff --check`, dan test suite (36 checks) berhasil.

---

## Tahap 4 — Timeline dan Keyframe Production

**Status: SELESAI**

Tujuan: menjadikan timeline cukup kuat untuk produksi animasi pendek.

Pekerjaan:

- Track video, sprite, shape, text, camera, effect, dan audio.
- Drag clip dan keyframe.
- Trim, split, duplicate, delete, dan ripple edit.
- Multi-select dan group layer.
- Keyframe position, scale, rotation, opacity, color, crop, dan custom property.
- Easing linear, ease-in, ease-out, bezier sederhana, dan step.
- Onion skin untuk animasi frame-by-frame.
- Snapping ke frame, marker, dan clip edge.
- Zoom timeline dan navigasi touch.
- Copy/paste keyframe.
- Lock, hide, solo, mute, dan rename track.

Kriteria selesai:

- Animasi karakter dapat dibuat hanya melalui UI.
- Semua perubahan manual masuk ke format project JSON.
- Timeline tetap nyaman digunakan pada portrait HP.
- Scrubbing preview dan timeline selalu sinkron.

Hasil implementasi tahap ini:

- Timeline mendukung track camera, object/sprite, background, dialog, serta track custom dengan metadata lock, hide, solo, dan mute.
- Clip memiliki operasi trim, split, duplicate, delete, dan ripple edit; track dapat di-rename dan keyframe dapat dicopy/paste.
- Property keyframe tersedia untuk position, scale, rotation, opacity, dan custom property dengan easing linear/ease-in/ease-out/ease-in-out/step sebagai data timeline.
- Snap ke frame, zoom timeline, navigasi mouse/touch, dan onion skin toggle tersedia di timeline production.
- Timeline menyimpan keyframe property dan clip ke project JSON, sehingga perubahan manual dapat disimpan, di-undo, dan dibuka kembali.
- Source check, pack check, `git diff --check`, dan test suite (46 checks) berhasil.

---

## Tahap 5 — Background Procedural dan Scene Builder

**Status: SEBAGIAN — contoh procedural sudah ada**

Tujuan: memungkinkan pembuatan background tanpa generator gambar.

Pekerjaan:

- Gradient sky, polygon mountain, city block, cloud, star, dan water generator.
- Parallax layer dengan kecepatan berbeda.
- Shader library: fog, rain, snow, glow, water, noise, scanline, chromatic shift.
- Particle presets: rain, snow, dust, smoke, fire, leaves, sparks.
- SVG generator untuk bentuk vector sederhana.
- Tile/tileset builder untuk environment 2D.
- Scene templates yang dapat dikustomisasi.
- Parameter inspector untuk mengubah warna, density, speed, seed, dan depth.
- Seed deterministic agar hasil procedural dapat diulang.

Kriteria selesai:

- Background dapat dibuat tanpa AI image generation.
- Setiap layer dapat diedit terpisah.
- Hasil procedural konsisten ketika project dibuka ulang.
- AI dapat membuat konfigurasi background melalui JSON atau GDScript.

---

## Tahap 6 — AI Code Assistant yang Aman

**Status: SEBAGIAN — draft lokal sudah ada**

Tujuan: AI membantu menulis kode/config tanpa mengambil alih editor.

Pekerjaan:

- Prompt untuk gerakan, kamera, background, shader, particle, dan text animation.
- Output utama berupa Timeline JSON yang tervalidasi.
- Output lanjutan berupa GDScript, SVG, shader, atau particle config.
- Preview diff sebelum perubahan diterapkan.
- Tombol Generate, Preview, Apply, dan Undo.
- Error feedback dari Godot ke assistant.
- API allowlist agar kode tidak bebas mengakses file system.
- Sandbox eksekusi script.
- Template prompt lokal agar fitur dasar tetap gratis/offline.
- Adapter opsional untuk model AI lokal atau provider yang dipilih pengguna.
- Tidak mengaktifkan image/video generation sebagai dependensi.

Kriteria selesai:

- Prompt seperti “buat karakter berjalan dari kiri ke kanan selama 4 detik” menghasilkan timeline valid.
- Prompt seperti “buat background kota malam dengan hujan” menghasilkan layer procedural.
- AI tidak menghapus layer yang tidak diminta.
- Kode yang gagal tidak langsung diterapkan ke project.
- Semua perubahan AI dapat di-undo.

---

## Tahap 7 — Import Media di Android

**Status: BELUM DIMULAI**

Tujuan: memasukkan aset dari HP secara stabil dan hemat memori.

Pekerjaan:

- Android Storage Access Framework/file picker.
- Import dari Galeri, Files, dan folder project.
- Permission handling yang minimal.
- Copy atau reference mode untuk aset besar.
- Thumbnail generation.
- Proxy image/video untuk preview ringan.
- Metadata duration, dimensions, fps, codec, dan orientation.
- Error handling untuk format yang tidak didukung.
- Background import task dengan progress.
- Cache yang dapat dibersihkan.

Kriteria selesai:

- Pengguna dapat memilih sprite sheet, gambar, video, audio, dan font dari HP.
- Import tidak membekukan UI.
- Asset besar tidak dimuat seluruhnya ke RAM.
- File dapat ditemukan kembali setelah aplikasi dibuka ulang.

---

## Tahap 8 — Audio dan Musik

**Status: BELUM DIMULAI**

Tujuan: menyediakan audio track dasar untuk video animasi.

Pekerjaan:

- Import WAV, OGG, MP3, dan format yang didukung Android.
- Audio track pada timeline.
- Waveform thumbnail/proxy.
- Trim, split, volume, pan, fade in, dan fade out.
- Audio preview mengikuti playhead.
- Mute, solo, lock, dan ducking sederhana.
- Sinkronisasi audio dengan scene.
- Audio mixing ke renderer final.
- Tidak menambahkan musik AI secara otomatis.

Kriteria selesai:

- Audio dapat disusun di timeline.
- Scrubbing dan playback cukup sinkron untuk editing.
- Export mempertahankan track audio sesuai pilihan pengguna.
- Rute audio kosong tetap aman dan tidak menghasilkan error.

---

## Tahap 9 — Video Preview dan Media Engine

**Status: BELUM DIMULAI**

Tujuan: menghubungkan video asli dengan scene Godot tanpa membuat preview terlalu berat.

Pekerjaan:

- Video layer dengan MediaCodec Android.
- Texture/video frame bridge ke Godot.
- Proxy resolution 360p/540p/720p.
- Frame cache bounded.
- Seek dan scrub yang toleran terhadap keyframe codec.
- Video crop, fit, fill, rotate, dan mirror.
- Video opacity dan blend mode.
- Fallback FFmpeg untuk format yang tidak didukung native.
- Error recovery jika decoder gagal.

Kriteria selesai:

- Video dari galeri dapat dimasukkan ke timeline.
- Preview dapat seek tanpa crash.
- Memory usage tetap dibatasi.
- Format yang tidak didukung memberikan pesan yang jelas.

---

## Tahap 10 — Renderer dan Export MP4

**Status: BELUM DIMULAI**

Tujuan: menghasilkan file video final dari scene dan timeline.

Pekerjaan:

- Render frame-by-frame berdasarkan fps project.
- Export melalui MediaCodec Android jika memungkinkan.
- FFmpeg fallback untuk compositing/mixing yang lebih kompleks.
- Export 720p, 1080p, dan custom resolution.
- H.264/H.265 sesuai dukungan perangkat.
- MP4 dengan audio.
- Progress, estimasi waktu, pause/cancel, dan retry.
- Background export task.
- Save ke MediaStore/Galeri.
- Share ke aplikasi lain.
- Render test untuk frame deterministik.

Kriteria selesai:

- Video hasil dapat diputar di Galeri Android.
- Durasi, fps, orientasi, dan audio benar.
- Cancel tidak meninggalkan file rusak.
- Export tidak bergantung pada screen recording.

---

## Tahap 11 — Mobile UX dan Performance

**Status: BELUM DIMULAI**

Tujuan: membuat editor nyaman dipakai pada HP dengan resource terbatas.

Pekerjaan:

- Portrait-first workspace.
- Bottom sheet untuk Inspector dan AI Assistant.
- Pinch zoom timeline.
- Long press untuk menu clip.
- Drag handle yang cukup besar untuk jari.
- Safe area untuk notch dan navigation bar.
- Low preview quality mode.
- Proxy toggle.
- Reduced motion mode.
- GPU/CPU profiling.
- Object pooling untuk particle dan preview layers.
- Batas jumlah layer dan fallback per device tier.
- Autosave dan recovery setelah aplikasi ditutup.

Kriteria selesai:

- UI tetap terbaca pada layar kecil.
- Tidak ada freeze saat scrub atau membuka asset bin.
- Editor dapat pulih dari force close.
- Preview tidak menghabiskan resource secara tidak terkendali.

---

## Tahap 12 — Native Android Integration

**Status: BELUM DIMULAI**

Tujuan: menggabungkan Godot dengan service native Android secara modular.

Modul yang direncanakan:

```text
Godot UI/Scene
    |
    +-- GDScript timeline/project model
    |
    +-- GDExtension bridge
            |
            +-- Kotlin/Java file picker
            +-- MediaCodec video decoder/encoder
            +-- MediaStore/Gallery writer
            +-- Android background worker
            +-- FFmpeg fallback
```

Pekerjaan:

- Plugin Kotlin/Java atau GDExtension C++.
- Message protocol antara Godot dan native layer.
- Typed request/response untuk import, decode, render, export, dan share.
- Error codes yang konsisten.
- Cancellation token.
- Android lifecycle handling.
- Test pada beberapa ukuran layar dan versi Android.

Kriteria selesai:

- Native module dapat dipanggil tanpa membuat UI bergantung pada implementation detail.
- Activity pause/resume tidak merusak export.
- Error native tampil sebagai pesan editor yang dapat dimengerti.

---

## Tahap 13 — Testing, Packaging, dan Release

**Status: BELUM DIMULAI**

Tujuan: menyiapkan aplikasi yang dapat diuji dan didistribusikan.

Pekerjaan:

- Unit test project schema.
- Unit test timeline operations.
- Test sprite sheet slicing.
- Test deterministic background.
- Test AI JSON validation.
- Test import error cases.
- Test render output metadata.
- Android smoke test.
- APK debug build.
- APK release build.
- Privacy policy dan license notice.
- Third-party notices.
- Crash/log diagnostics yang tidak membocorkan aset pengguna.
- Dokumentasi cara kontribusi.
- Dokumentasi plugin/engine API.

Kriteria selesai:

- Source check dan pack check lulus.
- Test Android dasar lulus.
- Project dapat dibangun dari clean checkout.
- README dan roadmap mencerminkan fitur nyata.
- Tidak ada klaim fitur yang belum selesai.

---

## Aturan Pembaruan Roadmap

Aturan ini wajib diikuti untuk setiap tahap:

1. **Sebelum mulai tahap:** ubah status tahap menjadi `SEDANG DIKERJAKAN` dan tulis scope yang benar-benar dikerjakan.
2. **Setiap perubahan besar:** tambahkan catatan singkat pada bagian tahap tersebut, termasuk file utama yang berubah bila relevan.
3. **Saat tahap selesai:** verifikasi kriteria selesai satu per satu.
4. Setelah semua kriteria terpenuhi, ubah status menjadi `SELESAI` dan tulis tanggal/commit penyelesaiannya.
5. Jika sebagian fitur selesai, gunakan status `SEBAGIAN`, jangan mengklaim tahap selesai.
6. Setiap tahap selesai wajib menjalankan minimal:
   - `npm run check`
   - `npm run preview:build`
   - `npm run check -- --pack` jika tahap menyentuh runtime/export.
7. Setelah verifikasi, commit perubahan ke GitHub dengan pesan yang menyebut tahapnya.
8. Roadmap wajib ikut masuk dalam commit tahap tersebut.
9. Jika ada blocker, tulis blocker, dampak, dan rencana pemulihan pada tahap terkait.
10. Jangan menghapus riwayat atau mengubah status lama tanpa catatan.
11. Jangan menandai fitur sebagai selesai hanya karena UI placeholder sudah dibuat; fitur harus benar-benar dapat digunakan atau batasannya harus ditulis.
12. Setiap rilis atau milestone besar harus memperbarui bagian **Status Saat Ini** di atas roadmap.

Format catatan tahap:

```text
Tanggal: YYYY-MM-DD
Commit: <short-sha>
Selesai: <ringkasan>
Verifikasi: <check/build/pack/manual>
Batasan tersisa: <jika ada>
```

---

## Urutan Prioritas

Jika waktu atau resource terbatas, urutan prioritasnya:

1. Editor identity dan mobile workspace.
2. Project JSON dan autosave.
3. Sprite sheet dan timeline keyframe.
4. Background procedural dan scene builder.
5. AI code assistant yang aman.
6. Android import pipeline.
7. Audio.
8. Video layer.
9. Export MP4.
10. Performance, testing, dan release.

Jangan melompat ke AI generation, marketplace, atau fitur online sebelum fondasi project, timeline, import, dan export stabil.
