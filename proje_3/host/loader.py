import serial
import time
import sys
import argparse

# Paket Parametreleri
START_BYTE = 0xAA
DATA_LEN = 0x04 # 4 byte (32-bit komut)

def calculate_checksum(data_bytes):
    """
    Modulo-256 Checksum hesabı.
    data_bytes: Start byte hariç paketin geri kalanı (LEN + ADDR + PAYLOAD)
    """
    total = sum(data_bytes)
    return total & 0xFF

def parse_hex_file(filepath):
    """
    Belirtilen hex dosyasından 32-bit komutları okur.
    Her satırda bir komut (örn: 00000013) beklenmektedir.
    """
    instructions = []
    try:
        with open(filepath, 'r') as f:
            for line in f:
                line = line.strip()
                if line and not line.startswith("//") and not line.startswith("#") and not line.startswith("@"):
                    # Hex stringi integere çevir
                    val = int(line[:8], 16)
                    instructions.append(val)
        return instructions
    except FileNotFoundError:
        print(f"Hata: {filepath} bulunamadı.")
        sys.exit(1)

def send_to_fpga(instructions, port, baud):
    """
    Talimatları paketleyip UART üzerinden gönderir.
    """
    try:
        ser = serial.Serial(port, baud, timeout=2)
        print(f"Port {port} başarıyla açıldı.")
    except Exception as e:
        print(f"Seri port hatası: {e}")
        return

    address = 0x00000000

    for i, inst in enumerate(instructions):
        # Parametrelerin byte dizilerine çevrilmesi
        len_byte = bytes([DATA_LEN])
        addr_bytes = address.to_bytes(4, byteorder='big') # Adres (Big Endian)
        inst_bytes = inst.to_bytes(4, byteorder='little') # Komut (RISC-V Little-Endian)
        
        # Checksum hesabı
        payload_for_chk = len_byte + addr_bytes + inst_bytes
        chk = calculate_checksum(payload_for_chk)
        chk_byte = bytes([chk])
        
        # Tam paket
        packet = bytes([START_BYTE]) + payload_for_chk + chk_byte
        
        print(f"[{address:08X}] Gönderiliyor: {packet.hex().upper()} | Komut: {inst:08X}")
        ser.write(packet)
        
        address += 4 # RISC-V bellek adresleri 4 bayt (1 kelime) artar
        time.sleep(0.01) # FPGA FSM'inin tepki süresi için küçük bir gecikme
        
    print("Yükleme tamamlandı.")
    
    # İşlemciyi başlatmak için özel BOOT paketi gönder
    # Örnek: Adres = 0xFFFFFFFF
    boot_addr = 0xFFFFFFFF
    boot_packet_payload = bytes([0x00]) + boot_addr.to_bytes(4, byteorder='big') + bytes(4)
    boot_chk = calculate_checksum(boot_packet_payload)
    boot_packet = bytes([START_BYTE]) + boot_packet_payload + bytes([boot_chk])
    
    print("BOOT (Reset iptali) sinyali gönderiliyor...")
    ser.write(boot_packet)
    
    ser.close()

if __name__ == "__main__":
    parser = argparse.ArgumentParser(description="PicoRV32 FPGA UART Loader")
    parser.add_argument("file", help="Yüklenecek .hex dosyası")
    parser.add_argument("--port", default="COM3", help="Seri port (örn: COM3 veya /dev/ttyUSB0)")
    parser.add_argument("--baud", type=int, default=115200, help="Baud rate (varsayılan: 115200)")
    
    args = parser.parse_args()
    
    insts = parse_hex_file(args.file)
    print(f"Toplam {len(insts)} komut okundu.")
    send_to_fpga(insts, args.port, args.baud)
