# ses-ogg (TASLAK — onay bekliyor)
Godot çalışırken yalnız ogg/mp3/wav açar. Kayıtlı spiker/yorumcu klipleri (ortak/ses/kayit, m4a) ve
ses-kayit sayfasıyla yüklenen kayıtlar (webm/opus, m4a) Godot'ta çalınamaz.
Plan: futbol-ligi deposuna `.github/scripts/ses-ogg.js` + `.github/workflows/ses-ogg.yml` eklenir; iş
test veritabanındaki ses adreslerini ve ortak/ses/kayit kliplerini ogg'a çevirir, medya kapısına yükler ve
`test/sahaGorunum/sesOgg/<sha1(kaynak)[0..20]> = {u, k}` eşlemesini yazar. Mevcut kayıtlara dokunmaz; kök için ayrı onay.
Godot tarafı hazır: scripts/ses.gd `calinir()` önce bu eşlemeye bakar.
