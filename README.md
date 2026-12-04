# AnimForge

AnimForge adalah fondasi editor animasi/video 2D berbasis Godot untuk workflow mobile. Godot menjadi pusat scene, preview, timeline, sprite-sheet, kamera, shader, particle, dan background procedural. Pemrosesan video final akan dihubungkan kemudian melalui adapter native Android/MediaCodec atau FFmpeg.

## Milestone 0.1

- Stage preview procedural: kota malam, gunung, hujan, kamera, dan karakter code-drawn.
- Timeline dengan track camera, hero, background, dan dialog.
- Scrubbing dengan pointer/touch, play/pause, reset, dan keyframe manual.
- Asset panel untuk sprite sheet, scene procedural, particle, teks, kamera, dan audio.
- Inspector sederhana untuk property dan camera zoom.
- AI code assistant lokal/deterministik: membuat draft GDScript berdasarkan perintah, tanpa AI image generation.
- Tombol import/save/export sebagai titik integrasi untuk Android picker, project JSON, dan renderer MP4.

## Prinsip produk

AnimForge bukan game. Kategori Godot Game Dev hanya dipakai sebagai jalur teknis untuk aplikasi Godot. Pengguna dapat menyusun scene manual atau meminta AI menulis kode/config, lalu tetap mengedit hasilnya melalui timeline.

Aset visual milestone ini dibuat dari drawing Godot, shader, particle, dan data UI. Tidak ada generator gambar/video yang dipanggil.

## Menjalankan

Gunakan perintah Game workflow yang disediakan Addon:

```bash
npm run check
npm run preview:build
npm run dev
```
