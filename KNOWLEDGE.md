# KNOWLEDGE.md
# Yazılım Mühendisliği için Yenilik Algoritması

## 1. Projenin Amacı

Bu proje, yazılım mühendisliği problemlerini System 1 karar modelleri (TypeSafe Jev veya uyumlu Decision API) ve Altshuller'in TRIZ yenilik algoritmasını kullanarak analiz eden, Ruby ile geliştirilmiş bir terminal uygulamasıdır.

Uygulamanın adı:

**Yenilik Motoru – Software Engineering Innovation Engine**

Temel amaç, kullanıcının ifade ettiği bir mühendislik problemini:
1. Yapılandırılmış seçenekler arasından sınıflandırmak,
2. İyileştirilmek istenen mühendislik parametresini belirlemek,
3. Bu iyileştirmenin neden olacağı olumsuz etkiyi belirlemek,
4. TRIZ prensipleri üzerinden çözüm alternatifleri sunmak,
5. İnsan ve karar modelinin seçimlerini olasılık dağılımlarıyla karşılaştırmak,
6. Sonuçları oyunlaştırılmış bir karneye dönüştürmektir.

Bu uygulama bir chatbot değildir. Ana karar mekanizması sabit seçenek kümesi üzerinde çalışan System 1 Decision API'dir.

## 2. Dersin Kavramsal Temeli

### 2.1. System 1 – TypeSafe Jev

System 1 modelleri, uzun metinler üretmek yerine önceden tanımlanmış seçenekler arasından karar verir.

Özellikleri:
- Kapalı seçenek kümesi kullanır.
- Her seçenek için olasılık üretir.
- En güçlü adayı belirler.
- Uygun cevap bulunmadığında none/other sonucu döndürebilir.
- Sınıflandırma, yönlendirme ve hızlı karar işlemlerinde kullanılır.
- Uygulama yazılımının doğrudan kullanabileceği yapılandırılmış sonuçlar döndürür.

Örnek:

Girdi:
"Uygulamamın yanıt süresi çok yüksek."

Seçenekler:
- PERFORMANCE
- MEMORY
- SECURITY
- MAINTAINABILITY
- SCALABILITY
- OTHER

Örnek model çıktısı:
- PERFORMANCE: 0.75
- SCALABILITY: 0.15
- MEMORY: 0.05
- SECURITY: 0.02
- MAINTAINABILITY: 0.02
- OTHER: 0.01

Bu değerler yalnızca örnek gösterimdir. Gerçek uygulamada modelin API yanıtı kullanılmalıdır.

Önemli: Olasılıklar modelden alınmalıdır. Ruby tarafında rastgele olasılık üretmek, sabit seçim yapmak veya model cevabını taklit etmek yasaktır.

### 2.2. System 2 – Generative AI

Generative AI, kullanıcı girdisine karşılık serbest metin ve açıklama üretir.

Bu proje System 2'yi ana karar mekanizması olarak kullanmayacaktır.

System 1 ve System 2 arasındaki temel fark:

- System 1: Belirlenmiş seçenekler arasından karar verir.
- System 2: Açık uçlu içerik ve açıklama üretir.

System 1, sık tekrarlanan ve sınırları belirlenmiş kararlar için kullanılacaktır.

### 2.3. Hız ve Sabır

Dersin temel tartışmalarından biri hız ile sabır arasındaki dengedir.

Hızlandırılması gereken işlemler:
- Tekrarlanan sınıflandırmalar
- Sabit seçenekler arasından seçim
- Otomatik yönlendirme
- Olasılık dağılımı üretme

Sabır ve insan denetimi gerektiren işlemler:
- Problemi doğru tanımlama
- Varsayımları sorgulama
- Modelin önerilerini inceleme
- TRIZ çözümünün uygulanabilirliğini değerlendirme
- Kritik kararları onaylama

Modelin hızlı karar vermesi, insanın kontrolü bırakması anlamına gelmez.

## 3. TRIZ Yenilik Algoritması

### 3.1. TRIZ Nedir?

TRIZ, Genrich Altshuller tarafından geliştirilen sistematik yenilik ve problem çözme yaklaşımıdır.

Temel fikir:

Bir mühendislik problemini iyileştirmek için yapılan müdahale, başka bir mühendislik parametresini olumsuz etkileyebilir.

Örnek:

- İyileştirilmek istenen parametre: Hız.
- Müdahale: Daha fazla işlemci gücü ve donanım kullanmak.
- Ortaya çıkan olumsuz etki: Enerji tüketiminin ve maliyetin artması.

TRIZ, bu tür mühendislik çelişkilerini sistematik olarak çözmeyi amaçlar.

### 3.2. TRIZ Parametreleri ve Matris

Klasik TRIZ yaklaşımında:
- 39 mühendislik parametresi,
- 40 yenilik prensibi,
- 39 × 39 çelişki matrisi bulunur.

Bu projede yazılım mühendisliğine uyarlanmış parametreler kullanılacaktır.

Parametrelerin klasik TRIZ karşılıkları korunmalı, yazılıma özgü açıklamalar ayrıca belirtilmelidir.

Örnek parametreler:
- Speed
- Productivity
- Reliability
- Complexity
- Energy Consumption
- Weight
- Ease of Repair
- Adaptability
- Accuracy
- Automation

Bunlar örneklerdir; tam 39 parametrelik liste ayrıca veri dosyasında tutulmalıdır.

### 3.3. TRIZ Çözüm Akışı

1. Kullanıcının iyileştirmek istediği parametre belirlenir.
2. Kullanıcının yaşadığı problem, 39 parametreden uygun olanıyla eşleştirilir.
3. İyileştirme sırasında bozulan parametre belirlenir.
4. İyileştirilen ve bozulan parametreler çelişki matrisi üzerinde eşleştirilir.
5. İlgili TRIZ yenilik prensipleri elde edilir.
6. Bu prensipler yazılım mühendisliğine uygun somut çözüm önerilerine dönüştürülür.

TRIZ matrisi deterministik olmalıdır. Aynı parametre çifti her zaman aynı prensipleri döndürmelidir.

Eksik veya doğrulanmamış matris hücreleri için uydurma prensip üretilmemelidir.

### 3.4. Yazılım Mühendisliği Örneği

Problem:
Bir web uygulamasının yanıt süresini azaltmak istiyoruz.

İyileştirilecek parametre:
Hız.

Bozulabilecek parametre:
Bellek tüketimi.

Çelişki:
Hız artarken bellek tüketiminin artması.

Olası çözüm prensipleri:
- Önceden eylem / ön işlem
- Dinamik parçalama
- Geri bildirim
- Aracı kullanma

Bunların yazılımsal uygulamaları:
- Önbellekleme
- Lazy Loading
- Adaptive Batching
- Performans izleme ve otomatik ayarlama

Not: Çözüm prensiplerinin klasik TRIZ numaraları, doğrulanmış matris ve prensip listesine göre eşleştirilmelidir.

## 4. Uygulama Akışı

Uygulama dört ana adımdan oluşur.

### Adım 1 – Niyet / Problem Girişi

Kullanıcı yaşadığı yazılım mühendisliği problemini serbest metin olarak girer.

Örnek:
"AI ile çok fazla kod üretiyoruz ve code review süreci darboğaz oluşturuyor."

Bu metin sonraki bütün kararların bağlamı olacaktır.

### Adım 2 – İyileştirilecek Problemin Seçilmesi

Sistem, sabit seçenek kümesinden en az beş aday sunar.

Örnek:
- Performans
- Ölçeklenebilirlik
- Güvenilirlik
- Bakım kolaylığı
- Güvenlik
- Diğer / Hiçbiri

Aynı seçenekler:
- Kullanıcıya gösterilir.
- Decision API'ye gönderilir.

Kullanıcının tercihi ve modelin tercihi birbirinden bağımsız tutulur.

Model sonucu kullanıcıdan gizlenir.

### Adım 3 – Çelişki ve TRIZ Çözümü

İlk olarak kullanıcının seçtiği iyileştirme parametresinin hangi olumsuz etkiyi doğurabileceği sorulur.

Örnek:
- Bellek tüketimi
- Enerji tüketimi
- Maliyet
- Karmaşıklık
- Güvenilirlik
- Diğer / Hiçbiri

Aynı seçenek kümesi Decision API'ye gönderilir.

Ardından TRIZ matrisinden elde edilen prensipler temelinde somut yazılım çözüm adayları sunulur.

Örnek:
- Önbellekleme
- Paralelleştirme
- Asenkron kuyruk
- Lazy Loading
- Kademeli doğrulama
- Modülerleştirme
- Diğer / Hiçbiri

Kullanıcı ve model çözüm aşamasında da bağımsız seçim yapar.

### Adım 4 – Karne ve Oyunlaştırma

Bütün seçimler karşılaştırılır.

Karne şu bilgileri içermelidir:
- Kullanıcının seçimi
- Modelin en yüksek olasılıklı seçimi
- Bütün adayların olasılık dağılımı
- İkinci en güçlü aday
- Kullanıcının model sıralamasındaki konumu
- Ceza puanı
- API yanıt süresi
- Toplam puan
- Seviye ve rozet

Modelin cevabı bütün seçimler tamamlanmadan kullanıcıya gösterilmemelidir.

## 5. Puanlama Mantığı

Önerilen puanlama:

Her karar aşaması için başlangıç cezası 0'dır.

Modelin olasılık dağılımına göre kullanıcının seçiminin sırası bulunur.

Örnek:
- Modelin birinci tercihi: 80%
- İkinci tercihi: 15%
- Üçüncü tercihi: 5%

Kullanıcı ikinci tercihi seçerse 2 ceza puanı alır.

Kullanıcı üçüncü tercihi seçerse 5 ceza puanı alır.

Genel kural:
- Birinci tercih: 0 ceza
- İkinci tercih: 2 ceza
- Üçüncü tercih: 5 ceza
- Dördüncü ve sonrası: 10 ceza
- OTHER / NONE: Ayrı değerlendirme

Üç aşama toplamında maksimum 30 ceza puanı olacak şekilde sistem kurulabilir.

Toplam puan:

100 - toplam ceza

Model NONE seçtiğinde veya geçerli bir olasılık dağılımı üretmediğinde kullanıcı seçimi yanlış kabul edilmemelidir. Bu durum inceleme gerektirir.

Puanlama mantığı ayrı bir sınıf içinde test edilmelidir.

## 6. API Mimarisi

Uygulama gerçek bir Decision API kullanmalıdır.

Tercih sırası:
1. TypeSafe Jev API
2. OpenRouter üzerinden Jev
3. Uygun ve doğrulanmış bir alternatif Decision API

API entegrasyonundan önce güncel resmî dokümantasyon incelenmelidir.

Önemli:
- API endpoint'i tahmin edilmemeli.
- İstek ve yanıt şeması dokümantasyondan doğrulanmalı.
- Modelin olasılıkları gerçek API yanıtından alınmalı.
- Model yanıtı doğrulanmadan kullanılmamalı.
- API başarısız olursa sahte başarı gösterilmemeli.

API anahtarları ENV üzerinden okunmalıdır.

Örnek ortam değişkenleri:

DECISION_PROVIDER=openrouter
OPENROUTER_API_KEY=...
OPENROUTER_MODEL=...
DECISION_TIMEOUT=10

Gerçek model kimliği ve endpoint güncel dokümantasyondan alınmalıdır.

Ruby tarafında kullanılacak standart kütüphaneler:
- net/http
- uri
- json
- minitest

Harici Ruby gem bağımlılığı eklenmemelidir.

## 7. Teknoloji ve Ruby Kuralları

Ruby sürümü:
3.4

`.ruby-version`:
3.4

Kullanılacak temel araçlar:
- Ruby
- Net::HTTP
- URI
- JSON
- Minitest

Kodlama kuralları:
- `ENV.fetch` ile ortam değişkenlerini oku.
- `Hash#fetch` ve `dig` kullan.
- Gerektiğinde safe navigation (`&.`) kullan.
- Symbol ve String anahtar ayrımına dikkat et.
- Enumerable metotlarını etkin kullan.
- `sort_by`, `max_by`, `select`, `map` ve bloklardan yararlan.
- Monkey patch kullanma.
- `method_missing` kullanma.
- Gereksiz soyutlama yapma.
- Küçük ve test edilebilir sınıflar oluştur.
- Hata yönetimini açık ve kontrollü yap.

## 8. Önerilen Proje Mimarisi

yenilik-motoru/
│
├── .ruby-version
├── .gitignore
├── README.md
├── AGENTS.md
├── CLAUDE.md
├── KNOWLEDGE.md
├── yenilik.rb
│
├── lib/
│   ├── application.rb
│   ├── cli/
│   │   ├── terminal.rb
│   │   └── scoreboard.rb
│   │
│   ├── decision/
│   │   ├── decision_client.rb
│   │   ├── openrouter_client.rb
│   │   └── probability_validator.rb
│   │
│   ├── triz/
│   │   ├── parameter.rb
│   │   ├── contradiction_matrix.rb
│   │   └── solution_mapper.rb
│   │
│   ├── scoring/
│   │   └── score_calculator.rb
│   │
│   └── data/
│       ├── engineering_problems.json
│       ├── triz_parameters.json
│       ├── triz_matrix.json
│       └── software_solutions.json
│
└── test/
    ├── test_score_calculator.rb
    ├── test_contradiction_matrix.rb
    ├── test_probability_validator.rb
    └── test_decision_client.rb

Mimari gerektiğinde sadeleştirilebilir ancak sorumluluklar birbirinden ayrılmalıdır.

## 9. API Güvenliği ve Fail-Closed

Aşağıdaki durumlarda sistem otomatik karar vermemelidir:
- API erişilemiyor.
- API zaman aşımına uğruyor.
- JSON bozuk.
- Olasılıklar geçersiz.
- Seçenek kimlikleri beklenen listeyle uyuşmuyor.
- Model OTHER / NONE döndürüyor.
- Güven eşiğinin altında kalıyor.

Bu durumda:
- Kullanıcıya hata veya inceleme mesajı göster.
- Rastgele seçim yapma.
- Sahte olasılık üretme.
- Önceki turun model cevabını yeni turda kullanma.
- Kullanıcıyı gerektiğinde manuel değerlendirmeye yönlendir.

## 10. Performans Ölçümü

Her Decision API çağrısında gerçek geçen süre milisaniye cinsinden ölçülmelidir.

Ölçüm:
- HTTP isteğinin gönderilmesinden
- Yanıtın alınması ve işlenmesine kadar

`Process.clock_gettime(Process::CLOCK_MONOTONIC)` kullanılmalıdır.

Karne üzerinde:
- Problem kararı süresi
- Çelişki kararı süresi
- Çözüm kararı süresi
- Toplam API süresi

gösterilmelidir.

Ders notlarında canlı demoda yaklaşık 250 ms Jev ve 10 saniye generative Claude karşılaştırması yapılmıştır. Bu değerler uygulamanın ölçüm sonucu gibi gösterilmemelidir. Yalnızca ders demosu referansı olarak belirtilmelidir.

## 11. Test ve Kalite

Minitest zorunludur.

Testler:
- Karne puanlama mantığını kontrol etmeli.
- TRIZ matrisinin deterministik olduğunu doğrulamalı.
- Geçersiz parametreleri yakalamalı.
- Geçersiz olasılık dağılımlarını reddetmeli.
- API yanıtı için fake/stub HTTP yanıtı kullanmalı.
- İnternet bağlantısı olmadan çalışabilmeli.

Gerçek API testi ayrı bir manuel entegrasyon testi olabilir.

## 12. README Gereksinimleri

README.md şunları içermelidir:
1. Projenin amacı
2. System 1 ve System 2 farkı
3. Jev kullanım senaryosu
4. Fortune 500 araştırması ve kaynakları
5. TRIZ yönteminin açıklaması
6. Sistem mimarisi
7. Kurulum
8. API anahtarı ayarlama
9. Çalıştırma komutları
10. Test komutları
11. Örnek terminal çıktısı
12. Performans ölçümü
13. Fail-closed yaklaşımı
14. Bilinen sınırlamalar

Kaynak gösterilmeden şirket, müşteri, performans veya maliyet iddiası yazılmamalıdır.

## 13. Teslimat Kriterleri

85 puanlık gereksinimler:
- `ruby yenilik.rb` çalışmalı.
- Dört adım tamamlanmalı.
- Gerçek Decision API entegre edilmeli.
- Üç aşamada kullanıcı ve model karşılaştırılmalı.
- Olasılık tabanlı karne bulunmalı.
- README kaynakçalı olmalı.
- Minitest yeşil olmalı.
- AGENTS.md ve .ruby-version bulunmalı.

100 puanlık gereksinimler:
- API gecikmesi milisaniye olarak gösterilmeli.
- System 2 ile ölçüm karşılaştırması yapılmalı.
- OTHER / NONE fail-closed çalışmalı.
- Birden fazla tur desteklenmeli.
- Renkli ve okunabilir terminal karne bulunmalı.

## 14. Mühendislik İlkesi

Bu proje bir chatbot değildir.

Decision API karar verir.
TRIZ çözüm prensiplerini sistematikleştirir.
Ruby uygulaması iş akışını yönetir.
İnsan, önerileri değerlendirir ve nihai sorumluluğu üstlenir.

Temel yaklaşım:

**Hızlı karar, sistematik yenilik, kontrollü uygulama ve insan sorumluluğu.**