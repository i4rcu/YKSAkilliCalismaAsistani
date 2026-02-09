# 🎓 YKS Akıllı Çalışma Asistanı - Proje Özeti

## ✅ Tamamlanan Özellikler

### 1. Gerçek Soru Bankası
- ✅ Matematik (Kümeler, Fonksiyonlar, Türev)
- ✅ Fizik (Hareket, Kuvvet, Enerji)
- ✅ Kimya (Atom, Kimyasal Bağlar)
- ✅ Biyoloji (Hücre, Genetik)
- ✅ Türkçe (Anlatım, Paragraf)
- ✅ Her soru için detaylı açıklama
- ✅ 5 zorluk seviyesi

### 2. AI Entegrasyonu (Ollama + DeepSeek)
- ✅ Akıllı sınav planı oluşturma
- ✅ Kişiselleştirilmiş çalışma önerileri
- ✅ Performans analizi
- ✅ Soru açıklama üretimi
- ✅ Otomatik zorluk seviyesi belirleme

### 3. Veri Yönetimi
- ✅ SharedPreferences ile local storage
- ✅ Sınav geçmişi kaydetme
- ✅ Ders bazlı performans takibi
- ✅ İlerleme istatistikleri
- ✅ En zayıf dersleri tespit

### 4. Kullanıcı Arayüzü
- ✅ Modern Material Design 3
- ✅ Ana sayfa (3 ana özellik)
- ✅ Gerçek zamanlı sınav ekranı
- ✅ Detaylı sonuç analizi
- ✅ Geçmiş sınavlar listesi
- ✅ AI deneme oluşturma ekranı
- ✅ İlerleme grafikleri (FL Chart)

### 5. Sınav Sistemi
- ✅ Geri sayım sayacı
- ✅ Soru navigasyonu
- ✅ Cevap değiştirme
- ✅ Otomatik değerlendirme
- ✅ Net hesaplama (Doğru - Yanlış/4)
- ✅ Ders bazlı analiz

## 📊 Kullanılan Paketler

```yaml
dependencies:
  http: ^1.1.0                      # API istekleri
  json_annotation: ^4.8.1           # JSON işlemleri
  shared_preferences: ^2.2.2        # Local storage
  uuid: ^4.2.1                      # Benzersiz ID
  fl_chart: ^0.66.0                 # Grafikler
  # AI entegrasyonu (Ollama/DeepSeek) proje içerisinde servis ile yönetilir
```

## 🎯 Nasıl Çalışır?

### 1. Deneme Sınavı Akışı
```
Öğrenci → Sınava Gir → Soruları Çöz → Bitir → Analiz Göster → AI Önerileri
```

### 2. AI Destekli Deneme Akışı
```
Sonuç Analizi → Eksik Konular Tespit → AI Soru Planı → Özel Deneme → Çöz
```

### 3. Veri Akışı
```
Sınav Sonucu → Storage'a Kaydet → İstatistik Hesapla → Grafik Göster
```

## 🔑 Önemli Dosyalar

| Dosya | Açıklama |
|-------|----------|
| `question_bank.dart` | Gerçek soru şablonları |
| `ai_service.dart` | AI entegrasyonu (Ollama/DeepSeek) |
| `storage_service.dart` | Local veri yönetimi |
| `analysis_service.dart` | Sonuç analizi |
| `exam_service.dart` | Sınav oluşturma |
| `api_keys.dart` | API anahtarları (GİZLİ!) |

## 🚀 Hızlı Başlangıç

```bash
# 1. Paketleri yükle
flutter pub get

# 2. (Opsiyonel) API anahtarı ekle
# lib/utils/api_keys.dart dosyasını düzenle

# 3. Çalıştır
flutter run
```

## 🎨 Ekran Görüntüleri İçin Not

Uygulamanın şu ekranları var:
1. Ana Sayfa - 3 büyük buton
2. Sınav Ekranı - Kronometreli soru çözme
3. Sonuç Ekranı - Detaylı analiz + AI önerileri
4. Geçmiş Ekranı - Liste + grafikler
5. AI Deneme Ekranı - Konu seçimi

## ⚠️ Önemli Notlar

### Güvenlik
- `api_keys.dart` dosyasını Git'e eklemeyin!
- Production'da environment variables kullanın

### API Limitleri
AI sağlayıcınızın rate-limit ve kota koşulları değişebilir.

### Geliştirme Fırsatları
- Daha fazla soru eklenebilir (şu an 30+ soru)
- Görsel içeren sorular eklenebilir
- Video çözümler eklenebilir
- Backend ile senkronizasyon yapılabilir

## 📱 Platform Desteği

- ✅ Android
- ✅ iOS
- ⏳ Web (paketler uyumlu)
- ⏳ Desktop (paketler uyumlu)

## 🎓 Eğitim Amaçlı

Bu proje:
- Flutter best practices gösterir
- AI entegrasyonu öğretir
- State management örneği
- Local storage kullanımı
- Modern UI/UX tasarımı

## 📈 Sonuç

Tamamen çalışır durumda, gerçek sorularla, AI destekli, profesyonel bir YKS çalışma uygulaması!

**Tüm özellikler aktif ve test edilebilir! 🎉**
