# Meridian Rush

![Meridian Rush](docs/hero.jpg)

**Türkçe** · [English](#english) · [Русский](#русский) · [Türkmençe](#türkmençe)

| | |
|---|---|
| ![](docs/coast.jpg) | ![](docs/pass.jpg) |
| ![](docs/dust.jpg) | ![](docs/village.jpg) |
| ![](docs/lake.jpg) | ![](docs/hnight.jpg) |
| ![](docs/menu.jpg) | ![](docs/day.jpg) |
| ![](docs/marina.jpg) | ![](docs/bridge.jpg) |
| ![](docs/night.jpg) | ![](docs/rain.jpg) |

Büyük, yarı açık dünyalı bir araba yarışı: bir şehir ve 8×8 km'lik dağ, göl ve sahil bölgesi. Haritalar, parkurlar, fizik ve arayüz bu proje için yapıldı. Godot 4.7 ile çalışır.

**Dünya**
- Meridian şehri: 574 bina, 18 km yol, marina, köprü, dağ tüneli, 27 dev LED ekran, canlı trafik ve sinyaller
- Meridian Highlands: su erozyonu hesaplanmış 8×8 km arazi, 57 km yol, göl, koy üstünde asma köprü, köyler, çiftlikler, rüzgâr türbinleri, tüneller, viyadükler, 1.300 metreyi geçen zirveler
- Kızıl Kanyon (5.2, geliştiriliyor): lazerle ölçülmüş gerçek bir çöl parçasından 8×8 km arazi, 74 km yol, 600 m derinlikte nehir, firkete dönüşlü eski patika, kanyonu aşan gök köprüsü; üç bölge birbirine kapılarla bağlı
- On iki sır: haritada olmayan yollar, kapatılmış bir maden ve geceleri olan bazı şeyler. Yerleri burada yazmıyor
- 15 parkur, iki yönde (2 – 27 km): sahil yolu, dağ geçidi, orman, uçurum yolu, zirve ve iki toprak ralli
- Yaklaşık 580 bin ağaç: meşe, akçaağaç, huş, çam, köknar ve ladin. Her biri yaprak yaprak modellenmiş gerçek ağaçlardan hazırlandı, güneşin taç içinden geçişi beş yönde hesaplandı
- Gerçek kaya taramaları, çok ölçekli erozyon, çatlaklı ve yamalı asfalt, yola kadar uzanan çimen
- Yedi köy: taş ahırlar, çiftlikler, ahşap ve kiremitli evler

**Arabalar**
- 15 araba ve bir gizli araç; üçü gerçek arazi aracı: bloklu lastik, uzun süspansiyon, çamurlanan ve yağmurda yıkanan kaporta
- Renk, kaplama, jant ve 4 yükseltme; karbon seramik frenler, göçük, çizik, kırılan cam

**Fizik**
- Magic Formula lastik modeli; asfalt, ıslak asfalt, su birikintisi, çakıl, toprak, çim, kum ve karın ayrı tutuşu ve sürüklemesi
- Su filmi milimetreyle hesaplanır: yol yer yer kurur, birikintide kızaklama olur, arka lastik ön lastiğin açtığı izden gider
- Arcade veya Simülasyon sürüşü, ABS / TCS / ESC, diferansiyel, hava koridoru, yere basma kuvveti
- Sürerken değişen sürüş modları: arazi araçlarında AWD otomatik, arkadan, önden, 4x4 kilitli ve ağır vites; diğerlerinde normal, spor, yağmur ve drift
- Arazi donanımı: gövde yüksekliği, lastik havası, vinç
- Mekanik hasar (ayarlarda: kapalı, hafif, gerçekçi): motor, süspansiyon ve lastikler zarar görür, direksiyon bir yana çeker; aracı sıfırlayınca (R) onarılır
- Garajda ince ayar: son dişli, yaylar, diferansiyel kilidi, fren dağılımı, direksiyon açısı

**Görüntü**
- PBR malzemeler, önceden hesaplanmış yansıyan ışık, Rayleigh / Mie hava saçılması, hacimsel ışık hüzmeleri, nesne hareketinden bulanıklık, alan derinliği, saatine göre film renk ayarı
- Günün beş hâli, kuru / nemli / yağmurlu hava, ıslak yolda araba ve lamba yansımaları
- Yarış sürerken değişen hava ve akan zaman: öğleden geceye, kurudan yağmura

**Oyun**
- 50 etkinlikli kariyer, Hızlı Yarış, iki bölgede Serbest Sürüş; Yarış, Eleme, Zamana Karşı, Drift, Nakavt
- Geri sarma, yarış sonrası tekrar izleme (TV, helikopter, drone, serbest kamera), en iyi turun hayaleti
- Kısa ve uzun far, sinyaller, dörtlü, hız sabitleyici, kalkış kontrolü
- Bütün tuşlar değiştirilebilir; direksiyon seti ve pedal ayarı
- Gerçek kayıtlardan motor, lastik ve çarpma sesleri, 19 parçalık müzik listesi, fotoğraf modu
- Türkçe, İngilizce, Rusça, Türkmence

## Oynamak

Kurulum `MeridianRush-Setup.exe` ile yanındaki beş veri dosyasından (`MeridianRush-1.bin` – `MeridianRush-5.bin`) oluşur. Hepsini aynı klasöre koy, Setup'a çift tıkla, dili seç, kur. Yönetici izni istemez, masaüstüne kısayol koyar, Windows ayarlarından kaldırılır. Dosyalar bu depoda durmaz, çünkü GitHub tek dosyada 100 MB sınırı koyar. Windows 10 / 11, 64 bit, Vulkan destekli ekran kartı.

| | Klavye | Gamepad |
|---|---|---|
| Gaz / Fren | W / S | RT / LT |
| Direksiyon | A / D | Sol çubuk |
| Drift | Space | X |
| Nitro | Shift | A |
| Kamera | C | Y |
| Aracı sıfırla | R | Back |
| Geri sar (basılı tut) | Backspace / T | LB |
| Sürüş modu | M | D-pad sağ |
| Farlar / uzun far | L / K | D-pad sol |
| Sinyal sol / sağ, dörtlü | Z / X, J | |
| Hız sabitleyici | U, Page Up / Down | |
| Gövde yüksekliği, lastik havası, vinç | Y, I, V | |
| Kalkış kontrolü | geri sayımda gaz + fren | RT + LT |
| Fotoğraf modu | P | |

## Kaynaktan derlemek

Godot 4.7.2 ile projeyi aç, `Project > Export > Windows Desktop`. `world/` altındaki `.blk`, `.gi`, `.zst` ve `.bin` dosyaları hazır pişirilmiş ışık, doku ve bitki verisidir, silme. Şehir `generator/`, Highlands `generator/land/` içindeki betiklerle üretildi. Kurulum programı `generator/setup/` içindeki NSIS betiği ve `mrz` eklentisiyle hazırlanır.

Beş arabanın gövdesi (Kestrel RS, Vulcan R, Meltem GT, Gaplan TT, Alabay EV) BlenderKit'in Royalty Free lisansıyla geliyor. Bu lisans modeli oyunun içinde dağıtmaya izin verir, ayrı dosya olarak dağıtmaya vermez; bu yüzden depoda yoklar. Kaynaktan derlersen onların yerine Nocturne E gövdesi görünür. Highlands'in kaya taramaları, köy evleri ve köknar dışındaki ağaçları da aynı lisansla geldiği için depoda yok: kaynak sürümde yerlerinde sade yüzeyler ve köknarlar görünür.

Aynı sebeple `assets/audio/pro` klasörü de burada yok: motor, lastik, çarpma ve ortam sesleri Sonniss GDC paketlerinden kesildi, bunlar bir oyunun içinde kullanılabilir ama ayrı dosya olarak paylaşılamaz. Kaynaktan derlenen sürüm depodaki CC0 sesleri çalar.

---

## English

A big arcade racer with three regions: the city of Meridian, Crimson Canyon (new in 5.2, in development: 8 × 8 km of real desert measured by airborne laser, 74 km of roads, a river 600 m below the rim, and twelve mysteries that are on no map) and the Highlands, an 8 × 8 km country of mountains, lake and coast with 57 km of roads, shaped by simulated water erosion, with scanned rock faces, about 580,000 trees made from fully modelled ones and seven villages. 15 tracks from 2 to 27 km in both directions, 15 cars plus a secret one, three of them real off-roaders, 50 career events. Grip depends on the ground (asphalt, gravel, dirt, grass, sand, snow) and on the water film in millimetres. Drive modes (AWD, RWD, FWD, locked, low range) change while driving; there are dipped and main beams, indicators, cruise and launch control, a winch, tyre pressure and body height, garage tuning, optional mechanical damage, rewind, replays with a drone camera, a ghost of your best lap, and weather and daylight that change during a race.

`MeridianRush-Setup.exe` with its five data files in the same folder installs the game on Windows 10 / 11 (64 bit, Vulkan). They are not in this repository because GitHub limits files to 100 MB. To build it yourself, open the project with Godot 4.7.2 and export. The city was generated by the scripts in `generator/`, the Highlands by those in `generator/land/`.

The bodies of five cars (Kestrel RS, Vulcan R, Meltem GT, Gaplan TT, Alabay EV), the rock scans, the village houses and all trees except the fir are under BlenderKit's Royalty Free licence, which allows them inside a game but not as loose files, so they are left out here. A build from source shows the Nocturne E body, plain ground and fir trees instead. For the same reason `assets/audio/pro` (sounds cut from the Sonniss GDC bundles) is missing; a build from source plays the older CC0 sounds.

## Русский

Большие аркадные гонки с двумя регионами: город Меридиан и Нагорье — 8 × 8 км гор, озера и побережья, 57 км дорог. 15 трасс в обе стороны, 15 машин и одна секретная, три настоящих внедорожника, 50 заездов карьеры. Сцепление зависит от покрытия и от толщины водяной плёнки. Установка — `MeridianRush-Setup.exe` и пять файлов данных рядом с ним (Windows 10 / 11, 64 бита, Vulkan). Чтобы собрать самому, откройте проект в Godot 4.7.2.

## Türkmençe

Iki sebitli uly ýaryş oýny: Meridian şäheri we Highlands — 8 × 8 km daglar, köl we kenar, 57 km ýol. Iki ugra 15 trassa, 15 ulag we bir gizlin ulag, üç sany hakyky ýolsuz ýer ulagy, 50 çäre. Tutuş ýoluň görnüşine we suwuň galyňlygyna bagly. Gurnamak üçin: `MeridianRush-Setup.exe` we ýanyndaky bäş maglumat faýly (Windows 10 / 11, 64 bit, Vulkan). Özüň ýygnamak üçin taslamany Godot 4.7.2 bilen aç.

---

Third-party models, textures, music and sounds keep their own licences. See [CREDITS.md](CREDITS.md).
