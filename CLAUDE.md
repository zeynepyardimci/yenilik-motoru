# CLAUDE.md

Bu proje için bağlayıcı geliştirme kuralları, mimari standartlar, güvenlik ilkeleri ve test prosedürleri tek bir doğruluk kaynağı (Single Source of Truth) olarak **`AGENTS.md`** dosyasında tanımlanmıştır.

Lütfen herhangi bir geliştirme veya inceleme yapmadan önce [AGENTS.md](./AGENTS.md) dosyasını okuyun ve belirtilen kurallara tam olarak uyun:

- **Ruby Sürümü:** `>= 3.4.0`
- **Bağımlılıklar:** Sıfır harici gem (pure standard library).
- **Yasaklılar:** `monkey patching`, `method_missing`.
- **Test:** `Minitest` ile ağsız (offline fake/stub) testler.
- **Güvenlik:** API anahtarları yalnızca `ENV` üzerinden, fail-closed yaklaşımı.
- **TRIZ Doğrulaması:** 1521 hücrenin veri bütünlüğü ve 29 ihtilaflı hücrenin fail-closed yönetimi.
- **İş Akışı:** Faz bazlı onay mekanizması; açık onay olmadan sonraki faza geçilmez.
