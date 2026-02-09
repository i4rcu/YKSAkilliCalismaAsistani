# GitHub Tabanlı Soru Paylaşımı Sistemi

AI tarafından üretilen soruları GitHub'da JSON formatında saklayarak tüm kullanıcılar arasında paylaşıyoruz.

## 📋 Nasıl Çalışır?

1. **Kullanıcı 1** → AI'dan "Türev" sorusu ister → 5 soru üretilir
2. **Sistem** → Soruları JSON formatında gösterir (konsol log)
3. **Siz** → JSON'u GitHub repo'ya yüklersiniz (manuel)
4. **Kullanıcı 2-3-4...** → GitHub'dan soruları indirir (AI kullanmaz!)

## 🚀 Kurulum

### 1. GitHub Repository Oluştur

```bash
# GitHub'da yeni repo oluştur:
Repo adı: yks-soru-bankasi
Public: ✅ (herkese açık olmalı)
Initialize: ✅ README ile başlat
```

### 2. Repository Yapısı

```
yks-soru-bankasi/
├── README.md
└── questions/
    ├── matematik_turev.json
    ├── matematik_limit.json
    ├── fizik_hareket.json
    ├── kimya_molekul.json
    └── ...
```

### 3. Kendi GitHub Kullanıcı Adınızı Ekleyin

`lib/services/github_question_service.dart` dosyasını açın:

```dart
static const String repoOwner = 'sizin-github-username'; // Buraya kendi kullanıcı adınızı yazın!
static const String repoName = 'yks-soru-bankasi';
```

**Örnek:**
```dart
static const String repoOwner = 'i4rcu'; // Sizin kullanıcı adınız
static const String repoName = 'yks-soru-bankasi';
```

### 4. İlk Soruları Yükleyin

1. Uygulamayı çalıştırın ve AI ile soru üretin
2. Konsolda JSON çıktısını görün:
   ```
   📤 YENİ SORULAR JSON FORMATINDA:
   Dosya adı: matematik_turev.json
   [
     {
       "id": "ai_123456_0",
       "subjectId": "mat",
       ...
     }
   ]
   ```

3. Bu JSON'u kopyalayın ve GitHub'a yükleyin:

**Yöntem 1: GitHub Web Arayüzü**
```
1. GitHub repo → questions klasörü
2. "Add file" → "Create new file"
3. Dosya adı: matematik_turev.json
4. JSON içeriğini yapıştır
5. Commit
```

**Yöntem 2: Git CLI**
```bash
git clone https://github.com/YOUR_USERNAME/yks-soru-bankasi.git
cd yks-soru-bankasi/questions
echo '[...]' > matematik_turev.json
git add .
git commit -m "Matematik türev soruları eklendi"
git push
```

## 📊 Avantajlar

✅ **Tamamen ücretsiz** - GitHub public repo limitsiz
✅ **Basit** - Sadece JSON dosyaları
✅ **Versiyon kontrolü** - Her değişiklik kayıtlı
✅ **Herkese açık** - Tüm kullanıcılar erişebilir
✅ **Firebase gereksiz** - Ekstra config yok

## 🔄 Otomatik Yükleme (Gelecek)

Şu an manuel yükleme yapıyoruz. İsterseniz GitHub Actions ile otomatik yükleme ekleyebiliriz:

```yaml
# .github/workflows/auto-upload.yml
name: Auto Upload Questions
on:
  repository_dispatch:
    types: [upload-questions]
```

## 📝 JSON Format Örneği

```json
[
  {
    "id": "ai_1701234567890_0",
    "subjectId": "mat",
    "topic": "Türev",
    "questionText": "f(x) = x² + 3x + 2 fonksiyonunun türevi nedir?",
    "options": [
      "2x + 3",
      "x² + 3",
      "2x + 2",
      "x + 3",
      "2x"
    ],
    "correctAnswer": 0,
    "explanation": "f'(x) = 2x + 3 şeklinde türev alınır.",
    "difficulty": 3
  }
]
```

## 🛠️ Sorun Giderme

### "404 Not Found" hatası
- GitHub repo public mi?
- Dosya adı doğru mu? (örn: `matematik_turev.json`)
- GitHub username doğru mu?

### Sorular güncellenmiyor
- GitHub CDN cache'i temizlemek için 5 dakika bekleyin
- Veya URL'ye `?t=timestamp` parametresi ekleyin

## 🎯 Sonraki Adımlar

1. ✅ GitHub repo oluştur
2. ✅ `github_question_service.dart` içinde kullanıcı adını değiştir
3. ✅ İlk soruları yükle
4. ✅ Test et
5. 🚀 Paylaş!
