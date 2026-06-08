## =======================================================================
# Test Program 1: Artan Sayaç (Döngü + GPIO LED Çıkışı)
# -----------------------------------------------------------------------
# Açıklama:
#   Bu program, 0'dan 15'e kadar sayan bir döngü içermektedir.
#   Her iterasyonda sayaç değeri LED GPIO adresine (0x1000) yazılarak
#   fiziksel/simülasyon LED çıkışında gözlemlenir.
#   Döngü 16 iterasyon (0..15) koşar, ardından son LED değeri 0xF kalır.
#
# GPIO LED Adresi: 0x00001000 (system_top.v içinde tanımlı)
# Beklenen Sonuç:  leds[3:0] = 4'b1111 (0xF) simülasyon bitişinde
# =======================================================================

.section .text
.global _start
_start:
    # -------------------------------------------------------------------
    # Register Tanımları:
    #   x1  = Dönüş adresi (fonksiyon çağrısı için)
    #   x5  = Sayaç (0..15)
    #   x6  = Döngü sınırı (16)
    #   x7  = GPIO LED adresi
    # -------------------------------------------------------------------

    li  x7, 0x1000          # GPIO LED adresi = 0x00001000
    li  x6, 16              # Döngü sınırı = 16
    li  x5, 0               # Sayaç = 0

sayac_dongusu:
    sw  x5, 0(x7)           # LED = sayac (GPIO yazma)
    addi x5, x5, 1          # sayac++
    bne x5, x6, sayac_dongusu  # sayac != 16 ise dön

    # Döngü bitti: sayaç 15'e ulaştı, son LED değeri 0xF
    # Fonksiyon çağrısı: toplama alt programını çağır
    li  x10, 7              # Argüman a: 7
    li  x11, 8              # Argüman b: 8
    jal x1, toplama_fonk    # toplama_fonk(7, 8) çağır, sonuç x12'de

    # Sonucu LED'e yaz (7+8 = 15 = 0xF, leds[3:0] = 4'b1111)
    sw  x12, 0(x7)          # LED = toplama sonucu

_son:
    j _son                  # Sonsuz döngüde bekle

# -------------------------------------------------------------------
# Alt Program: toplama_fonk
# Giriş:  x10 = a, x11 = b
# Çıkış:  x12 = a + b
# -------------------------------------------------------------------
toplama_fonk:
    add x12, x10, x11       # x12 = a + b
    ret                     # x1'e dön (jalr x0, x1, 0)
