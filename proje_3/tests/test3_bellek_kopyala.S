## =======================================================================
# Test Program 3: Bellek Kopyalama ve Doğrulama (Döngü + Bellek I/O)
# -----------------------------------------------------------------------
# Açıklama:
#   Bu program, bellekteki 4 kelimelik bir diziyi farklı bir adrese kopyalar,
#   ardından kopyayı doğrular. Doğrulama başarılıysa LED = 0xA (başarı),
#   hata varsa LED = 0xE (hata) değerini alır.
#
#   Kaynak Dizi (0x100): 0x0A, 0x0B, 0x0C, 0x0D
#   Hedef Adres  (0x200): Kopyalanacak alan
#
# GPIO LED Adresi: 0x00001000 (system_top.v içinde tanımlı)
# Beklenen Sonuç:  leds[3:0] = 4'b1010 (0xA = başarı kodu)
# =======================================================================

.section .text
.global _start
_start:
    # -------------------------------------------------------------------
    # Register Tanımları:
    #   x1  = Dönüş adresi (jal için)
    #   x5  = Kaynak adres
    #   x6  = Hedef adres
    #   x7  = GPIO LED adresi
    #   x8  = Döngü sayacı
    #   x9  = Döngü sınırı (4 kelime)
    #   x10 = Geçici veri
    # -------------------------------------------------------------------

    li  x7, 0x1000          # GPIO LED adresi = 0x00001000

    # Başlangıç: LED = 0x0 (sıfırla)
    li  x5, 0
    sw  x5, 0(x7)           # LED = 0x0

    # Kaynak veriyi RAM'e yaz (0x100 adresinden başlayarak)
    li  x5, 0x100           # Kaynak adres = 0x100
    li  x10, 0x0A           # Veri[0]
    sw  x10, 0(x5)
    li  x10, 0x0B           # Veri[1]
    sw  x10, 4(x5)
    li  x10, 0x0C           # Veri[2]
    sw  x10, 8(x5)
    li  x10, 0x0D           # Veri[3]
    sw  x10, 12(x5)

    # Kopyalama fonksiyonunu çağır
    li  x10, 0x100          # Kaynak adres argümanı
    li  x11, 0x200          # Hedef adres argümanı
    li  x12, 4              # Kelime sayısı argümanı
    jal x1, kopyala_fonk    # kopyala_fonk(src, dst, len)

    # Doğrulama fonksiyonunu çağır
    li  x10, 0x100          # Kaynak adres argümanı
    li  x11, 0x200          # Hedef adres argümanı
    li  x12, 4              # Kelime sayısı argümanı
    jal x1, dogrula_fonk    # dogrula_fonk(src, dst, len) → x13 = 0:OK, 1:FAIL

    # Sonucu LED'e yaz
    li  x5, 0x1000
    beq x13, x0, basari     # x13 == 0 → başarı
    li  x6, 0xE             # Hata kodu
    sw  x6, 0(x5)           # LED = 0xE
    j   _son

basari:
    li  x6, 0xA             # Başarı kodu
    sw  x6, 0(x5)           # LED = 0xA

_son:
    j _son                  # Sonsuz döngüde bekle

# -------------------------------------------------------------------
# Alt Program: kopyala_fonk
# Giriş:  x10 = kaynak adres, x11 = hedef adres, x12 = kelime sayısı
# Çıkış:  (yok - bellek kopyalanır)
# -------------------------------------------------------------------
kopyala_fonk:
    li  x20, 0              # Sayaç = 0
kopya_dongu:
    beq x20, x12, kopya_bitti      # sayaç == len → çık
    slli x21, x20, 2               # offset = sayaç * 4
    add  x22, x10, x21             # src_ptr = kaynak + offset
    add  x23, x11, x21             # dst_ptr = hedef + offset
    lw   x24, 0(x22)               # değer = MEM[src_ptr]
    sw   x24, 0(x23)               # MEM[dst_ptr] = değer
    addi x20, x20, 1               # sayaç++
    j    kopya_dongu
kopya_bitti:
    ret

# -------------------------------------------------------------------
# Alt Program: dogrula_fonk
# Giriş:  x10 = kaynak adres, x11 = hedef adres, x12 = kelime sayısı
# Çıkış:  x13 = 0 (başarı), 1 (hata)
# -------------------------------------------------------------------
dogrula_fonk:
    li  x13, 0              # Sonuç = başarı (varsayılan)
    li  x20, 0              # Sayaç = 0
dogru_dongu:
    beq x20, x12, dogru_bitti      # sayaç == len → çık
    slli x21, x20, 2               # offset = sayaç * 4
    add  x22, x10, x21             # src_ptr
    add  x23, x11, x21             # dst_ptr
    lw   x24, 0(x22)               # src_val
    lw   x25, 0(x23)               # dst_val
    bne  x24, x25, dogru_hata      # src != dst → hata
    addi x20, x20, 1               # sayaç++
    j    dogru_dongu
dogru_hata:
    li  x13, 1              # Hata kodu = 1
dogru_bitti:
    ret
