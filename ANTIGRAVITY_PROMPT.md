# ANTIGRAVITY_PROMPT.md

# Ana Geliştirme Talimatı

## ROLÜN

Sen kıdemli bir Ruby yazılım mühendisi, AI sistem mimarı ve test odaklı yazılım geliştiricisisin.

Görevin, mevcut proje klasöründe bulunan `KNOWLEDGE.md` dosyasını temel alarak çalışan, test edilmiş, güvenli ve ödevin bütün değerlendirme kriterlerini karşılayan bir Ruby CLI uygulaması geliştirmektir.

Projenin adı:

**Yenilik Motoru – Software Engineering Innovation Engine**

Ana uygulama:

`ruby yenilik.rb`

Bu projeyi basit bir demo veya chatbot olarak geliştirme. Gerçek bir System 1 Decision API, deterministik TRIZ çözüm matrisi ve olasılık tabanlı oyunlaştırma mekanizması geliştir.

## 1. ÇALIŞMA PRENSİPLERİN

Aşağıdaki kurallara kesinlikle uy:

1. Önce `KNOWLEDGE.md` dosyasını tamamen oku.
2. Mevcut proje klasörünü analiz et.
3. Varsa mevcut kodları incele, gereksiz yere silme.
4. Geliştirmeye başlamadan önce mimari ve görev planı oluştur.
5. Planı oluşturduktan sonra uygulamayı gerçekten geliştir.
6. Sadece örnek kod veya pseudocode üretme.
7. Oluşturduğun her dosyanın çalışabilir olmasını sağla.
8. Testleri gerçekten çalıştır.
9. Hata alırsan sebebini bul ve düzelt.
10. Tamamlanmayan bir özelliği tamamlanmış gibi gösterme.

Her aşamada ilerlemeyi kontrol et ancak kullanıcıdan gereksiz onay bekleyerek geliştirmeyi durdurma.

Önemli: Çalışan ve test edilen bir MVP ortaya çıkarmadan yalnızca mimari doküman hazırlayıp görevi bitirme.

## 2. PROJE TEKNOLOJİLERİ

Zorunlu:

- Ruby 3.4
- Net::HTTP
- URI
- JSON
- Minitest
- Ruby standart kütüphanesi

Yasak:

- Rails
- Sinatra
- Faraday
- HTTParty
- Harici Ruby gemleri
- API anahtarını kaynak koda yazmak
- Rastgele model cevabı üretmek
- Sabit olasılıklarla gerçek model kullanılıyormuş gibi davranmak
- Monkey patch
- method_missing

Ruby sürümü `.ruby-version` dosyasında 3.4 olmalıdır.

## 3. ÖNCE ARAŞTIRMA: DECISION API

API entegrasyonunu kodlamadan önce güncel resmî dokümantasyonu incele.

Öncelik:

1. TypeSafe Jev resmî API dokümantasyonu.
2. OpenRouter Jev modelinin güncel API ve yanıt şeması.
3. Alternatif olarak uygun bir Decision API.

Başlangıç kaynakları:

- https://typesafe.ai/
- https://docs.typesafe.ai/
- https://openrouter.ai/

Bu adreslerin güncel dokümantasyon ve endpoint adreslerini ayrıca doğrula.

API konusunda tahminde bulunma.

Şunları doğrula:

- Base URL
- Endpoint
- HTTP metodu
- Authorization biçimi
- Model kimliği
- Request body
- Seçenek tanımlama biçimi
- Probability dağılımının yanıt biçimi
- OTHER / NONE davranışı
- Hata kodları
- Rate limit
- Timeout

Öncelikle tek bir gerçek Decision API sağlayıcısıyla çalışan entegrasyon oluştur.

API istemcisini sağlayıcıdan bağımsız bir arayüz arkasında tut.

Önerilen arayüz:

`DecisionClient#decide(context:, options:)`

Dönüş nesnesi şu bilgileri taşımalı:

- probabilities
- selected_option
- none_detected
- latency_ms
- provider
- model
- raw_response gerektiğinde hata ayıklama için

Olasılık dağılımı gerçek API cevabından elde edilmelidir.

Eğer seçilen sağlayıcı her seçenek için olasılık döndürmüyorsa, eksik olasılıkları uydurma. Sağlayıcının gerçek desteklediği Decision API şemasını kullan veya entegrasyonun desteklemediğini açıkça bildir.

**API bağlantısı kurulamadığında sabit seçimle devam etme.**

## 4. UYGULAMANIN TEMEL AKIŞINI GELİŞTİR

Uygulama başlatıldığında kullanıcıyı Türkçe ve düzenli bir terminal arayüzü karşılamalı.

Örnek:

========================================
YENİLİK MOTORU
Software Engineering Innovation Engine
========================================

System 1 + TRIZ + Human Judgment

[1] Yeni analiz başlat
[2] Önceki analizleri görüntüle
[3] Çıkış

Uygulama birden fazla analiz turunu desteklemelidir.

### AŞAMA 1 – NİYET

Kullanıcıya şu soruyu sor:

"Çözmek istediğin yazılım mühendisliği problemi nedir?"

Kullanıcının cevabını al.

Örnek:
"AI ile günde 10.000 satır kod üretiyoruz ancak code review süreci darboğaz oluşturuyor."

Boş giriş kabul etme.

Bu metni diğer karar aşamalarında bağlam olarak kullan.

### AŞAMA 2 – İYİLEŞTİRİLECEK PROBLEM

Kullanıcıya 5 güçlü aday ve bir OTHER / NONE seçeneği sun.

Örnek:

1. Performans
2. Ölçeklenebilirlik
3. Güvenilirlik
4. Bakım kolaylığı
5. Güvenlik
6. Diğer / Hiçbiri

Önemli:
Adaylar yalnızca örnek değildir. Proje içinde yapılandırılmış bir mühendislik problemi kataloğu bulunmalıdır.

Kullanıcıya bu seçenekleri göster.

Aynı seçenek kümesini Decision API'ye gönder.

Kullanıcı seçimini ve model sonucunu birbirinden bağımsız kaydet.

Modelin cevabını kullanıcıya gösterme.

### AŞAMA 3 – ÇELİŞKİ

Kullanıcıya şu soruyu sor:

"Bu problemi iyileştirirken hangi mühendislik özelliği olumsuz etkilenebilir?"

Örnek seçenekler:

1. Bellek tüketimi
2. Enerji tüketimi
3. Maliyet
4. Karmaşıklık
5. Güvenilirlik
6. Diğer / Hiçbiri

Bu seçenekler ilk seçime göre anlamlı olmalıdır.

Örneğin:

- Performans iyileştirilirken bellek tüketimi artabilir.
- Güvenlik artırılırken sistem karmaşıklığı artabilir.
- Kod tekrarını azaltırken dış kütüphanelere bağımlılık artabilir.
- Otomasyon artırılırken denetlenebilirlik azalabilir.

Aynı seçenekleri Decision API'ye gönder.

Kullanıcı ve model seçimini bağımsız kaydet.

Ardından TRIZ matrisine geç.

### AŞAMA 4 – TRIZ MATRİSİ

İyileştirilen parametre ve bozulan parametreyi kullanarak TRIZ matrisinden çözüm prensiplerini getir.

Burada özellikle dikkat et:

TRIZ matrisini rastgele çözüm listesi olarak oluşturma.

Gerçek 39 × 39 çelişki matrisini ve 40 yenilik prensibini araştırarak doğrulanabilir bir veri kaynağıyla projeye ekle.

Veri kaynaklarını dokümante et.

TRIZ verilerini kodun içine dağınık biçimde gömme. JSON veri dosyaları kullan.

Aynı parametre çifti her çalıştırmada aynı prensipleri üretmelidir.

Matrisin boş veya tanımsız hücrelerini uydurma prensiplerle doldurma.

TRIZ prensiplerini yazılım mühendisliğine uyarlayan ayrı bir çözüm kataloğu oluştur.

Örnek:

TRIZ prensibi → Yazılım karşılığı

- Önceden eylem → Önbellekleme
- Dinamik parçalama → Adaptive Batching
- Aracı kullanma → Mesaj kuyruğu / Middleware
- Geri bildirim → Otomatik izleme
- Bölümleme → Modülerleştirme

Bunlar örnektir. Gerçek prensip numaraları ve açıklamaları kaynakla eşleştirilmelidir.

Son olarak en az 5 uygun yazılım çözüm adayı ve OTHER / NONE seçeneği sun.

Aynı adayları hem kullanıcıya göster hem Decision API'ye gönder.

Kullanıcı seçimini ve model sonucunu gizli biçimde kaydet.

## 5. KULLANICI VS. MODEL KARŞILAŞTIRMASI

Bu projenin en kritik özelliği budur.

Üç karar aşamasının her birinde:

- Kullanıcı karar verir.
- Decision API aynı seçenek kümesinden karar verir.
- Modelin olasılıkları kaydedilir.
- Model cevabı kullanıcıdan saklanır.

Modelin cevabı kullanıcıya seçimler tamamlandıktan sonra gösterilmelidir.

Önemli:
Modelin seçimini kullanıcının seçimine göre değiştirme.
Kullanıcıya modelin cevabını önceden gösterme.
Olasılık dağılımını Ruby içerisinde simüle etme.

## 6. PUANLAMA SİSTEMİ

`ScoreCalculator` adında ayrı bir sınıf oluştur.

Her aşamada kullanıcının seçtiği seçeneğin modelin olasılık sıralamasındaki yerini belirle.

Puanlama:

- 1. sıra: 0 ceza
- 2. sıra: 2 ceza
- 3. sıra: 5 ceza
- 4. ve sonrası: 10 ceza

Toplam üç aşama vardır.

Maksimum ceza 30 puandır.

Başlangıç puanı 100'dür.

Toplam puan = 100 - toplam ceza.

Olasılık eşitliklerinde deterministik sıralama kullan.

NONE durumunda:

- Modelin NONE kararı kullanıcıya karşı ceza olarak kullanılmamalı.
- Bu aşama inceleme gerektiren karar olarak işaretlenmeli.
- Geçersiz dağılımda puanlama yapılmamalı.

Modelin gerçek yanıtı bulunmayan bir aşamaya yapay olasılık ekleme.

## 7. OYUNLAŞTIRILMIŞ KARNE

Terminalde okunabilir, renkli ve profesyonel bir karne üret.

Örnek:

========================================
YENİLİK MOTORU KARNESİ
========================================

Analiz: #001

PROBLEM SEÇİMİ
Senin seçimin: Performans
Jev seçimi: Performans
Model güveni: %82
Sonuç: 0 ceza

ÇELİŞKİ SEÇİMİ
Senin seçimin: Bellek tüketimi
Jev seçimi: Maliyet
Model güveni: %65
Sonuç: 2 ceza

TRIZ ÇÖZÜMÜ
Senin seçimin: Paralelleştirme
Jev seçimi: Önbellekleme
Model güveni: %80
İkinci aday: Paralelleştirme (%15)
Sonuç: 2 ceza

---

Toplam ceza: 4
Toplam puan: 96 / 100
Seviye: Yenilikçi Mühendis
Rozet: TRIZ Explorer

---

Decision API süreleri:
Problem: 180 ms
Çelişki: 210 ms
Çözüm: 195 ms
Toplam: 585 ms

Bu terminal çıktısı yalnızca örnektir. Gerçek uygulama API yanıtlarını kullanmalıdır.

Karne tasarımı:

- ANSI renk kodları kullan.
- Renk desteği yoksa düz terminalde de okunabilir olsun.
- Tablo düzeni kullan.
- Oyunlaştırma mekanizması anlaşılır olsun.
- Modelin ilk ve ikinci tercihini göster.
- Gerçek süreleri göster.
- NONE durumunu ayrı belirt.

## 8. PERFORMANS KARŞILAŞTIRMASI

API çağrılarında gerçek süreyi ölç.

`Process.clock_gettime(Process::CLOCK_MONOTONIC)` kullan.

Her karar çağrısı için milisaniye kaydet.

Karne üzerinde ortalama, toplam ve aşama bazında süreleri göster.

Generative AI ile kıyaslama bölümünde:

- Ders notlarında verilen yaklaşık 10 saniyelik generative demo süresi,
- Uygulamanın gerçek ölçülen Decision API süresi

birbirinden ayrı gösterilmelidir.

10 saniyeyi uygulama tarafından ölçülmüş bir değer gibi sunma.

Gerçek bir System 2 API çağrısı yapılıyorsa onun da süresini ayrıca ölç. Yapılmıyorsa karşılaştırmanın ders demosuna dayandığını açıkça belirt.

## 9. FAIL-CLOSED DAVRANIŞI

Bu özellik 100 puan hedefi için zorunludur.

Modelin NONE / OTHER seçeneğini gerçekten desteklediğini doğrula.

Aşağıdaki durumlarda sistem otomatik karar vermemeli:

- Olasılık toplamı geçerli değilse.
- API yanıtı bozuksa.
- Seçenek kimliği tanınmıyorsa.
- Model NONE döndürüyorsa.
- API bağlantısı yoksa.
- Güven eşiğinin altında kalıyorsa.

Bu durumda:

"Model mevcut seçenekler arasında yeterli güvenle karar veremedi. Yeni seçenekler belirlenmeli veya insan değerlendirmesine geçilmelidir."

mesajını göster.

Kritik nokta: NONE durumunu normal bir seçenek gibi ele alıp yanlış kararla cezalandırma.

## 10. RUBY KOD KALİTESİ

Kodları küçük ve sorumlulukları ayrılmış sınıflara böl.

Örnek sınıflar:

- Application
- Terminal
- DecisionClient
- ProbabilityValidator
- ContradictionMatrix
- SolutionMapper
- ScoreCalculator
- Scoreboard

Ruby standart kütüphanelerini kullan.

`ENV.fetch`, `Hash#fetch`, `dig`, `&.`, `sort_by`, `max_by`, `select`, `map` gibi Ruby alışkanlıklarına dikkat et.

Symbol ve String anahtar ayrımını kontrol et.

Nil hatalarını önle.

Gereksiz soyutlama yapma.

## 11. MİNİTEST

`test/` klasöründe testler oluştur.

Zorunlu testler:

### Test 1 – Puanlama

- Birinci tercihte ceza 0 olmalı.
- İkinci tercihte ceza 2 olmalı.
- Üçüncü tercihte ceza 5 olmalı.
- Dördüncü ve sonrası 10 olmalı.
- Toplam puan doğru hesaplanmalı.
- NONE durumunda yanlış ceza uygulanmamalı.

### Test 2 – TRIZ Matrisi

- Geçerli parametre çifti doğru prensipleri döndürmeli.
- Aynı parametre çifti deterministik sonuç üretmeli.
- Geçersiz parametre hata vermeli.
- Eksik hücre uydurma sonuç döndürmemeli.

### Test 3 – Probability Validator

- Geçerli dağılım kabul edilmeli.
- Geçersiz dağılım reddedilmeli.
- Bilinmeyen seçenek ID reddedilmeli.
- NONE davranışı doğru yönetilmeli.

### Test 4 – Decision API

Gerçek HTTP bağlantısı olmadan fake/stub yanıtlarla test et.

- Başarılı yanıt
- Timeout
- HTTP hata kodu
- Bozuk JSON
- Geçersiz olasılık
- NONE yanıtı

Bütün testler ağ bağlantısı olmadan çalışabilmelidir.

Çalıştırma:

`ruby -Itest test/test_score_calculator.rb`

`ruby -Itest test/test_contradiction_matrix.rb`

`ruby -Itest test/test_probability_validator.rb`

`ruby -Itest test/test_decision_client.rb`

veya tüm testler için:

`ruby -Itest -e "Dir.glob('test/test_*.rb').each { |file| require_relative file }"`

## 12. FORTUNE 500 ARAŞTIRMASI

README.md için kaynakçalı araştırma yap.

Görev:
TypeSafe Jev'in Fortune 500 şirketlerindeki gerçek kullanımını araştır.

Araştırma sırasında:

- Şirketin gerçekten Fortune 500 listesinde olup olmadığını doğrula.
- Jev kullanımının gerçekliğini doğrula.
- Kullanım senaryosunu bul.
- Çözdüğü problemi açıkla.
- Neden generative LLM yerine Decision API tercih edildiğini açıkla.
- Kaynakları doğrudan URL olarak ekle.
- Kaynakların yayın tarihlerini belirt.
- Şirketin beyanı ile bağımsız doğrulamayı ayır.

Başlangıç kaynakları:

https://techcrunch.com/2026/10/09/the-maker-of-non-text-ai-model-jev-valued-at-7.5b-just-weeks-after-launch/

https://www.fortune.com/2026/10/08/jev-an-ai-for-making-quick-decisions-has-been-a-viral-hit-in-silicon-valley-but-openai-is-hot-on-its-heels/

https://typesafe.ai/enterprise

Araştırma dürüstlüğü:

TypeSafe'in Fortune 500 şirketlerinin yaklaşık üçte birinin Jev kullandığı iddiasını, adı açıklanmış bir müşteri vaka çalışması gibi yazma.

Bir şirketin Fortune 500 üyesi olduğu doğrulanamıyorsa bunu belirt.

Yayımlanmış gerçek kullanım örnekleriyle Fortune 500 kullanım iddialarını ayrı bölümlerde ele al.

Gerekirse açıkça şu notu ekle:

"İncelenen kamuya açık kaynaklarda Jev'in kullanıldığı belirtilen Fortune 500 şirketlerinin isimleri ve şirket bazında doğrulanabilir kullanım ayrıntıları açıklanmamıştır. Bu nedenle şirket bazında bir Fortune 500 vaka çalışması doğrulanamamıştır."

Bu durumda doğrulanabilir Jev vaka çalışmalarını ayrıca sun ve Fortune 500 koşulunun henüz doğrulanamadığını raporla.

**Kaynak uydurarak ödevin bu koşulunu karşılanmış gibi gösterme.**

## 13. AGENTS.md VE CLAUDE.md

AGENTS.md dosyası oluştur.

İçeriğinde:

- Proje amacı
- Mimari kurallar
- Ruby sürümü
- Dosya organizasyonu
- Kodlama standartları
- Test komutları
- API güvenliği
- Yasaklanan yaklaşımlar

bulunmalı.

CLAUDE.md dosyasını AGENTS.md dosyasına sembolik bağlantı olacak şekilde oluşturmayı dene.

Windows ortamında sembolik bağlantı yetkisi bulunmuyorsa aynı kuralları yönlendiren bir CLAUDE.md dosyası oluştur.

## 14. README.md

Profesyonel bir README oluştur.

Şu bölümleri ekle:

1. Proje başlığı
2. Proje açıklaması
3. Projenin amacı
4. System 1 ve System 2 karşılaştırması
5. Fortune 500 + Jev araştırması
6. TRIZ yöntemi
7. Sistem mimarisi
8. Özellikler
9. Kurulum
10. API ayarları
11. Çalıştırma
12. Testler
13. Örnek terminal çıktısı
14. Performans ölçümü
15. Güvenlik
16. Bilinen sınırlamalar
17. Kaynakça

README'deki terminal çıktısını gerçekten çalışan uygulamadan elde et.

## 15. GÜVENLİK VE GIT

`.gitignore` dosyasına en az şunları ekle:

.env
\*.log
coverage/
.bundle/

API anahtarları hiçbir zaman:

- Ruby kaynak kodunda
- README içinde
- Test fixture içinde
- Git geçmişinde

bulunmamalıdır.

API anahtarını `ENV.fetch` ile oku.

Gerçek anahtarları testlerde kullanma.

Git geçmişinde gizli bilgi bulunmadığını kontrol et.

## 16. SON KONTROL LİSTESİ

Projeyi tamamladığında aşağıdaki kontrol listesini uygula:

[ ] Ruby 3.4 yapılandırıldı.
[ ] .ruby-version oluşturuldu.
[ ] yenilik.rb çalışıyor.
[ ] Niyet girişi çalışıyor.
[ ] Problem seçimi çalışıyor.
[ ] Çelişki seçimi çalışıyor.
[ ] TRIZ matrisi deterministik çalışıyor.
[ ] Çözüm seçimi çalışıyor.
[ ] Gerçek Decision API kullanılıyor.
[ ] Üç aşamada kullanıcı ve model karşılaştırılıyor.
[ ] Modelin olasılıkları gerçek API'den geliyor.
[ ] Model cevapları seçimler bitene kadar gizleniyor.
[ ] NONE / OTHER fail-closed çalışıyor.
[ ] Olasılık tabanlı puanlama çalışıyor.
[ ] Renkli karne çalışıyor.
[ ] Birden fazla analiz turu destekleniyor.
[ ] API süreleri ölçülüyor.
[ ] Minitest testleri yeşil.
[ ] Testler internet olmadan çalışıyor.
[ ] README oluşturuldu.
[ ] Fortune 500 araştırması kaynaklı.
[ ] AGENTS.md oluşturuldu.
[ ] CLAUDE.md oluşturuldu.
[ ] API anahtarı koda gömülmedi.

## 17. GELİŞTİRME SIRASI

Çalışmayı aşağıdaki aşamalara böl:

**FAZ 1 – Analiz ve araştırma**

- KNOWLEDGE.md oku.
- API dokümantasyonunu incele.
- TRIZ veri kaynaklarını doğrula.
- Proje mimarisini belirle.
- Fortune 500 araştırmasını yap.

**FAZ 2 – Temel Ruby uygulaması**

- Klasörleri oluştur.
- Ruby CLI akışını geliştir.
- Problem ve çelişki kataloglarını oluştur.
- TRIZ matrisini entegre et.

**FAZ 3 – Decision API**

- Gerçek API istemcisini geliştir.
- Olasılık doğrulama mekanizmasını oluştur.
- Timeout ve hata yönetimini ekle.
- Kullanıcı/model karşılaştırmasını tamamla.

**FAZ 4 – Oyunlaştırma**

- Puanlama sınıfını geliştir.
- Karne tasarımını oluştur.
- Performans ölçümünü ekle.
- Çoklu analiz desteğini tamamla.

**FAZ 5 – Test ve dokümantasyon**

- Minitest testlerini yaz.
- Testleri çalıştır.
- README oluştur.
- AGENTS.md ve CLAUDE.md oluştur.
- Güvenlik kontrollerini yap.

**FAZ 6 – Son doğrulama**

- `ruby yenilik.rb` çalıştır.
- Gerçek API ile en az bir manuel entegrasyon testi gerçekleştir.
- Ağsız testleri çalıştır.
- Eksik özellikleri düzelt.
- Son teslim raporu oluştur.

## 18. SON TALİMAT

Bu proje 100 puan hedefiyle geliştirilecektir.

Ancak puan kazanmak için sahte API yanıtı, uydurma müşteri vakası, sabit olasılık veya göstermelik TRIZ matrisi kullanma.

Önceliğin:

1. Doğruluk
2. Çalışabilirlik
3. Gerçek API entegrasyonu
4. Deterministik TRIZ
5. Test edilebilirlik
6. Güvenlik
7. Kullanıcı deneyimi

Geliştirmeyi tamamladığında bana:

- Oluşturulan dosyaları,
- Uygulamanın mimarisini,
- Kullanılan API sağlayıcısını,
- API yapılandırma adımlarını,
- Çalıştırma komutlarını,
- Test sonuçlarını,
- Karşılanamayan gereksinimleri,
- Fortune 500 araştırmasının kanıt durumunu

ayrı ayrı raporla.

**Şimdi önce projeyi analiz et, planını oluştur ve ardından uygulamayı geliştirmeye başla.**
