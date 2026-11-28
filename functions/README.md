# Unreel Cloud Functions

Firebase projesi `orvion-unreel`, her şey `us-central1`. Bağlayıcı spec: `docs/backend-contract.md`.
Komutların hepsi `functions/` klasöründen çalışır (deploy hariç, o kök klasörden de olur).

## Fonksiyonlar

| Ad | Tür | Ne yapar |
|---|---|---|
| `generateReel` | callable | Text-to-video. `model`: `auto` (varsayılan, şimdilik H3 Max, 96 coin) veya 12 modelden biri (36–573 coin, liste `docs/backend-contract.md` "Reel models"). Tek seferde bir üretim |
| `castSpell` | callable | Fotoğraf + spell kartı → image-to-video (96 coin) |
| `startLive` / `sendLivePrompt` / `endLive` | callable | Endless Live: başlat, ücretli prompt, host bitirir (iade). Demo live'da prompt fal'sız, anında cevaplanır |
| `deleteMyAccount` | callable | Kullanıcının tüm verisi + auth hesabı |
| `mockPurchaseCoins` / `mockPurchaseUnreelPlus` / `mockCancelUnreelPlus` | callable | Sahte satın alma (`ALLOW_MOCK_PURCHASES=true` iken) |
| `falWebhook` | HTTPS | fal sonucu → post hazır / live klibi hazır, hata olursa iade |
| `liveSlotTask` | Cloud Tasks | Live klibini slot başlamadan hemen önce üretir, live'ı bitirir |
| `checkStuckGenerations` | 10 dk'da bir | Takılan üretimleri fal'a sorar, 30 dk sonra hata + iade |
| `onFollow*`, `onLike*`, `onComment*`, `onLiveViewer*`, `onPostDeleted` | Firestore trigger | Sayaçlar, takipçi aynası, bildirimler, silinen postun dosyaları |

## 1. Bir kerelik kurulum

1. **Blaze planı:** https://console.firebase.google.com/project/orvion-unreel/usage/details → *Modify plan* → Blaze.
2. **Storage:** Console → Storage → *Get started* → `us-central1`. Varsayılan bucket `orvion-unreel.firebasestorage.app` oluşur (seed ve storage rules için şart).
3. **CLI:** global `firebase-tools` 14.1.0, firebase-functions v7'yi emulator'da çalıştıramıyor. Güncelle:
   ```sh
   npm i -g firebase-tools@latest
   firebase login
   ```
   (Güncellemek istemezsen `functions/` içinden `npx firebase ...` aynı işi görür; proje 15.37.0'ı devDependency olarak taşıyor.)
4. **Paketler:** `cd functions && npm install`
5. **Secret'lar** (değerleri sen yazarsın, hiçbir dosyaya girmez):
   ```sh
   firebase functions:secrets:set FAL_API_KEY --project orvion-unreel
   firebase functions:secrets:set FAL_WEBHOOK_SECRET --project orvion-unreel
   ```
   Webhook secret için rastgele bir değer üret (`openssl rand -hex 32`) ve sorulunca yapıştır.

## 2. Deploy

```sh
firebase deploy --only firestore:rules,firestore:indexes,storage --project orvion-unreel
firebase deploy --only functions --project orvion-unreel
```

- İlk functions deploy'u şu API'leri açar: Cloud Functions, Cloud Build, Artifact Registry, Cloud Run, Eventarc, Pub/Sub, Cloud Scheduler (`checkStuckGenerations`), Cloud Tasks (`liveSlotTask` kuyruğu), Secret Manager. API açıldıktan hemen sonra hata verirse birkaç dakika bekleyip tekrar çalıştır.
- `ALLOW_MOCK_PURCHASES` değeri `functions/.env` içinde (`true`). Kapatmak için `false` yap ve functions'ı tekrar deploy et.
- Webhook adresi: `https://us-central1-orvion-unreel.cloudfunctions.net/falWebhook?secret=…` (kod kendisi kurar).
- Index'ler birkaç dakikada hazır olur; o sürede feed sorgusu "index building" hatası verebilir.

### PERMISSION_DENIED görürsen

Yeni projelerde varsayılan servis hesabına otomatik rol verilmeyebiliyor. Hata loglarında `PERMISSION_DENIED` (Cloud Tasks enqueue, Firestore, Storage, Auth) görürsen proje numarasını bul ve rolleri ver:

```sh
PN=$(gcloud projects describe orvion-unreel --format='value(projectNumber)')
SA="$PN-compute@developer.gserviceaccount.com"
for ROLE in roles/cloudtasks.enqueuer roles/iam.serviceAccountUser roles/run.invoker roles/datastore.user roles/storage.objectAdmin roles/firebaseauth.admin; do
  gcloud projects add-iam-policy-binding orvion-unreel --member="serviceAccount:$SA" --role="$ROLE"
done
```

## 3. Demo içerik (seed)

10 demo kullanıcı, 24 post, 8 spell kategorisi (38 kart) ve bir **demo live** (`lives/seed_demo_live`, kai.creates, H3 Max, 1 yıl açık (uygulamada 3 saatlik dönen sayaç), 24 klip döngüsü, ~12 yorum). Medya `seed/…` altına yüklenir, her şey `isSeed: true`. Demo live her seed'de yeniden kurulur (`startedAt = şimdi`) ve bir yıl boyunca bitmez; sunumdan önce bir kez `npm run seed` yeterli. Demo live fal çağırmaz: prompt'lar anahtar kelimeyle seed sahnelerinden birine eşlenip hemen hazır klip olarak yazılır (coin yine düşer, mock coin).

```sh
gcloud auth application-default login   # bir kere
npm run seed                             # orvion-unreel'e yazar
npm run seed:wipe                        # isSeed == true olan her şeyi siler
npm run demo-account                     # ortak demo hesabı (demo@unreel.test) 1.000 coin'e sıfırlar
npm run dev-account                      # tester hesabı dev@unreel.test, şifre ../env.json'a
```

## 4. Emulator (yerel, ücretsiz, fal çağrısı yok)

```sh
# Terminal 1: tüm emulator'lar; veri ../.emulator-data içinde kalır (çıkarken kaydeder, açarken yükler)
npm run emulators

# Terminal 2: ilk seferde demo içerik + test girişi
npm run seed:emulator
npm run smoke            # isteğe bağlı: uçtan uca kontrol (~1 dk)

# Uygulama (iOS simulator)
cd .. && flutter run --dart-define=USE_FIREBASE_EMULATOR=true
# İstersen açılışta test hesabıyla otomatik giriş (sadece emulator modunda çalışır):
#   --dart-define=EMULATOR_TEST_LOGIN=tester@unreel.test:unreel-emulator-only
```

- UI: http://127.0.0.1:4000. Sıfırlamak için emulator'ları kapat, `rm -rf ../.emulator-data`, tekrar başlat ve seed'le.
- Emulator proje id'si `orvion-unreel` (uygulamanın `firebase_options` değeriyle aynı olmalı). Veri yerelde kalır; secret'lar otomatik oluşan `functions/.secret.local` içindeki sahte değerlerdir, gerçek Secret Manager'a gidilmez.
- **Sahte fal:** `functions/.env.local` içindeki `FAKE_FAL=1` sadece emulator'da okunur. fal'a hiç istek gitmez; iş ~6 sn (reel/spell) veya ~2 sn (live klibi) sonra seed videolarından biriyle, webhook'la aynı kod yolundan tamamlanır. Prompt'a `FAKE_FAL_ERROR` yazarsan hata + iade yolu denenir. Emulator'da `FAKE_FAL` kapalıysa fal çağrısı hata verir; deploy edilen kodda bu mod açılamaz.
- Test girişi: `tester@unreel.test` (şifre `scripts/seed.ts` içindeki `TEST_USER`), 5.000 coin.
- Videolar `http://127.0.0.1:9199/...` adresinden gelir: sadece simulator'da çalışır ve iOS tarafında yerel HTTP izni (ATS) gerekir.
- Cloud Tasks emulator'ı `scheduleTime`'ı yok sayıyor; fonksiyonlar emulator'da görevi kendileri bekletip gerçek slot zamanlamasını korur.
- Başka proje id'siyle denemek için: `EMULATOR_PROJECT=demo-unreel npm run emulators` (seed/smoke'ta da aynı değişken).

## 5. Testler

```sh
npm test          # Firestore rules testleri + unit testler (emulator, demo-unreel)
npm run test:unit # sadece unit (fiyatlar, prompt'lar, fal parse)
npm run build     # tsc
```

## Notlar

- Fiyatlar `src/pricing.ts` (sunucu tek doğru kaynak): reel/spell 96, live klibi H3 Max 60 / FLUX 3 Max 203 coin. Kâr payı `MARGIN = 0`.
- Live klipleri slot başlamadan `leadSeconds` önce üretilir (H3 10 sn, FLUX 20 sn). fal bundan yavaşsa klip geç gelir, uygulama son hazır klibi döndürür; gerekirse `src/pricing.ts` içinde artır.
- Loglar: `npm run logs` veya Console → Functions.
