#!/usr/bin/env bash
# xd.sh testleri. Kullanim: bash tests/xd.test.sh  (veya: zsh tests/xd.test.sh)

test_root=$(mktemp -d)
trap 'rm -rf -- "$test_root"' EXIT
export XD_DATA_FILE="$test_root/data/aliases"
destination="$test_root/destination with space"
mkdir -p -- "$destination"
original_location=$PWD

. "$(cd -- "$(dirname -- "$0")/.." && pwd)/xd.sh"

fail() {
    printf 'HATA: %s\n' "$*" >&2
    exit 1
}

xd -add GDRS "$destination" >/dev/null || fail 'xd -add basarisiz.'
[ -f "$XD_DATA_FILE" ] || fail 'Kayit dosyasi olusturulmadi.'

xd gdrs || fail 'xd gdrs basarisiz.'
[ "$PWD" = "$destination" ] || fail 'xd kayitli klasore gecemedi.'

listed=$(xd -list)
[ "$(printf '%s\n' "$listed" | grep -c 'GDRS')" -eq 1 ] || fail 'xd -list beklenen kaydi dondurmedi.'

cd -- "$destination"
xd -atf GDMP >/dev/null || fail 'xd -atf basarisiz.'
xd -pwd GDMP2 >/dev/null || fail 'xd -pwd basarisiz.'

cd -- "$original_location"
xd gdmp && [ "$PWD" = "$destination" ] || fail 'xd -atf bulunulan klasoru kaydedemedi.'

cd -- "$original_location"
xd gdmp2 && [ "$PWD" = "$destination" ] || fail 'xd -pwd bulunulan klasoru kaydedemedi.'

xd -add gdrs "$test_root" >/dev/null || fail 'xd -add guncelleme basarisiz.'
[ "$(wc -l < "$XD_DATA_FILE")" -eq 3 ] || fail 'xd -add ayni adi iki kez kaydetti.'
[ "$(_xd_lookup GDRS)" = "$test_root" ] || fail 'xd -add kaydi guncellemedi.'

# Turkce yerel ayarda tolower('I') 'i' vermez; buyuk/kucuk harf eslemesi yine calismali
if locale -a 2>/dev/null | grep -qi '^tr_TR\.utf-\?8$'; then
    (
        export LC_ALL=tr_TR.UTF-8
        xd -add UIR "$destination" >/dev/null || fail 'xd -add UIR basarisiz.'
        [ "$(_xd_lookup uir)" = "$destination" ] || fail 'tr_TR yerel ayarinda uir, UIR kaydini bulamadi.'
        xd -add uir "$test_root" >/dev/null || fail 'xd -add uir guncellemesi basarisiz.'
        [ "$(grep -ci '^uir' "$XD_DATA_FILE")" -eq 1 ] || fail 'tr_TR yerel ayarinda UIR iki kez kaydedildi.'
        xd -remove uir >/dev/null || fail 'tr_TR yerel ayarinda xd -remove uir basarisiz.'
    ) || exit 1
fi

xd -o kayitli-olmayan-ad 2>/dev/null && fail 'xd -o bilinmeyen kayit icin hata vermedi.'
xd kayitli-olmayan-ad 2>/dev/null && fail 'xd bilinmeyen kayit icin hata vermedi.'
xd -add yok "$test_root/yok" 2>/dev/null && fail 'xd -add olmayan klasor icin hata vermedi.'

# Kayit yoksa cd gibi davranir
child="$test_root/alt klasor"
mkdir -p -- "$child" "$test_root/gdmp"
cd -- "$test_root"
xd 'alt klasor' && [ "$PWD" = "$child" ] || fail 'xd kayitsiz goreli klasore gecemedi.'
xd .. && [ "$PWD" = "$test_root" ] || fail 'xd .. ust klasore gecemedi.'
xd - >/dev/null && [ "$PWD" = "$child" ] || fail 'xd - onceki klasore donmedi.'
cd -- "$original_location"
xd "$child" && [ "$PWD" = "$child" ] || fail 'xd kayitsiz tam yola gecemedi.'

# Ayni adli alt klasor varken kayit once gelir
cd -- "$test_root"
xd gdmp && [ "$PWD" = "$destination" ] || fail 'xd kayitli adi ayni adli alt klasore tercih etmedi.'

xd | head -1 | grep -q '^Kullanim:' || fail 'Argumansiz xd yardimi gostermedi.'

# Tab tamamlama: kayitli adlar ve klasorler (bash)
if [ -n "${BASH_VERSION:-}" ]; then
    cd -- "$test_root"
    COMP_WORDS=(xd a); COMP_CWORD=1; _xd_complete
    case " ${COMPREPLY[*]} " in *' alt klasor '*) ;; *) fail "xd tamamlama klasoru onermedi: ${COMPREPLY[*]}" ;; esac
    COMP_WORDS=(xd g); COMP_CWORD=1; _xd_complete
    case " ${COMPREPLY[*]} " in *' gdrs '*) ;; *) fail "xd tamamlama kayitli adi onermedi: ${COMPREPLY[*]}" ;; esac
    case " ${COMPREPLY[*]} " in *' gdmp '*) ;; *) fail "xd tamamlama klasoru onermedi: ${COMPREPLY[*]}" ;; esac
fi
cd -- "$original_location"

xd -remove gdmp >/dev/null || fail 'xd -remove gdmp basarisiz.'
xd -remove gdmp2 >/dev/null || fail 'xd -remove gdmp2 basarisiz.'
xd -remove gdrs >/dev/null || fail 'xd -remove gdrs basarisiz.'
[ "$(xd -list)" = 'Henuz kayitli klasor yok.' ] || fail 'xd -remove kaydi silemedi.'

cd -- "$original_location"
echo 'Tum xd testleri basarili.'
