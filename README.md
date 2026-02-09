# YKS Akıllı Çalışma Asistanı

YKS sınavına hazırlanan öğrenciler için yapay zeka destekli akıllı çalışma asistanı uygulaması.

## 📱 Özellikler

- **Deneme Sınavları**: Öğrenciler uygulama üzerinden deneme sınavlarına girebilir
- **Akıllı Analiz**: Sınav sonuçları detaylı şekilde analiz edilir
- **Ders Bazlı Değerlendirme**: Hangi derslerde eksik olduğu belirlenir
- **AI Destekli Özelleştirilmiş Denemeler**: Eksikliklere göre yapay zeka ile özel deneme sınavları oluşturulur
- **Performans Takibi**: Ders bazlı başarı oranları görüntülenir

## 🏗️ Proje Yapısı

```
lib/
├── models/              # Veri modelleri
│   ├── subject.dart     # Ders modeli
│   ├── question.dart    # Soru modeli
│   ├── exam.dart        # Sınav modeli
│   └── exam_result.dart # Sınav sonucu modeli
├── screens/             # Ekranlar
│   ├── home_screen.dart         # Ana sayfa
│   ├── exam_screen.dart         # Sınav ekranı
│   ├── result_detail_screen.dart # Sonuç detay ekranı
│   ├── results_screen.dart      # Geçmiş sonuçlar
│   └── ai_exam_screen.dart      # AI deneme oluşturma
├── services/            # Servisler
│   ├── exam_service.dart     # Sınav yönetimi
│   ├── analysis_service.dart # Sonuç analizi
│   ├── ai_service.dart       # AI (Ollama/DeepSeek)
│   ├── storage_service.dart  # Local storage yönetimi
│   └── question_bank.dart    # Gerçek soru bankası
├── utils/               # Yardımcı araçlar
│   └── api_keys.dart    # API anahtarları
└── main.dart           # Uygulama giriş noktası
```

## ⚙️ Teknolojiler & Paketler

- **Flutter & Dart**: Mobil uygulama framework
- **Ollama (DeepSeek)**: Yapay zeka entegrasyonu
- **SharedPreferences**: Local veri saklama
- **FL Chart**: Grafik ve istatistikler
- **HTTP**: API istekleri
- **UUID**: Benzersiz kimlik oluşturma

## 🚀 Kurulum

### 1. Flutter Kontrolü
```bash
flutter doctor
```

2. Proje dizinine gidin:
```bash
cd "yks_akilli_asistan"
```

### 2. Proje Kurulumu
```bash
cd yks_akilli_asistan
flutter pub get
```

### 3. Ollama (DeepSeek) Kurulumu

AI özelliklerini kullanmak için yerelde Ollama çalışmalıdır:

1. Ollama'yı kurun ve çalıştırın
2. Uygulama varsayılan olarak `http://localhost:11434/api/generate` üzerinden istek atar
3. Projede kullanılan DeepSeek modelinin Ollama'da mevcut olduğundan emin olun

⚠️ **Not**: Ollama çalışmıyorsa AI özellikleri üretim yapamaz.

### 4. Uygulamayı Çalıştırın
```bash
flutter run
```

## 📋 Kullanım

1. **Deneme Sınavı Başlat**: Ana sayfadan "Deneme Sınavı Başlat" seçeneğini tıklayın
2. **Soruları Cevaplayın**: Sınav süresince soruları cevaplayın
3. **Sonuçları İnceleyin**: Sınav bitiminde detaylı analiz sonuçlarını görün
4. **AI ile Özel Deneme**: Eksik konularınıza göre AI destekli deneme oluşturun

## 🎯 Özellik Detayları

### Deneme Sınavı
- Süre takibi ile gerçekçi sınav deneyimi
- Sorular arası kolay navigasyon
- Cevap değiştirme imkanı
- Sınav bitiminde otomatik değerlendirme

### Analiz Sistemi
- Doğru, yanlış, boş sayıları
- Net hesaplama (Doğru - Yanlış/4)
- Konu bazlı performans analizi
- Başarı oranı hesaplama
- Eksik konuların tespiti (%60'ın altı)

### AI Destekli Özelleştirme (✅ Aktif)
- DeepSeek (Ollama) ile kişiselleştirilmiş öneriler
- Kişiselleştirilmiş çalışma önerileri
- Otomatik performans analizi
- Soru çözüm açıklamaları

### Soru Bankası (✅ Gerçek Sorular)
- Matematik, Fizik, Kimya, Biyoloji, Türkçe
- Konu bazlı soru havuzu
- Farklı zorluk seviyeleri
- Detaylı açıklamalar

### Veri Saklama (✅ Local Storage)
- Sınav geçmişi otomatik kaydedilir
- İlerleme grafikleri
- Konu bazlı istatistikler
- Çevrimdışı çalışma desteği

## 🎯 Soru Konuları

### Matematik
- Kümeler, Fonksiyonlar, Türev, İntegral, Limit, Dizi ve Seriler, Olasılık

### Fen Bilimleri
- Fizik: Hareket, Kuvvet, Enerji, Elektrik, Manyetizma
- Kimya: Atom, Kimyasal Bağlar, Asit-Baz, Organik Kimya
- Biyoloji: Hücre, Genetik, Ekosistem, Sistemler

### Türkçe
- Anlatım Teknikleri, Paragraf, Cümle Yapısı, Anlam İlişkileri

## 🔮 Gelecek Geliştirmeler

- [ ] Daha fazla soru ekleme
- [ ] Görsel ve grafik içeren sorular
- [ ] Kullanıcı hesap sistemi
- [ ] Çalışma takvimi ve hatırlatıcılar
- [ ] Arkadaşlarla yarışma modu
- [ ] Video çözümler
- [ ] Sınav tahmini

## 🤝 Katkıda Bulunma

Soru bankasına katkı yapmak için:
1. `lib/services/question_bank.dart` dosyasını düzenleyin
2. Yeni konu şablonları ekleyin
3. Pull request gönderin

## 📝 Notlar

- ✅ Gerçek AI entegrasyonu aktif (Ollama/DeepSeek)
- ✅ Gerçek soru bankası mevcut
- ✅ Local storage ile veri saklama
- ✅ Grafik ve istatistikler çalışıyor
- Çevrimdışı çalışma desteği
