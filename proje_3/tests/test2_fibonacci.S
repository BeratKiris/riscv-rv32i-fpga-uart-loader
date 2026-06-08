## =======================================================================
# Test Program 2: Fibonacci Hesabı (Özyinelemesiz, Döngü + Fonksiyon)
# -----------------------------------------------------------------------
# Açıklama:
#   Bu program, 8. Fibonacci sayısını (F(8) = 21 = 0x15) hesaplar.
#   Hesaplama, bir alt fonksiyon (fibonacci_fonk) içinde döngüyle yapılır.
#   Sonuç LED GPIO adresine yazılır.
#   Fibonacci dizisi: 0,1,1,2,3,5,8,13,21 → F(8) = 21
#
# GPIO LED Adresi: 0x00001000 (system_top.v içinde tanımlı)
# Beklenen Sonuç:  leds[3:0] = 4'b0101 (21 = 0x15, alt 4 bit = 0x5)
# =======================================================================

.section .text
.global _start
_start:
    # -------------------------------------------------------------------
    # Register Tanımları:
    #   x1  = Dönüş adresi
    #   x10 = Fonksiyon argümanı: N (kaçıncı Fibonacci sayısı)
    #   x11 = Fonksiyon dönüş değeri: F(N)
    #   x7  = GPIO LED adresi
    # -------------------------------------------------------------------

    li  x7, 0x1000          # GPIO LED adresi = 0x00001000

    # Önce hata göstergesi: LED = 0xE (hesap başlamadan hata kodu)
    li  x5, 0xE
    sw  x5, 0(x7)           # LED = 0xE (başlıyor)

    # Fibonacci fonksiyonunu çağır: F(8) hesapla
    li  x10, 8              # Argüman: N = 8
    jal x1, fibonacci_fonk  # fibonacci_fonk(8) çağır

    # Sonucu LED'e yaz
    sw  x11, 0(x7)          # LED = F(8) = 21, alt 4 bit = 0x5

_son:
    j _son                  # Sonsuz döngüde bekle

# -------------------------------------------------------------------
# Alt Program: fibonacci_fonk (Döngüsel - Özyinelemesiz)
# Giriş:  x10 = N
# Çıkış:  x11 = F(N)
# Kullandığı Registerlar: x20 (önceki), x21 (şimdiki), x22 (geçici), x23 (sayaç)
# -------------------------------------------------------------------
fibonacci_fonk:
    # Özel register kaydetme (x1 = dönüş adresi, çağıran kurtarır)
    # Bu fonksiyon jal kullanmaz, register'ı bozmaz

    li  x20, 0              # F(0) = 0  (önceki)
    li  x21, 1              # F(1) = 1  (şimdiki)
    li  x23, 1              # Sayaç = 1

    # N == 0 özel durumu
    beq x10, x0, fib_sifir # N == 0 ise doğrudan 0 dön

fib_dongu:
    beq x23, x10, fib_bitti # sayaç == N ise çık
    add x22, x20, x21       # geçici = önceki + şimdiki
    mv  x20, x21            # önceki = şimdiki
    mv  x21, x22            # şimdiki = geçici
    addi x23, x23, 1        # sayaç++
    j   fib_dongu

fib_bitti:
    mv  x11, x21            # Dönüş değeri = şimdiki
    ret

fib_sifir:
    li  x11, 0              # F(0) = 0
    ret
