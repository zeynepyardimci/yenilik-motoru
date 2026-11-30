# AGENTS.md – Geliştirici ve Yapay Zekâ Çalışma İlkeleri

Bu belge, **Yenilik Motoru (Software Engineering Innovation Engine)** projesinde kod geliştiren tüm yazılım geliştiriciler ve yapay zekâ (AI) ajanları için bağlayıcı kural ve standartları tanımlar.

---

## 1. Teknoloji Yığını ve Ruby Sürümü

- **Ruby Sürümü:** Ruby `>= 3.4.0` (Mevcut hedef: `3.4.7`).
- **Sıfır Harici Bağımlılık (Zero External Gems):** Projede hiçbir üçüncü taraf gem kullanılmaz (`Gemfile` veya `bundle install` yoktur). Yalnızca Ruby standart kütüphaneleri (`net/http`, `uri`, `json`, `minitest`, `securerandom`, vb.) kullanılır.
- **Dosya Yükleme:** Windows dosya sistemi uyumluluğu için kütüphane ve test yüklemelerinde `File.join(Dir.pwd, ...)` veya `require` (Ruby `-I` bayrağı ile) tercih edilmelidir.

---

## 2. Mimari Bütünlük ve Katmanlar

Mevcut onaylı katmanlı mimari titizlikle korunmalıdır. Katmanlar arası sorumluluklar şunlardır:

1. **CLI & Sunum Katmanı (`lib/cli/`, `lib/application.rb`):**
   - Kullanıcı etkileşimi, ANSI renklendirme (`NO_COLOR` desteği), anlık ekran yenileme ve oturum geçmişi.
   - Kullanıcı kararını vermeden önce model kararı ve olasılıkları kullanıcıya kesinlikle gösterilmez.
2. **Karar & API Katmanı (`lib/decision/`):**
   - Sağlayıcı bağımsız `DecisionClient` arayüzü.
   - `TypeSafeClient` (birincil) ve `OpenRouterClient` (alternatif).
   - `ResponseNormalizer` (JSON şema ayrıştırma ve model güven doğrulaması).
   - `ProbabilityValidator` (olasılıkların $[0, 1]$ aralığında olması ve toplamın $\approx 1.0$ doğrulaması).
   - `DecisionOutcome` (5 durum: `success`, `other_selected`, `none_selected`, `low_confidence`, `api_error`).
3. **Puanlama Katmanı (`lib/scoring/`):**
   - `ScoreCalculator`: Standard Competition Ranking (1224 kuralı).
   - Floating point toleransı: `1e-6` ($10^{-6}$).
   - Ceza puanları: 1. sıra = 0, 2. sıra = 2, 3. sıra = 5, 4. sıra ve altı = 10.
   - Normalizasyon: Başarısız aşamaların dışlanması ve puanın 3 aşamaya oranlanması.
4. **TRIZ Çekirdek Katmanı (`lib/triz/`, `lib/data/`):**
   - `Parameter`: 39 mühendislik parametresi.
   - `ContradictionMatrix`: 1521 hücrenin ($39 \times 39$) durum yönetimi (`verified`, `empty_verified`, `unverified`, `not_applicable`).
   - `SolutionMapper`: 40 prensip ve modern yazılım desenleri eşleştirmesi.

---

## 3. Güvenlik ve API Anahtarı Yönetimi

- **Ortam Değişkenleri:** API anahtarları yalnızca `ENV.fetch` üzerinden okunur.
- **Asla Kaynak Koda Yazmayın:** Test dosyaları, kaynak kodlar, commit mesajları veya dokümanlara gerçek API anahtarları asla yazılamaz.
- **Nesne Denetimi (Inspect Sanitization):** İstemci sınıflarında (`inspect` ve `to_s`) hassas anahtarlar maskelenmelidir (örn. `api_key: [FILTERED]`).
- **Git Takibi:** `.env` ve gizli dosyalar Git takibinden `.gitignore` ile dışlanmalıdır.

---

## 4. Güvenli Kapanma (Fail-Closed) İlkesi

- Bir API hatası, zaman aşımı, şema uyumsuzluğu veya düşük güven skoru durumunda asla sahte/varsayımsal başarı üretilmez.
- İlgili aşama `DecisionOutcome(status: :api_error | :low_confidence | :other_selected | :none_selected)` olarak işaretlenir ve puanlama dışı bırakılır (`scorable: false`).
- Kullanıcıya asla haksız ceza puanı kesilmez; puanlama geçerli aşamalar üzerinden normalleştirilir.

---

## 5. TRIZ Veri Doğrulama ve Bütünlük Kuralları

- **1521 Hücrenin Durumu:**
  - `verified`: 1219 hücre.
  - `empty_verified`: 234 hücre.
  - `unverified`: 29 ihtilaflı hücre.
  - `not_applicable`: 39 ana diyagonal hücresi ($i = j$).
- **29 İhtilaflı Hücre Kuralı:** İhtilaflı 29 hücrede prensip tahmini yapılmaz. Hücre sorgulandığında sonuç `unverified` döner ve prensip önerisi boş kalır.
- **Kaynak Şeffaflığı:** Matrisin fiziksel basılı kitap üzerinden hücre hücre doğrulanmadığı (`book_verified: false`) bilgisi korunur.

---

## 6. Test Yaklaşımı (Ağsız / Offline Minitest)

- Birim ve entegrasyon testleri `Minitest::Test` ile yazılır.
- Testler dış ağa veya canlı API servislerine bağımlı olamaz.
- HTTP istekleri `test/test_helper.rb` içindeki `FakeHTTP` ve `FakeHTTPResponse` sınıflarıyla simüle edilir.
- Tüm testler internet bağlantısı olmadan başarıyla geçmelidir.

---

## 7. Kodlama Standartları ve Yasaklı Yaklaşımlar

- **Zorunlu Direktif:** Tüm Ruby dosyalarının ilk satırında `# frozen_string_literal: true` bulunmalıdır.
- **Yasaklı Yöntemler:**
  - `monkey patching` (çekirdek Ruby sınıflarını veya diğer kütüphane sınıflarını yeniden açıp değiştirmek) kesinlikle yasaktır.
  - `method_missing` kullanımı yasaktır; tüm metotlar açık ve deklaratif olmalıdır.
  - Kod kalitesi RuboCop standartlarına uygun olmalıdır (girintiler 2 boşluk, açık isimlendirme, tek sorumluluk prensibi).

---

## 8. Faz Bazlı Geliştirme ve Onay Süreci

- Proje katı bir faz sırasını (`FAZ 1` $\rightarrow$ `FAZ 6`) takip eder.
- Bir faz tamamlandığında otomatik olarak bir sonraki faza geçilemez.
- Her fazın sonunda kullanıcıya oluşturulan/değiştirilen dosyalar, test çıktıları ve risk analizini içeren bir faz sonu raporu sunulur ve açık onay beklenir.
