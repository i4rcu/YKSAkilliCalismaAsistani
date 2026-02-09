# GitHub Token Oluşturma Rehberi

AI tarafından üretilen soruları otomatik olarak GitHub'a yüklemek için Personal Access Token (PAT) gereklidir.

## 🔑 Adım Adım Token Oluşturma

### 1. GitHub Ayarlarına Git

1. GitHub'da oturum açın
2. Sağ üst köşe → Profil fotoğrafı → **Settings**
3. Sol menüden en altta → **Developer settings**
4. **Personal access tokens** → **Tokens (classic)** → **Generate new token (classic)**

### 2. Token Ayarları

**Note (Token açıklaması):**
```
YKS Akilli Asistan - Soru Upload
```

**Expiration (Geçerlilik süresi):**
```
90 days (veya No expiration - süresiz)
```

**Select scopes (İzinler):**
```
✅ repo (Full control of private repositories)
   ✅ repo:status
   ✅ repo_deployment
   ✅ public_repo
   ✅ repo:invite
   ✅ security_events
```

### 3. Token'ı Kopyala

1. **Generate token** butonuna tıkla
2. Oluşan token'ı kopyala (örnek: `ghp_xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx`)
3. ⚠️ **ÖNEMLİ:** Bu token'ı bir yere kaydet, bir daha göremezsin!

### 4. Token'ı Uygulamaya Ekle

`lib/utils/api_keys.dart` dosyasını aç:

```dart
class ApiKeys {
  // GitHub Token'ı buraya yapıştır!
  static const String githubToken = 'ghp_xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx';
}
```

## 🚀 Kullanım

Token ekledikten sonra uygulama otomatik olarak:

1. AI'dan soru üretir
2. GitHub'a otomatik yükler
3. Tüm kullanıcılar anında erişebilir!

**Konsol çıktısı:**
```
🤖 AI'dan 10 yeni soru üretiliyor: Türev
📤 Yeni sorular GitHub'a yükleniyor...
📝 Mevcut dosya bulundu, güncellenecek...
✅ GitHub'a yüklendi: https://github.com/i4rcu/yks-soru-bankasi/blob/main/questions/mat.json
🎉 10 soru artık tüm kullanıcılar için mevcut!
```

## 🔒 Güvenlik

⚠️ **UYARI:** Token'ınızı kimseyle paylaşmayın!

### Token Güvenliği İçin:

1. **`.gitignore` kontrolü:**
   ```
   lib/utils/api_keys.dart
   ```
   Bu dosya Git'e commit edilmemeli!

2. **Public repo'da kod paylaşımı:**
   - `api_keys.dart` dosyasını asla commit etme
   - Token'ı environment variable olarak kullan (production için)

3. **Token süresi dolduğunda:**
   - GitHub Settings → Personal access tokens
   - Eski token'ı sil
   - Yeni token oluştur
   - `api_keys.dart` dosyasını güncelle

## 🛠️ Sorun Giderme

### "GitHub token ayarlanmamış" hatası
```
⚠️ GitHub token ayarlanmamış! api_keys.dart dosyasını düzenleyin.
```
**Çözüm:** Token'ı `api_keys.dart` dosyasına ekleyin.

### "401 Unauthorized" hatası
```
❌ GitHub upload hatası: 401
```
**Çözüm:** 
- Token geçerli mi kontrol edin
- Token'ın `repo` yetkisi var mı kontrol edin

### "403 Forbidden" hatası
```
❌ GitHub upload hatası: 403
```
**Çözüm:**
- Repository'ye yazma yetkiniz var mı?
- Repository adı doğru mu? (`i4rcu/yks-soru-bankasi`)

### "404 Not Found" hatası
```
❌ GitHub upload hatası: 404
```
**Çözüm:**
- Repository mevcut mu?
- `questions` klasörü oluşturulmuş mu?

## 📊 Rate Limit

GitHub API limitleri:
- **Authenticated:** 5000 istek/saat
- **Unauthenticated:** 60 istek/saat

Token kullanarak 5000 istek/saat hakkınız olur, bu da günde ~120K soru yüklemeye yeter!

## 🔄 Token Yenileme

Token süresi dolarsa:

1. GitHub → Settings → Developer settings → Personal access tokens
2. Eski token → **Delete**
3. **Generate new token** ile yeni token oluştur
4. `api_keys.dart` dosyasını güncelle
5. Uygulamayı yeniden başlat
