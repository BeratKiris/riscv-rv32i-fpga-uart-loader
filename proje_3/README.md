# PicoRV32 FPGA-based Loader Projesi

Bu depo, RISC-V mimarisine sahip PicoRV32 işlemcisi için FPGA tabanlı bir donanım/yazılım entegrasyon projesini barındırmaktadır. Projenin temel amacı, bilgisayardan (Host) derlenmiş RISC-V makine kodlarını UART protokolü üzerinden FPGA içindeki belleğe (BRAM) yükleyen ve ardından işlemciyi çalıştıran güvenilir bir Loader sistemi tasarlamaktır.

## 1. Arayüz ve Protokol Standartları

Host (Python) ve Target (FPGA) sistemlerinin birbiriyle tutarlı çalışabilmesi için belirlenen standartlar aşağıdadır:

### 1.1. Veri Formatı (.hex)
- RISC-V toolchain (Assembler & Linker) çıktısı olan `.hex` dosyaları, her satırda tek bir komut barındıracak şekilde sadeleştirilmiş metin formatındadır.
- Örnek format:
  ```
  00000013  // NOP veya basit ADDI komutu (32-bit hex)
  ```

### 1.2. Paket Yapısı
UART üzerinden her komut gönderilirken aşağıdaki 7 baytlık yapı (Frame) kullanılır:
`[START (1B)] + [LEN (1B)] + [ADDR (4B)] + [PAYLOAD (4B)] + [CHECKSUM (1B)]`

- **START:** `0xAA` (Paket başlangıç senkronizasyonu)
- **LEN:** `0x04` (Veri uzunluğu, bu yapıda daima 4 baytlık 1 komut)
- **ADDR:** Hedef BRAM adresi (Big-Endian formatında)
- **PAYLOAD:** 32-bitlik RISC-V talimatı (Little-Endian / Big-Endian kontrolü scriptte yapılır)
- **CHECKSUM:** Önceki baytların (LEN + ADDR + PAYLOAD) Modulo-256 toplamı.

### 1.3. Hata Kontrol Algoritması (Checksum)
UART iletişiminde yaşanabilecek olası bit hatalarını yakalamak için FPGA içinde maliyeti (LUT sayısı) en düşük olan **Modulo-256 Checksum** yöntemi seçilmiştir. Toplam değeri 8-bitlik bir registerda tutulur ve taşmalar (overflow) yoksayılır.

---

## 2. RACI Matrisi (İş Bölümü)

| Görev / Adım | Açıklama | A.XX (Donanım) | B.YY (Yazılım) | C.ZZ (Test) |
| --- | --- | :---: | :---: | :---: |
| **ADIM 1** | Arayüz Standartlarının Belirlenmesi | **A (Onaylayan)** | R (Sorumlu) | C (Danışılan) |
| **ADIM 2** | PC (Host) Yazılımı (Python UART Script) | C (Danışılan) | **R/A (Sorumlu/Onaylayan)** | C (Danışılan) |
| **ADIM 3** | FPGA UART Receiver Modülü | **R/A (Sorumlu/Onaylayan)** | C (Danışılan) | I (Bilgilendirilen) |
| **ADIM 4** | Loader FSM ve BRAM Entegrasyonu | **R/A (Sorumlu/Onaylayan)** | C (Danışılan) | C (Danışılan) |
| **ADIM 5** | Sistem Entegrasyonu (PicoRV32) | **A (Onaylayan)** | R (Sorumlu) | C (Danışılan) |
| **ADIM 6** | Assembly Test Senaryoları | C (Danışılan) | C (Danışılan) | **R/A (Sorumlu/Onaylayan)** |
| **ADIM 7** | Metrik Toplama ve Raporlama | C (Danışılan) | C (Danışılan) | **R/A (Sorumlu/Onaylayan)** |

* **R (Responsible):** İşi yapan.
* **A (Accountable):** Nihai onayı veren (Karar mercii).
* **C (Consulted):** Fikir danışılan.
* **I (Informed):** Sonuçlardan bilgilendirilen.
