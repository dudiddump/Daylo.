class QuestGuide {
  final List<String> steps;
  final List<String> places;
  final int minimumPeople;
  const QuestGuide(this.steps, this.places, {this.minimumPeople = 1});
}

const questGuides = <String, QuestGuide>{
  'nature_05': QuestGuide(
    [
      'Cek akses, cuaca dan biaya masuk pantai.',
      'Nikmatin pantai di area yang aman.',
      'Capture satu momen favorit.',
    ],
    ['Pantai wisata', 'Public beach'],
  ),
  'nature_06': QuestGuide(
    [
      'Cek cuaca dan waktu sunset.',
      'Pilih spot publik yang aman dan rencana pulang.',
      'Foto golden hour.',
    ],
    ['Pantai', 'Seaside viewpoint'],
  ),
  'nature_07': QuestGuide(
    [
      'Pilih jalur resmi sesuai kemampuan, cek izin dan cuaca.',
      'Siapkan perlengkapan, air dan teman perjalanan.',
      'Capture view dari spot aman tanpa keluar jalur.',
    ],
    ['Jalur hiking resmi', 'Nature reserve'],
    minimumPeople: 2,
  ),
  'nature_08': QuestGuide(
    [
      'Cek akses resmi, cuaca dan kondisi jalur.',
      'Datang bareng teman, tetap di area aman.',
      'Foto air terjun dari titik yang diizinkan.',
    ],
    ['Curug', 'Air terjun wisata'],
    minimumPeople: 2,
  ),
  'travel_04': QuestGuide(
    [
      'Booking campsite resmi dan cek fasilitas.',
      'Siapkan perlengkapan dan rencana darurat.',
      'Capture highlight camping tanpa meninggalkan sampah.',
    ],
    ['Camping ground', 'Campsite'],
    minimumPeople: 2,
  ),
  'travel_05': QuestGuide(
    [
      'Cari operator resmi dan cek biaya serta cuaca.',
      'Pakai perlengkapan keselamatan yang disediakan.',
      'Capture highlight perjalanan dari area aman.',
    ],
    ['Island hopping operator', 'Pelabuhan wisata'],
    minimumPeople: 2,
  ),
  'sports_04': QuestGuide(
    [
      'Pilih operator resmi dan cek kemampuan berenang serta cuaca.',
      'Ikuti instruksi guide dan pakai perlengkapan keselamatan.',
      'Capture momen tanpa menyentuh biota laut.',
    ],
    ['Snorkeling tour operator'],
    minimumPeople: 2,
  ),
  'nature_09': QuestGuide(
    [
      'Cek jam buka dan tiket.',
      'Jalan santai di jalur pengunjung.',
      'Capture tanaman atau sudut favorit tanpa merusaknya.',
    ],
    ['Kebun raya', 'Botanical garden'],
  ),
  'travel_06': QuestGuide(
    [
      'Rencanakan rute, budget dan transport aman.',
      'Berhenti di tempat yang diizinkan, jangan foto sambil berkendara.',
      'Save satu highlight trip.',
    ],
    ['Destinasi wisata', 'Rest area'],
    minimumPeople: 2,
  ),
  'social_04': QuestGuide(
    [
      'Pilih kegiatan atau area pantai yang mengizinkan cleanup.',
      'Pakai sarung tangan, hindari benda tajam dan berbahaya.',
      'Buang sampah di tempat yang sesuai dan capture hasilnya.',
    ],
    ['Pantai wisata', 'Beach cleanup community'],
    minimumPeople: 2,
  ),
  'nature_04': QuestGuide(
    [
      'Pilih rute aman di sekitar kamu.',
      'Jalan santai maksimal 15 menit.',
      'Capture satu detail setelah berhenti di tempat aman.',
    ],
    ['Pedestrian walkway', 'Public park'],
  ),
  'creative_04': QuestGuide(
    [
      'Pilih benda yang bisa kamu lihat.',
      'Sketch selama 10 menit.',
      'Foto hasil sketch kamu.',
    ],
    ['Anywhere you can sit comfortably'],
  ),
  'photo_04': QuestGuide(
    [
      'Cari tiga detail menarik di sekitar.',
      'Foto satu detail, minta izin kalau perlu.',
      'Save momennya.',
    ],
    ['Public garden', 'Safe nearby public space'],
  ),
  'nature_01': QuestGuide(
    [
      'Cari spot outdoor yang aman.',
      'Bawa air dan snack kalau mau.',
      'Nikmatin view dan ambil satu foto.',
    ],
    ['Public park', 'Botanical garden', 'Sunset viewpoint'],
  ),
  'nature_02': QuestGuide(
    [
      'Pilih rute jalan kaki yang aman.',
      'Jalan santai minimal 30 menit sesuai pace kamu.',
      'Capture satu detail sepanjang jalan.',
    ],
    ['Public park', 'Jogging track', 'Pedestrian walkway'],
  ),
  'food_01': QuestGuide(
    [
      'Pilih cafe yang belum pernah kamu kunjungi.',
      'Cek menu sesuai budget.',
      'Cobain satu menu dan capture momennya.',
    ],
    ['Coffee shop', 'Local cafe', 'Bakery cafe'],
  ),
  'food_02': QuestGuide(
    [
      'Pilih food market.',
      'Cobain jajanan lokal yang affordable.',
      'Foto jajanan favoritmu.',
    ],
    ['Street food market', 'Traditional market', 'Food court'],
  ),
  'art_01': QuestGuide(
    [
      'Cek jam buka dan tiket museum.',
      'Explore minimal satu pameran.',
      'Foto area yang diizinkan atau pintu masuk.',
    ],
    ['Museum', 'History museum', 'Cultural center'],
  ),
  'art_02': QuestGuide(
    [
      'Cari gallery dengan pameran yang buka.',
      'Amati tiga karya seni.',
      'Foto area yang diizinkan atau pintu masuk.',
    ],
    ['Art gallery', 'Art space', 'Cultural center'],
  ),
  'sports_01': QuestGuide(
    [
      'Ajak minimal satu teman.',
      'Booking lapangan atau cari ruang gratis yang cocok.',
      'Main sesuai pace kamu dan dokumentasikan sesi.',
    ],
    ['Badminton court', 'Sports center', 'Community sports hall'],
    minimumPeople: 2,
  ),
  'sports_02': QuestGuide(
    [
      'Siapkan sepeda yang aman dan helm.',
      'Pilih rute sepeda yang sesuai.',
      'Foto saat sudah berhenti di tempat aman.',
    ],
    ['Cycling track', 'City park', 'Car free day route'],
  ),
  'wellness_01': QuestGuide(
    [
      'Cari spot yang tenang.',
      'Luangin waktu tanpa HP.',
      'Foto suasana sekitar.',
    ],
    ['Quiet park', 'Public garden', 'Open green space'],
  ),
  'wellness_02': QuestGuide(
    [
      'Cek treatment dan harganya.',
      'Booking sesi kalau perlu.',
      'Dokumentasikan tanpa memfoto orang lain.',
    ],
    ['Spa', 'Wellness center', 'Massage studio'],
  ),
  'creative_01': QuestGuide(
    [
      'Cek jadwal workshop dan biayanya.',
      'Bikin satu karya pottery.',
      'Foto hasil karya kamu.',
    ],
    ['Pottery studio', 'Ceramics workshop', 'Craft studio'],
  ),
  'creative_02': QuestGuide(
    [
      'Bawa kertas dan pensil.',
      'Pilih objek buat sketch.',
      'Gambar minimal 15 menit, lalu foto hasilnya.',
    ],
    ['Public garden', 'Park', 'Art space'],
  ),
  'entertainment_01': QuestGuide(
    [
      'Pilih film dan cek rating usia.',
      'Cek jadwal tayang dan harga tiket.',
      'Foto tiket atau lobi, jangan filmnya.',
    ],
    ['Cinema', 'Independent cinema', 'Film screening venue'],
  ),
  'entertainment_02': QuestGuide(
    [
      'Ajak minimal satu teman.',
      'Cek harga room dan ketersediaannya.',
      'Nyanyi beberapa lagu dan ambil foto yang diizinkan.',
    ],
    ['Karaoke venue', 'Family karaoke', 'Entertainment center'],
    minimumPeople: 2,
  ),
  'shopping_01': QuestGuide(
    [
      'Set batas budget.',
      'Browse thrift shop dan cari satu barang menarik.',
      'Foto kalau diizinkan, ga harus beli.',
    ],
    ['Thrift store', 'Preloved market', 'Vintage shop'],
  ),
  'shopping_02': QuestGuide(
    [
      'Mampir ke area shopping.',
      'Lihat tiga display tanpa harus beli.',
      'Foto satu detail kalau diizinkan.',
    ],
    ['Shopping mall', 'Local shopping street', 'Lifestyle market'],
  ),
  'travel_01': QuestGuide(
    [
      'Pilih area publik atau landmark.',
      'Siapkan rute aman dan budget transport.',
      'Explore dan foto satu penemuan baru.',
    ],
    ['Tourist attraction', 'Historic district', 'City landmark'],
  ),
  'travel_02': QuestGuide(
    [
      'Pilih destinasi sesuai budget.',
      'Atur transport dan penginapan kalau perlu.',
      'Capture foto trip kamu.',
    ],
    ['Weekend destination', 'Nature resort', 'Tourist town'],
  ),
  'learning_01': QuestGuide(
    [
      'Cari library yang buka buat pengunjung.',
      'Baca topik baru minimal 20 menit.',
      'Foto buku atau area yang diizinkan.',
    ],
    ['Public library', 'Reading room', 'Community library'],
  ),
  'learning_02': QuestGuide(
    [
      'Cari workshop sesuai minat.',
      'Cek persyaratan, jadwal dan biaya.',
      'Ikut sesi dan dokumentasikan satu hal yang dipelajari.',
    ],
    ['Community workshop', 'Learning center', 'Creative class'],
  ),
  'social_01': QuestGuide(
    [
      'Hubungi komunitas volunteer dan cek ketersediaan.',
      'Ikut kegiatan yang disetujui, boleh solo.',
      'Dokumentasikan momen yang diizinkan tanpa mengekspos orang lain.',
    ],
    ['Volunteer organization', 'Community center', 'Charity event'],
  ),
  'social_02': QuestGuide(
    [
      'Ajak minimal satu teman.',
      'Pilih game dan tempat yang cocok.',
      'Main satu ronde dan dokumentasikan.',
    ],
    ['Board game cafe', 'Community space', 'Cafe'],
    minimumPeople: 2,
  ),
  'photo_01': QuestGuide(
    [
      'Cari area jalan kaki yang aman.',
      'Foto tiga detail yang menarik.',
      'Pilih foto favorit buat LoreCard.',
    ],
    ['Public park', 'Historic district', 'City landmark'],
  ),
  'photo_02': QuestGuide(
    [
      'Cari photo booth dan cek harga.',
      'Ambil satu set foto.',
      'Save satu foto buat dokumentasi.',
    ],
    ['Photo booth', 'Self photo studio', 'Shopping mall'],
  ),
  'nature_03': QuestGuide(
    [
      'Cari taman publik yang aman.',
      'Ambil sampah biasa pakai pelindung yang sesuai. Hindari benda tajam atau limbah berbahaya.',
      'Buang di tempat yang sesuai dan ambil foto.',
    ],
    ['Public park', 'Community garden', 'Green space'],
  ),
  'food_03': QuestGuide(
    [
      'Cari spot sarapan sesuai budget.',
      'Cobain satu menu baru.',
      'Foto makananmu.',
    ],
    ['Breakfast cafe', 'Local food stall', 'Traditional market'],
  ),
  'art_03': QuestGuide(
    [
      'Cek tanggal pertunjukan dan persyaratannya.',
      'Pilih tiket sesuai budget.',
      'Foto program acara atau lobi yang diizinkan.',
    ],
    ['Theatre', 'Cultural center', 'Performing arts venue'],
  ),
  'sports_03': QuestGuide(
    [
      'Pilih olahraga beginner-friendly.',
      'Cek perlengkapan, harga dan syarat keamanan.',
      'Ikut sesi dan ambil foto setelahnya.',
    ],
    ['Sports center', 'Climbing gym', 'Fitness studio'],
  ),
  'wellness_03': QuestGuide(
    [
      'Cari spot publik yang tenang.',
      'Istirahat atau jalan santai 15 menit.',
      'Capture satu detail yang bikin tenang.',
    ],
    ['Public garden', 'City park', 'Quiet green space'],
  ),
  'creative_03': QuestGuide(
    [
      'Bandingin workshop dan biayanya.',
      'Cek level skill dan perlengkapannya.',
      'Selesaikan satu karya dan foto hasilnya.',
    ],
    ['Art workshop', 'Craft studio', 'Creative learning center'],
  ),
  'entertainment_03': QuestGuide(
    [
      'Cek jadwal, aturan usia, dan harga tiket.',
      'Datang ke show.',
      'Capture momen yang diizinkan tanpa ganggu orang lain.',
    ],
    ['Live music venue', 'Concert hall', 'Community music event'],
  ),
  'shopping_03': QuestGuide(
    [
      'Cari market yang buka buat pengunjung.',
      'Browse produk lokal sesuai budget.',
      'Foto detail yang diizinkan.',
    ],
    ['Artisan market', 'Creative bazaar', 'Local craft market'],
  ),
  'travel_03': QuestGuide(
    [
      'Bandingin tour dan transportnya.',
      'Cek persyaratan, waktu dan keamanan.',
      'Dokumentasikan satu highlight trip.',
    ],
    ['Local tour operator', 'Tourist information center', 'Nature destination'],
  ),
  'learning_03': QuestGuide(
    [
      'Cari public talk gratis atau library.',
      'Luangin minimal 30 menit buat belajar.',
      'Dokumentasikan catatan atau foto yang diizinkan.',
    ],
    ['Public library', 'Community center', 'Public lecture venue'],
  ),
  'social_03': QuestGuide(
    [
      'Cari event komunitas terbuka dan cek syarat peserta.',
      'Kenalan kalau kamu nyaman.',
      'Foto venue atau benda. Minta izin kalau ada orang yang terlihat.',
    ],
    ['Community center', 'Public meetup venue', 'Creative space'],
  ),
  'photo_03': QuestGuide(
    [
      'Bandingin paket dan harga.',
      'Booking sesi yang sesuai.',
      'Pilih satu foto favorit.',
    ],
    ['Photo studio', 'Portrait studio', 'Self photo studio'],
  ),
};
