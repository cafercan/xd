# xd

`xd`, terminalde sık kullandığınız klasörlere kısa adlarla gitmenizi sağlar.
Kayıtlar terminal kapandıktan sonra da korunur.

Windows'ta PowerShell modülü, Linux/macOS'ta bash/zsh betiği olarak çalışır; iki sürümün
komutları aynıdır. Linux kurulumu için [Linux / macOS](#linux--macos) bölümüne bakın.

## Gereksinimler

- Windows PowerShell 5.1 veya PowerShell 7+
- Windows 10/11

## Kurulum

### GitHub Release üzerinden

1. [Son sürümü](../../releases/latest) açın ve **Source code (zip)** dosyasını indirin.
2. ZIP dosyasını bir klasöre çıkarın.
3. Çıkardığınız klasörde PowerShell açıp şu komutu çalıştırın:

```powershell
.\install.ps1
```

### Git ile

```powershell
git clone https://github.com/cafercan/xd.git
cd xd
.\install.ps1
```

### Betik çalıştırma izni

PowerShell betik çalıştırmayı engelliyorsa kullanıcı hesabınız için yerel betiklere izin
verip kurulumu yeniden çalıştırın:

```powershell
Set-ExecutionPolicy -Scope CurrentUser RemoteSigned
.\install.ps1
```

`Set-ExecutionPolicy` kurum politikası tarafından engellenirse sistem yöneticinizle
görüşmeniz gerekir. `xd` bir PowerShell modülü olduğu için yalnızca kurulum anında
`Bypass` kullanmak sonraki terminallerde yeterli olmaz.

Kurulumdan sonra açık terminallerinizi yeniden başlatın. Kurulumun yapıldığı terminalde
komut hemen kullanılabilir.

Kurulumu doğrulamak için:

```powershell
xd -help
```

## Kullanım

Bir klasörü kaydedin:

```powershell
xd -add GDRS D:\Workspaces\EWARM_FS\GDRS_SERIE\GDRS
```

İçinde bulunduğunuz klasörü doğrudan kaydetmek için aşağıdaki iki eşdeğer komuttan
birini kullanabilirsiniz:

```powershell
xd -atf GDMP
xd -pwd GDMP
```

`-atf`, "add this folder" ifadesinin kısaltmasıdır. `-atf` ve `-pwd` aynı işlemi
yapar; o anki klasörü verilen kısa adla kaydeder.

Ardından istediğiniz zaman klasöre gidin:

```powershell
xd GDRS
```

### cd gibi kullanım

`xd`'ye kayıtlı olmayan bir ad verirseniz `cd` gibi davranır; yanlışlıkla `cd` yerine
`xd` yazdığınızda da komut çalışır:

```powershell
xd ..                  # üst klasöre
xd src                 # bulunduğunuz klasördeki src'ye ("src" diye kayıt yoksa)
xd C:\Windows          # tam yola
xd ~                   # ev klasörüne
xd -                   # önceki klasöre (PowerShell 6.2+, bash, zsh)
```

Aynı ad hem kayıtlı hem bulunduğunuz klasörde varsa kayıt önce gelir; alt klasöre
gitmek için `xd .\src` yazın. Argümansız `xd` yardımı gösterir.

`Tab` tuşu `cd`'deki gibi tamamlar: `xd ` yazıp `Tab`'a bastığınızda önce kayıtlı adlar,
sonra klasörler gelir. `-o`, `-remove` gibi seçeneklerde yalnızca kayıtlı adlar önerilir.
`xd` ile gidilen klasörden `cd -` ile geri dönebilirsiniz.

Klasörü Windows Dosya Gezgini'nde açmak için:

```powershell
xd -o GDRS
```

`-o` ve `-open` aynı işi yapar; kayıtlı klasörü yeni bir Dosya Gezgini penceresinde
açar, bulunduğunuz konumu değiştirmez.

Diğer komutlar:

```powershell
xd -list
xd -remove GDRS
xd -help
```

Boşluk içeren yolları tırnak içine alın:

```powershell
xd -add proje "D:\Workspaces\Benim Projem"
```

Kısa adlar büyük/küçük harfe duyarlı değildir; `xd GDRS` ile `xd gdrs` aynıdır.
Kayıtlar `%LOCALAPPDATA%\xd\aliases.json` dosyasında tutulur.

## Kaldırma

```powershell
.\uninstall.ps1
```

Bu işlem kayıtlı klasörleri silmez. Kayıtları da silmek isterseniz
`%LOCALAPPDATA%\xd` klasörünü ayrıca kaldırabilirsiniz.

## Linux / macOS

Gereksinimler: bash veya zsh, `awk`. `xd -o` için `xdg-open` (Linux) ya da `open` (macOS).

### Kurulum

```bash
git clone https://github.com/cafercan/xd.git
cd xd
./install.sh
```

Betik `xd.sh` dosyasını `~/.local/share/xd/` altına kopyalar ve kabuğun başlangıç
dosyalarına onu yükleyen bir blok ekler:

- var olan `~/.bashrc` ve `~/.zshrc` dosyalarına;
- **macOS'ta** ayrıca `~/.zshrc`'ye (yeni bir Mac'te bu dosya yoktur, oluşturulur) ve
  bash için Terminal'in okuduğu `~/.bash_profile`'a (yoksa `~/.bash_login` ya da
  `~/.profile`'a);
- Linux'ta hiçbiri yoksa kullandığınız kabuğa göre `~/.zshrc` ya da `~/.bashrc`'ye.

Ardından yeni bir terminal açın ya da `source ~/.local/share/xd/xd.sh` çalıştırın.

Komutlar Windows sürümüyle aynıdır:

```bash
xd -add proje ~/Workspaces/proje
xd -atf proje          # veya: xd -pwd proje
xd proje
xd ..                  # kayıt yoksa cd gibi davranır
xd -o proje            # dosya yöneticisinde açar
xd -list
xd -remove proje
xd -help
```

Kayıtlı adlar, klasörler (`cd` gibi) ve seçenekler için `Tab` tamamlaması vardır. Kayıtlar
`~/.local/share/xd/aliases` dosyasında (`ad<TAB>yol` satırları) tutulur.

### Kaldırma

```bash
./uninstall.sh
```

Başlangıç dosyalarındaki bloğu ve betiği kaldırır; kayıtlı klasörler korunur.

## Test

Proje klasöründe:

```powershell
.\tests\xd.Tests.ps1
```

Linux / macOS:

```bash
bash tests/xd.test.sh        # veya: zsh tests/xd.test.sh
bash tests/install.test.sh   # kurulum / kaldırma betikleri
```

## Lisans

[MIT](LICENSE)
