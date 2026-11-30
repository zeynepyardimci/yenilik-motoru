# Yenilik Motoru – Software Engineering Innovation Engine

![Ruby CI](https://github.com/zeynepyardimci/yenilik-motoru/actions/workflows/ruby-ci.yml/badge.svg?branch=main)

**Yenilik Motoru**, yazılım mühendisliği ve teknik sistem tasarımında karşılaşılan karmaşık mühendislik çelişkilerini sistematik olarak çözmek üzere tasarlanmış, **Ruby 3.4** tabanlı bir komut satırı (CLI) akıl yürütme ve karar destek motorudur.

Uygulama, Sovyet mucit Genrikh Altshuller tarafından geliştirilen **TRIZ (Teoriya Resheniya Izobretatelskikh Zadach)** metodolojisinin 39×39 Çelişki Matrisi ve 40 Yenilik Prensibi'ni, modern **System 1 Decision API** (TypeSafe Jev ve OpenRouter) olasılık dağılımlarıyla birleştirir. Kullanıcı ile yapay zekâ modelinin bağımsız kararlarını karşılaştırarak olasılık temelli bir puanlama ve karne sunar.

---

## İçindekiler

1. [Projenin Amacı ve Çözdüğü Problem](#projenin-amacı-ve-çözdüğü-problem)
2. [Çalışma Mantığı ve Karar Akışı](#çalışma-mantığı-ve-karar-akışı)
3. [Sistem Mimarisi ve Bileşenler](#sistem-mimarisi-ve-bileşenler)
4. [Kullanılan Teknolojiler ve Ruby Sürümü](#kullanılan-teknolojiler-ve-ruby-sürümü)
5. [Kurulum](#kurulum)
6. [API Yapılandırması ve Ortam Değişkenleri](#api-yapılandırması-ve-ortam-değişkenleri)
7. [Uygulamanın Çalıştırılması](#uygulamanın-çalıştırılması)
8. [Örnek CLI Kullanım Akışı](#örnek-cli-kullanım-akışı)
9. [Puanlama Sistemi ve Olasılık Sıralaması](#puanlama-sistemi-ve-olasılık-sıralaması)
10. [TRIZ Veri Seti ve Matris Güvenilirliği](#triz-veri-seti-ve-matris-güvenilirliği)
11. [Fortune 500 ve TypeSafe Araştırması](#fortune-500-ve-typesafe-araştırması)
12. [System 1 ve System 2 Karşılaştırması](#system-1-ve-system-2-karşılaştırması)
13. [Testlerin Çalıştırılması](#testlerin-çalıştırılması)
14. [Bilinen Sınırlamalar ve Gelecek Geliştirmeler](#bilinen-sınırlamalar-ve-gelecek-geliştirmeler)

---

## Projenin Amacı ve Çözdüğü Problem

Yazılım ve sistem mimarisinde en sık karşılaşılan engellerden biri "ödünleşmelerdir" (trade-offs):
- Bir sistemin **hızını / yanıt süresini** artırmak isterken **bellek tüketimini** veya **sistem karmaşıklığını** artırırız.
- Sistemin **güvenilirliğini** veya **hata toleransını** artırmak isterken **maliyet** veya **gecikme** ödünü veririz.

Geleneksel yaklaşımlar genellikle iki uç arasında vasat bir uzlaşma (compromise) bulmaya çalışır. Oysa **TRIZ felsefesi**, gerçek bir yeniliğin ödün vermeden çelişkiyi ortadan kaldırmakla mümkün olduğunu savunur.

**Yenilik Motoru:**
1. Mühendisin niyetini ve karşılaştığı çelişkiyi standart TRIZ parametrelerine dönüştürür.
2. Klasik TRIZ Çelişki Matrisi üzerinden tarihsel patent verilerinden süzülmüş yaratıcı çözüm prensiplerini belirler.
3. Bu prensipleri modern yazılım mühendisliği desenlerine (Caching, Microservices, Asynchronous Processing, Sharding vb.) eşler.
4. Aynı anda System 1 Decision API modelinden bağımsız bir olasılık dağılımı alarak mühendisin kararını sektörün istatistiksel sezgisiyle yarıştırır ve puanlar.

---

## Çalışma Mantığı ve Karar Akışı

Uygulama 4 temel adımdan oluşan etkileşimli bir döngü yürütür:

```
[ ADIM 1: Problem Girişi ]
           │
           ▼
[ ADIM 2: İyileştirilen Parametre ] ──── Model Arka Planda Karar Alır
           │                              (Kullanıcıya gösterilmez)
           ▼
[ ADIM 3: Kötüleşen Parametre ]     ──── Model Arka Planda Karar Alır
           │                              (Kullanıcıya gösterilmez)
           ▼
[ ADIM 4: Matris Çözümü & Prensip ]  ──── Model Arka Planda Karar Alır
           │
           ▼
[ KARNE & SCOREBOARD ] ──────────────── Kullanıcı Kararı ile Model Dağılımı Karşılaştırılır
                                          (Standard Competition Ranking + Seviye/Rozet)
```

### Bağımsız Karar Alma İlkesi
Kullanıcının kararını tarafsız tutmak adına:
- Her aşamada yapay zekâ modeline istek arka planda gönderilir ve modelin olasılık dağılımı alınır.
- Kullanıcıya modelin seçimi veya olasılık yüzdeleri **kesinlikle gösterilmez**.
- Kullanıcı kendi mühendislik yargısıyla 4 seçenekten birini seçer.
- Kullanıcı seçimini tamamladıktan sonra modelin tahmini, olasılık dağılımı, güven skoru ve kullanıcının derecesi şeffaf bir tabloyla sunulur.

---

## Sistem Mimarisi ve Bileşenler

Proje katmanlı, bağımlılığı minimumda tutan ve "Fail-Closed" (hata durumunda güvenli kapanma) ilkesini benimseyen bir mimariye sahiptir:

```
speedOn/
├── lib/
│   ├── application.rb               # 4 adımlı CLI akış orkestrasyonu
│   ├── cli/
│   │   ├── terminal.rb              # ANSI renklendirme, NO_COLOR desteği, güvenli girdi
│   │   └── scoreboard.rb            # Terminal puan kartı, rozet ve oturum geçmişi
│   ├── decision/
│   │   ├── decision_client.rb       # Sağlayıcı bağımsız API istemci fabrikası
│   │   ├── typesafe_client.rb       # TypeSafe Jev System 1 HTTP istemcisi
│   │   ├── openrouter_client.rb     # OpenRouter Decisions HTTP istemcisi
│   │   ├── decision_outcome.rb      # 5 durumlu karar sonuç nesnesi
│   │   ├── response_normalizer.rb   # JSON şema dönüştürücü ve güven hesaplayıcı
│   │   └── probability_validator.rb # Olasılık toplamı ve aralık doğrulayıcısı
│   ├── scoring/
│   │   └── score_calculator.rb      # Standard Competition Ranking (1e-6) ve normalizasyon
│   ├── triz/
│   │   ├── cell_status.rb           # Matris hücre durumları enum (verified, unverified...)
│   │   ├── parameter.rb             # 39 parametre veri modeli
│   │   ├── contradiction_matrix.rb  # 39x39 matris sorgulama motoru
│   │   └── solution_mapper.rb       # Prensip ve yazılım çözümleri eşleştiricisi
│   └── data/
│       ├── triz_parameters.json     # 39 parametre veri seti
│       ├── triz_principles.json     # 40 yenilik prensibi veri seti
│       ├── triz_matrix.json         # 1521 hücreli çelişki matrisi
│       ├── engineering_problems.json# Örnek problem şablonları
│       └── software_solutions.json  # Yazılım mimarisi desenleri ve vaka eşleştirmeleri
├── test/                            # Minitest birim test paketi (Ağsız/Fake HTTP)
├── yenilik.rb                       # Uygulama çalıştırma giriş noktası
├── development-plan.md              # Onaylı mimari ve geliştirme planı
├── AGENTS.md                        # Yapay zekâ ve geliştirici çalışma kuralları
├── CLAUDE.md                        # Geliştirici kuralları referansı
├── .env.example                     # Örnek ortam değişkenleri şablonu
└── README.md                        # Proje dokümantasyonu
```

---

## Kullanılan Teknolojiler ve Ruby Sürümü

- **Programlama Dili:** Ruby 3.4.x (Gereksinim: `>= 3.4.0`)
- **Dış Bağımlılıklar (Gems):** **0** (Sıfır harici gem). Proje tamamen Ruby standart kütüphaneleriyle (`net/http`, `json`, `uri`, `minitest`) inşa edilmiştir. `Gemfile` veya `bundle install` gerekmez.
- **Tasarım Kısıtları:**
  - `monkey patching` ve `method_missing` kesinlikle yasaktır.
  - `frozen_string_literal: true` tüm dosyalarda zorunludur.
  - Hassas veriler `.inspect` metotlarında filtrelenir.

---

## Kurulum

1. **Ruby 3.4'ün yüklü olduğunu doğrulayın:**
   ```bash
   ruby -v
   # Beklenen çıktı: ruby 3.4.x ...
   ```
2. **Depoyu klonlayın veya proje dizinine geçin:**
   ```bash
   cd yenilik-motoru
   ```
3. Projede hiçbir harici gem kullanılmadığından herhangi bir paket yükleme adımı (`bundle install`) bulunmamaktadır.

---

## API Yapılandırması ve Ortam Değişkenleri

API anahtarları yalnızca ortam değişkenlerinden okunur; kaynak kodda veya depoda asla saklanmaz.

Üç farklı karar sağlayıcısı desteklenmektedir:

| Değişken | Açıklama | Varsayılan Değer | Örnek Değer |
| :--- | :--- | :--- | :--- |
| `DECISION_PROVIDER` | Kullanılacak karar sağlayıcısı (`typesafe`, `openrouter` veya `gemini`) | `typesafe` | `gemini` |
| `JEV_API_KEY` | TypeSafe Jev API anahtarı | *(Zorunlu - typesafe için)* | `jev_live_...` |
| `JEV_MODEL` | TypeSafe model adı | `jev-latest` | `jev-latest` |
| `OPENROUTER_API_KEY`| OpenRouter API anahtarı | *(Zorunlu - openrouter için)*| `sk-or-v1-...` |
| `OPENROUTER_MODEL`  | OpenRouter model adı | `~typesafe/jev-latest` | `typesafe/jev-1.14` |
| `GEMINI_API_KEY`    | Google Gemini API anahtarı | *(Zorunlu - gemini için)* | `AIzaSy...` |
| `GEMINI_MODEL`      | Gemini model adı | `gemini-decision-1` | `gemini-decision-1` |
| `DECISION_TIMEOUT`  | HTTP istek zaman aşımı (saniye) | `10` | `10` |
| `NO_COLOR`          | Renkli ANSI çıktılarını kapatma | *(Tanımsız)* | `1` |

### 1. Varsayılan Sağlayıcı: TypeSafe Jev

```bash
# Linux / macOS
export DECISION_PROVIDER=typesafe
export JEV_API_KEY="your-typesafe-api-key"
export JEV_MODEL="jev-latest"
export DECISION_TIMEOUT=10

# Windows PowerShell
$env:DECISION_PROVIDER="typesafe"
$env:JEV_API_KEY="your-typesafe-api-key"
$env:JEV_MODEL="jev-latest"
$env:DECISION_TIMEOUT="10"
```

### 2. Alternatif Sağlayıcı: OpenRouter Decisions API

```bash
# Linux / macOS
export DECISION_PROVIDER=openrouter
export OPENROUTER_API_KEY="your-openrouter-api-key"
export OPENROUTER_MODEL="~typesafe/jev-latest"
export DECISION_TIMEOUT=10

# Windows PowerShell
$env:DECISION_PROVIDER="openrouter"
$env:OPENROUTER_API_KEY="your-openrouter-api-key"
$env:OPENROUTER_MODEL="~typesafe/jev-latest"
$env:DECISION_TIMEOUT="10"
```

### 3. Ücretsiz Sağlayıcı: Google Gemini Decisions API

Google Gemini Decisions API, **kredi kartı gerektirmeksizin** Google AI Studio üzerinden ücretsiz API anahtarıyla kullanılabilir. Türkiye'den erişim desteklenmektedir.

**API Anahtarı Alma:** [aistudio.google.com](https://aistudio.google.com) → *Get API key* → *Create API key*

```bash
# Linux / macOS
export DECISION_PROVIDER=gemini
export GEMINI_API_KEY="your-gemini-api-key"
export GEMINI_MODEL="gemini-decision-1"
export DECISION_TIMEOUT=10

# Windows PowerShell
$env:DECISION_PROVIDER="gemini"
$env:GEMINI_API_KEY="your-gemini-api-key"
$env:GEMINI_MODEL="gemini-decision-1"
$env:DECISION_TIMEOUT="10"
```

**Ücretsiz Katman Limitleri:** 200 istek/dakika · 10.000 istek/gün · Sıfır çıktı tokeni (Decision API metin üretmez)

> **Veri Gizliliği:** Ücretsiz katmanda gönderilen promptlar Google tarafından model geliştirme amacıyla kullanılabilir. Üretim ortamında ya da hassas veriyle çalışırken ücretli katmana geçmeyi değerlendirin.

> **Güvenlik Notu:** Canlı ortam değişkenlerini `.env.example` dosyasından kopyalayarak oluşturacağınız `.env` dosyasında tutabilirsiniz. `.gitignore` dosyası `.env` dosyalarını Git takibinden otomatik olarak dışlar.

---

## Uygulamanın Çalıştırılması

Uygulamayı başlatmak için proje kök dizininde:

```bash
ruby yenilik.rb
```

komutunu çalıştırmanız yeterlidir.

---

## Örnek CLI Kullanım Akışı

Aşağıda tipik bir terminal oturumunun akışı gösterilmektedir:

```text
================================================================================
⚡ YENİLİK MOTORU – Software Engineering Innovation Engine
   TRIZ Çelişki Matrisi & System 1 Karar Destek Sistemi
================================================================================
Karar Sağlayıcı: typesafe (Model: jev-latest)

[ADIM 1] Problem / Niyet Tanımı
--------------------------------------------------------------------------------
Çözmek istediğiniz mühendislik problemini veya sistem iyileştirme hedefinizi yazın:
> Veritabanı sorgu yanıt sürelerini düşürmek istiyoruz ancak RAM tüketimi aşırı artıyor.

Analiz ediliyor... Problem bağlamı kaydedildi.

[ADIM 2] İyileştirilmek İstenen Parametre (Improving Parameter)
--------------------------------------------------------------------------------
Problem hedefiniz doğrultusunda İYİLEŞTİRMEK istediğiniz parametreyi seçin:

  1) Hız / Yanıt Süresi (Parametre 9)
  2) Üretkenlik / İş Çıktısı (Parametre 39)
  3) Güvenilirlik (Parametre 27)
  4) Kolay Kullanım (Parametre 33)
  5) Diğer (Parametre listesinde yok)
  6) Hiçbiri (Uygun seçenek bulunmuyor)

Seçiminiz [1-6]: 1

[ADIM 3] Kötüleşen / Ödün Verilen Parametre (Worsening Parameter)
--------------------------------------------------------------------------------
Hız parametresi artırıldığında KÖTÜLEŞEN (ödün verilen) parametreyi seçin:

  1) Hareketsiz Cismin Ağırlığı / Bellek Tüketimi (Parametre 2)
  2) Sistemin Karmaşıklığı (Parametre 36)
  3) Enerji / Kaynak Tüketimi (Parametre 19)
  4) Üretim Kolaylığı (Parametre 32)
  5) Diğer (Parametre listesinde yok)
  6) Hiçbiri (Uygun seçenek bulunmuyor)

Seçiminiz [1-6]: 1

[ADIM 4] TRIZ Çözüm Matrisi ve Prensip Seçimi
--------------------------------------------------------------------------------
TRIZ Çelişkisi: #9 (Hız) x #2 (Bellek/Ağırlık)
Hücre Durumu: Doğrulanmış (Verified)
TRIZ Matrisi Önerileri: [Prensip 28, Prensip 2, Prensip 35, Prensip 13]

Hangi yenilik prensibini ve yazılım mimarisi desenini uygulamak istersiniz?

  1) Prensip 28: Mekanik Sistemin Değiştirilmesi (Yazılım: Asenkron Kuyruk & Event-Driven)
  2) Prensip 2: Ayırma / Çıkarma (Yazılım: Cache Extraction / Redis Caching)
  3) Prensip 35: Parametre Değişimi (Yazılım: Batching / Veri Sıkıştırma)
  4) Prensip 13: Tersine Çevirme (Yazılım: Push to Pull / Reactive Streams)
  5) Diğer
  6) Hiçbiri

Seçiminiz [1-6]: 2

================================================================================
📊 DEĞERLENDİRME KARNESİ (SCORECARD)
================================================================================
Aşama 1 (İyileştirilen): Kullanıcı: P9 | Model: P9 (Olasılık: %54.2) -> 1. Sıra (0 Ceza)
Aşama 2 (Kötüleşen):     Kullanıcı: P2 | Model: P2 (Olasılık: %48.1) -> 1. Sıra (0 Ceza)
Aşama 3 (Prensip):       Kullanıcı: P2 | Model: P2 (Olasılık: %62.0) -> 1. Sıra (0 Ceza)

Toplam Puan: 100 / 100
Mühendislik Seviyesi: Yenilikçi Mühendis
Kazanılan Rozet:      🏆 TRIZ Master
```

---

## Puanlama Sistemi ve Olasılık Sıralaması

Puanlama sistemi, kullanıcının kararını System 1 yapay zekâ modelinin olasılık dağılımıyla nesnel ve adil şekilde karşılaştırır.

### Standard Competition Ranking (SCR - 1224 Kuralı)
Kullanıcının seçtiği opsiyonun model olasılık dağılımındaki sırası şu formülle hesaplanır:

$$\text{Derece (Rank)} = 1 + \sum_{p \in P} [p > p_{\text{kullanıcı}} + 10^{-6}]$$

### Eşit Olasılık Toleransı ($10^{-6}$)
Kayan noktalı sayı (floating point) yuvarlama sapmalarını engellemek amacıyla **$10^{-6}$ (`1e-6`)** tolerans uygulanır. İki olasılık arasındaki fark $\le 10^{-6}$ ise eşit kabul edilir ve kullanıcı her zaman en avantajlı dereceyi paylaşır. Örneğin:
- Opsiyon A: `0.4000000`
- Opsiyon B: `0.4000005`
- Opsiyon C: `0.2000000`

Bu durumda A ve B seçeneklerinin her ikisi de **1. sırada** yer alır (`Ceza: 0`); C seçeneği ise iki opsiyon 1. sırayı paylaştığı için **3. sırada** yer alır (`Ceza: 5`).

### Ceza Puanı Tablosu
Her aşama için ceza puanı:
- **1. Sıra (Modelin en yüksek gördüğü seçenek):** 0 Ceza
- **2. Sıra:** 2 Ceza
- **3. Sıra:** 5 Ceza
- **4. Sıra ve altı:** 10 Ceza

### Hata Durumlarında Dışlama ve Normalizasyon (Fail-Closed)
- Bir aşamada API hatası (`api_error`), düşük güven skoru (`low_confidence`), modelin `"other"` seçmesi (`other_selected`) veya `"none"` durumu (`none_selected`) oluşursa, model geçerli bir olasılık dağılımı üretemediği için **o aşama puanlama dışı tutulur (`scorable: false`)**.
- Kullanıcıya asla haksız ceza kesilmez.
- 3 aşamadan daha az aşama puanlanabilir durumdaysa toplam puan 3 aşamalı temele (maksimum 30 ceza puanı üzerinden 100 baz puan) oranlanarak normalleştirilir:
  $$\text{Normalleştirilmiş Ceza} = \text{round}\left( \text{Ham Ceza} \times \frac{3}{\text{Geçerli Aşama Sayısı}} \right)$$
- Hiçbir aşama başarılı değilse skor üretilmez (`total_score: nil`, Seviye: "Değerlendirilemedi").

### Başarı Seviyeleri ve Rozetler
- **95 – 100 Puan:** Yenilikçi Mühendis (`🏆 TRIZ Master`)
- **85 – 94 Puan:** Uzman Çözümcü (`🥇 Innovation Explorer`)
- **70 – 84 Puan:** Gelişen Analist (`🥈 Problem Solver`)
- **50 – 69 Puan:** Çırak Mühendis (`🥉 Apprentice`)
- **0 – 49 Puan:** Keşifçi (`🔰 Beginner`)

---

## TRIZ Veri Seti ve Matris Güvenilirliği

Projede kullanılan TRIZ çelişki matrisi ve parametre verileri `lib/data/` altında yapılandırılmış, şeffaf JSON dosyalarında saklanmaktadır:

- **39 Mühendislik Parametresi:** Klasik TRIZ parametreleri (`#1 Hareketli Cismin Ağırlığı` .. `#39 Üretkenlik`).
- **40 Yaratıcı Prensip:** Klasik prensipler ve bunlara karşılık gelen modern yazılım desenleri.
- **1521 Hücreli Çelişki Matrisi ($39 \times 39$):**

### Hücre Güvenilirlik Dağılımı:
| Hücre Durumu | Hücre Sayısı | Yüzde | Açıklama |
| :--- | :--- | :--- | :--- |
| `verified` | 1219 | %80.1 | Çapraz açık kaynak veri setleriyle doğrulanmış, prensip önerisi içeren hücreler. |
| `empty_verified` | 234 | %15.4 | TRIZ literatüründe bilinen bir çelişki prensibi bulunmadığı doğrulanmış boş hücreler. |
| `unverified` | 29 | %1.9 | Farklı kaynaklarda ihtilaflı/çelişkili prensip listesi bulunan hücreler. |
| `not_applicable` | 39 | %2.6 | Matrisin ana diyagonali ($i = j$). Bir parametre kendisiyle çelişemez. |
| **Toplam** | **1521** | **%100** | **39×39 Tam Matris** |

### Şeffaflık ve Veri Güvenilirliği Beyanı:
1. **İhtilaflı 29 Hücre (`unverified`):** Matris veri setinde açık kaynaklar arasında prensip uyuşmazlığı tespit edilen 29 hücre güvenilirlik gereği `unverified` olarak işaretlenmiştir. Yenilik Motoru bu hücreler için **tahmini veya varsayımsal prensip üretmez**, kullanıcıya bu hücrenin henüz doğrulanmadığını şeffafça bildirir.
2. **`book_verified: false`:** Veri seti, Genrikh Altshuller'in birincil fiziksel basılı kitapları üzerinden hücre hücre taranarak değil; saygın açık kaynak CSV veri setleri (`magery-ai/triz-skill` contradiction-matrix.csv) ve dijital TRIZ referansları üzerinden derlenip çapraz kontrolden geçirilmiştir.

---

## Fortune 500 ve TypeSafe Araştırması

TypeSafe ve Jev teknolojisinin kurumsal kullanımına ilişkin iddialar bağımsız araştırma ve kaynak doğrulaması süzgecinden geçirilmiştir:

### 1. TypeSafe'in Kendi Fortune 500 Beyanları
- **Beyan:** TypeSafe, pazarlama materyallerinde ve web sitesinde teknolojilerinin "Fortune 500 şirketleri tarafından kullanıldığını" ifade etmektedir.
- **Değerlendirme:** Bu beyan TypeSafe'in kendi pazarlama açıklamasıdır; kamuya açık, bağımsız olarak denetlenmiş ve doğrulanmış bir Fortune 500 müşteri listesi yayımlanmamıştır.
- **Kaynak:** [TypeSafe Resmî Sitesi](https://typesafe.ai) (Kaynak Türü: Şirket Pazarlama Beyanı).

### 2. Yayımlanan Müşteri Vaka Çalışmaları (Case Studies)
- **Sardine:** Finansal dolandırıcılık önleme (Fraud Detection) ve risk analizi platformu Sardine, hızlı karar alma süreçlerinde Jev modelini değerlendirdiğine dair vaka çalışmasında yer almıştır. Sardine bir Fortune 500 şirketi değil, risk/fraud alanında faaliyet gösteren bir girişimdir (venture-backed startup).
  - **Kaynak:** [TypeSafe Blog & Vaka Çalışmaları](https://typesafe.ai/customers/sardine) (Kaynak Türü: Şirket Vaka Çalışması).
- **MotherDuck:** DuckDB tabanlı sunucusuz analitik platformu MotherDuck, sorgu planlama ve yönlendirme optimizasyonunda System 1 karar modelleri kullanımına ilişkin vaka çalışmasında sunulmuştur. MotherDuck bir Fortune 500 şirketi değil, modern veri analitiği girişimidir.
  - **Kaynak:** [TypeSafe Müşteri Portalı](https://typesafe.ai/customers/motherduck) (Kaynak Türü: Şirket Vaka Çalışması).

### 3. Entegrasyon Ortaklıkları
- **Kognitos:** Üretken otomasyon (Generative Automation) şirketi Kognitos, TypeSafe ile entegrasyon ortaklığı duyurmuştur. Bu ortaklık, iki platform arasındaki teknik entegrasyonu ifade eder; Kognitos'un kendi iç operasyonlarında Jev'i birincil karar motoru olarak kullandığının doğrudan kanıtı olarak sunulamaz.
  - **Kaynak:** [Kognitos Partner Ecosystem](https://www.kognitos.com) (Kaynak Türü: Entegrasyon Ortaklığı Duyurusu).

### 4. Dağıtım Kanalları ve Platform Entegrasyonları
- **Vercel AI Gateway:** TypeSafe modelleri, Vercel AI SDK ve AI Gateway model kataloğunda listelenmektedir. Bu entegrasyon, Vercel altyapısını kullanan geliştiricilerin TypeSafe API'sine kolayca erişmesini sağlayan bir dağıtım/gateway kanalıdır. Vercel'in kendi iç ürünlerinde veya kurumsal karar altyapısında Jev kullandığı anlamına gelmez.
  - **Kaynak:** [Vercel AI Gateway Dokümantasyonu](https://sdk.vercel.ai/providers/ai-sdk-providers) (Kaynak Türü: Dağıtım/Gateway Kataloğu).

---

## System 1 ve System 2 Karşılaştırması

Daniel Kahneman'ın *Thinking, Fast and Slow* eserinde modellediği bilişsel ikilik, modern yapay zekâ mimarilerinde şu şekilde karşılık bulmaktadır:

| Boyut | System 1 (Örn: TypeSafe Jev) | System 2 (Örn: CoT LLM / O1) |
| :--- | :--- | :--- |
| **Bilişsel Süreç** | Hızlı, sezgisel, doğrudan olasılık dağılımı | Yavaş, sıralı, çok adımlı mantıksal akıl yürütme |
| **Çıktı Biçimi** | Belirlenmiş seçenekler üzerinde olasılık vektörü | Serbest metin, düşünce zinciri (Chain of Thought) |
| **Gecikme Hedefi** | Çok düşük gecikme (< 100 - 300 ms) | Yüksek gecikme (birkaç saniyeden dakikalara) |
| **Maliyet / Enerji** | Minimum hesaplama maliyeti | Yüksek token ve çıkarım maliyeti |
| **Kullanım Yeri** | Anlık sınıflandırma, rota seçimi, filtreleme | Karmaşık kod yazımı, ispat, derin stratejik analiz |

### Şeffaflık ve Ölçüm Notları:
1. **Ders Demosu Süresi (~10 saniye):** Eğitim ders demosunda System 2 akıl yürütmesi için geçen yaklaşık 10 saniyelik süre, canlı bir eğitim gösteriminin yaklaşık süresidir; kontrollü, bilimsel bir API benchmark ölçümü olarak yorumlanmamalıdır.
2. **Uygulama İçi `latency_ms`:** Projede raporlanan gecikme süreleri yalnızca istemci katmanının (`DecisionClient`) HTTP isteğinin başlangıcı ve bitişi arasında `Process.clock_gettime(Process::CLOCK_MONOTONIC)` ile hesapladığı gerçek ağ ve yanıt süresidir. Canlı API çağrısı yapılmadığında (mock/stub testlerinde) gerçek ağ gecikmesi ölçülemez.

---

## Testlerin Çalıştırılması

Projede tüm birim ve entegrasyon testleri Ruby'nin yerleşik `minitest` kütüphanesiyle yazılmıştır. Testler hiçbir dış ağ çağrısı yapmaz; tüm HTTP istekleri `FakeHTTP` ve `FakeHTTPResponse` sınıflarıyla yalıtılmıştır.

### Tüm Test Paketini Çalıştırma:

```bash
ruby -Itest -e "Dir.glob('test/test_*.rb').sort.each { |f| require File.join(Dir.pwd, f) }"
```

### Bireysel Testleri Çalıştırma:

```bash
# Skor hesaplayıcı ve tolerans testleri
ruby -Itest test/test_score_calculator.rb

# TRIZ matrisi ve hücre doğrulama testleri
ruby -Itest test/test_contradiction_matrix.rb

# TypeSafe ve OpenRouter istemci testleri
ruby -Itest test/test_typesafe_client.rb
ruby -Itest test/test_openrouter_client.rb

# Gemini istemci testleri
ruby -Itest test/test_gemini_client.rb

# Terminal ve Scoreboard arayüz testleri
ruby -Itest test/test_terminal.rb
ruby -Itest test/test_scoreboard.rb

# Uçtan uca uygulama döngüsü testleri
ruby -Itest test/test_application.rb
```

---

## Bilinen Sınırlamalar ve Gelecek Geliştirmeler

1. **Arayüz:** Mevcut sürüm bir komut satırı (CLI) aracıdır; web tabanlı veya grafiksel kullanıcı arayüzü (GUI) bir sonraki aşamalarda planlanmaktadır.
2. **29 İhtilaflı Matris Hücresi:** 29 `unverified` hücre için Altshuller'in fiziksel basılı kitap kaynakları üzerinden birincil araştırma yapılarak matris tam doğrulanmış statüye kavuşturulabilir.
3. **API Hız Sınırları (Rate Limiting):** Canlı API kullanımında sağlayıcıların hız limitleri ve kotaları göz önünde bulundurulmalıdır; istemci katmanında eksponansiyel geri çekilme (exponential backoff) stratejisi gelecekte genişletilebilir.
