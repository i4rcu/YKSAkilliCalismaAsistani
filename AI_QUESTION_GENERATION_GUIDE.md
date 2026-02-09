# AI Soru Üretim Sistemi - Kullanım Kılavuzu

## 🎯 Genel Bakış

YKS Akıllı Asistan uygulaması, Ollama üzerinden DeepSeek modelini kullanarak otomatik soru üretebilir ve bu soruları GitHub deposuna kaydedebilir. Sistem, kullanıcının seçtiği sınav türü, zorluk seviyesi, ders ve konulara göre özelleştirilmiş sorular üretir.

## 📁 Soru Şablonu Yapısı

Tüm sorular aşağıdaki yapıda organize edilmiştir:

```
Questions Templates/
├── TYT/
│   ├── Easy/
│   │   ├── Matematik.json
│   │   ├── TÜRKÇE.json
│   │   ├── FİZİK.json
│   │   └── ...
│   ├── Medium/
│   └── Hard/
└── AYT/
    ├── Say/  (Sayısal)
    │   ├── Easy/
    │   │   ├── Matematik.json
    │   │   ├── Fizik.json
    │   │   └── ...
    │   ├── Medium/
    │   └── Hard/
    ├── Soz/  (Sözel)
    │   ├── Easy/
    │   ├── Medium/
    │   └── Hard/
    └── Es/   (Eşit Ağırlık)
        ├── Easy/
        ├── Medium/
        └── Hard/
```

## 📝 Soru JSON Formatı

Her soru aşağıdaki JSON formatında saklanır:

```json
{
  "text": "Soru metni",
  "options": [
    {
      "text": "Şık A",
      "isCorrect": true
    },
    {
      "text": "Şık B",
      "isCorrect": false
    },
    {
      "text": "Şık C",
      "isCorrect": false
    },
    {
      "text": "Şık D",
      "isCorrect": false
    }
  ],
  "explanation": "Detaylı açıklama ve çözüm",
  "topic": "Konu adı (örn: 'Arayış Yılları', '2. Dereceden Denklemler')",
  "formula": "Matematiksel formül (varsa), yoksa null",
  "exam": "TYT" veya "AYT",
  "section": "Say", "Soz" veya "Es" (sadece AYT için),
  "difficulty": "Easy", "Medium" veya "Hard",
  "keywords": ["anahtar1", "anahtar2", "anahtar3"],
  "learningObjective": "Öğrencinin bu sorudan öğrenmesi beklenen kazanım",
  "subject": "Ders adı (örn: 'TARİH', 'Matematik', 'Fizik')"
}
```

## 🔧 Kurulum ve Yapılandırma

### 1. Ollama (DeepSeek)

1. Ollama'yı kurun ve çalıştırın
2. Uygulama varsayılan olarak `http://localhost:11434/api/generate` üzerinden istek atar
3. Projede kullanılan DeepSeek modelinin Ollama'da mevcut olduğundan emin olun

### 2. GitHub Personal Access Token

1. GitHub hesabınıza giriş yapın
2. **Settings** → **Developer settings** → **Personal access tokens** → **Tokens (classic)**
3. "Generate new token" butonuna tıklayın
4. Token için bir isim verin ve **repo** yetkisini seçin
5. Token'ı kopyalayın
6. Uygulamada **Ayarlar** ekranına gidin
7. "GitHub Personal Access Token" alanına token'ı girin
8. **Kaydet** butonuna tıklayın

## 🚀 Kullanım Adımları

### Soru Üretme Süreci

1. **Ana Ekran**
   - "Deneme Sınavı Başlat" butonuna tıklayın

2. **Sınav Seçimi**
   - Sınav türünü seçin (TYT veya AYT)
   - AYT için alt türü seçin (Sayısal, Sözel, Eşit Ağırlık)
   - Zorluk seviyesini seçin (Kolay, Orta, Zor)

3. **Konu Seçimi**
   - Soru üretmek istediğiniz dersleri ve konuları seçin
   - Her dersin konuları açılabilir kartlar şeklinde gösterilir
   - İstediğiniz konuları seçin

4. **AI ile Soru Oluşturma**
   - "AI ile Yeni Soru Oluştur" butonuna tıklayın
   - Üretilecek soru sayısını girin (varsayılan: 10)
   - "Soruları Oluştur" butonuna tıklayın
   - AI model soruları oluşturacaktır (bu işlem 10-30 saniye sürebilir)

5. **GitHub'a Yükleme**
   - Oluşturulan sorular önizlemede görünecektir
   - "GitHub'a Yükle" butonuna tıklayın
   - Sorular otomatik olarak doğru klasör yapısında GitHub'a kaydedilecektir

## 📊 AI Prompt Yapısı

AI modeline gönderilen prompt şu bilgileri içerir:

- **Sınav Detayları**: TYT/AYT, alt tür, zorluk seviyesi
- **Ders ve Konular**: Seçilen ders ve ilgili konular
- **Format Gereksinimleri**: JSON yapısı ve zorunlu alanlar
- **Kalite Kriterleri**: 
  - 4 şık, sadece 1 doğru cevap
  - Türkçe içerik
  - Detaylı açıklama
  - Anahtar kelimeler
  - Öğrenme hedefi

## 🔄 GitHub Entegrasyonu

### Dosya Yolu Yapısı

AI tarafından üretilen sorular GitHub'da şu formatta saklanır:

**TYT için:**
```
TYT/[Zorluk]/[DERS].json
Örnek: TYT/Easy/Matematik.json
```

**AYT için:**
```
AYT/[AltTür]/[Zorluk]/[DERS].json
Örnek: AYT/Say/Medium/Fizik.json
```

### Birleştirme Stratejisi

- Dosya **varsa**: Yeni sorular mevcut soruların sonuna eklenir
- Dosya **yoksa**: Yeni dosya oluşturulur

## 💡 İpuçları

1. **Soru Sayısı**: İlk denemelerinizde 5-10 soru ile başlayın
2. **Konu Seçimi**: Benzer konuları birlikte seçin (örn: tüm "Arayış Yılları" konuları)
3. **Performans**: Soru sayısı ve model boyutu arttıkça üretim süresi uzayabilir
4. **Zorluk Seviyesi**: Her seviye için ayrı ayrı soru üretin
5. **Kontrol**: Üretilen soruları GitHub'a yüklemeden önce önizleyip kontrol edin

## 🏗️ Teknik Mimari

### Servisler

**AIQuestionGeneratorService** (`lib/services/ai_question_generator_service.dart`)
- Ollama (DeepSeek) API ile iletişim
- Prompt oluşturma
- JSON response parsing

**GitHubStorageService** (`lib/services/github_storage_service.dart`)
- GitHub API ile dosya oluşturma/güncelleme
- Klasör yapısı yönetimi
- Soru birleştirme

**ExamConfigService** (`lib/services/exam_config_service.dart`)
- 426 konsept tanımı (TYT + AYT tüm bölümler)
- Ders ve konu ilişkilendirmesi

### Ekranlar

**AIQuestionGenerationScreen** (`lib/screens/ai_question_generation_screen.dart`)
- Soru üretim arayüzü
- Önizleme ve yükleme

**SettingsScreen** (`lib/screens/settings_screen.dart`)
- Token yapılandırması

## 🔒 Güvenlik

- API anahtarları `SharedPreferences` ile cihazda saklanır
- Token'lar asla commit edilmez
- GitHub token sadece `repo` yetkisi gerektirir

## ⚠️ Sınırlamalar

1. **Çalışma Ortamı**: Ollama'nın yerelde çalışıyor olması gerekir
2. **Performans**: Büyük modeller ve yüksek soru sayıları daha uzun sürebilir
3. **Soru Kalitesi**: AI üretimi, insan kontrolü gerektirebilir
4. **GitHub Limits**: Çok büyük dosyalar (>1MB) sorun oluşturabilir

## 🐛 Sorun Giderme

### "Ollama bağlantı hatası" / Üretim başlamıyor
- Ollama'nın çalıştığından emin olun
- `http://localhost:11434` adresinin erişilebilir olduğundan emin olun
- Ollama'da projede kullanılan DeepSeek modelinin yüklü olduğundan emin olun

### "GitHub token not set" Hatası
- Ayarlar ekranından GitHub token'ı kontrol edin
- Token'ın `repo` yetkisine sahip olduğundan emin olun

### Sorular GitHub'a Yüklenmiyor
- İnternet bağlantınızı kontrol edin
- GitHub token'ın geçerliliğini kontrol edin
- Repository: `i4rcu/Questions` erişimine sahip olduğunuzdan emin olun

### AI Yavaş Cevap Veriyor
- Bu normaldir, özellikle çok soru üretiminde
- Soru sayısını azaltmayı deneyin
- İnternet hızınızı kontrol edin

## 📱 Örnek Kullanım Senaryosu

**Senaryo**: AYT Sayısal Matematik için orta zorlukta 10 soru üretme

1. Ana ekrandan "Deneme Sınavı Başlat"
2. AYT → Sayısal → Orta seçimlerini yap
3. Matematik dersini aç, istediğin konuları seç (örn: İntegral, Türev, Limit)
4. "AI ile Yeni Soru Oluştur" → Soru sayısı: 10
5. "Soruları Oluştur" → Bekle (15-20 saniye)
6. Soruları incele
7. "GitHub'a Yükle"
8. Dosya yolu: `AYT/Say/Medium/Matematik.json`

## 🔄 Gelecek Geliştirmeler

- [ ] Toplu soru üretimi (tüm dersler için)
- [ ] Soru düzenleme arayüzü
- [ ] Alternatif AI modelleri desteği
- [ ] Offline soru önbelleği
- [ ] Soru kalite skorlama sistemi
- [ ] Kullanıcı feedback sistemi

## 📞 Destek

Sorunlar veya öneriler için GitHub repository'sine issue açabilirsiniz.

Repository: https://github.com/i4rcu/Questions
