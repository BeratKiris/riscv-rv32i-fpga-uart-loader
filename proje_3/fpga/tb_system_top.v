`timescale 1ns / 1ps

module tb_system_top();

    // Sinyaller
    reg clk;
    reg reset_btn;
    reg rx;
    wire [3:0] leds;

    // Test edilecek modülü çağır
    system_top #(
        .SIMULATION(1)
    ) uut (
        .clk(clk),
        .reset_btn(reset_btn),
        .rx(rx),
        .leds(leds)
    );

    // Saat Üretici (50MHz -> 20ns periyot)
    initial begin
        clk = 0; 
        forever #10 clk = ~clk; 
    end

    // UART Gönderim Görevi
    task send_uart_byte(input [7:0] data_byte);
        integer i;
        begin
            rx = 0; // Start bit
            #(8680); // 1 bit period (50MHz / 115200 = 434 clock = 8680ns)
            for (i = 0; i < 8; i = i + 1) begin
                rx = data_byte[i];
                #(8680);
            end
            rx = 1; // Stop bit
            #(8680);
        end
    endtask

    task send_packet(input [31:0] addr, input [31:0] data);
        reg [7:0] chk;
        begin
            // Modulo-256 Checksum hesabı (len + addr + data)
            chk = 8'h04 + addr[31:24] + addr[23:16] + addr[15:8] + addr[7:0] + data[7:0] + data[15:8] + data[23:16] + data[31:24];
            
            send_uart_byte(8'hAA); // Start
            send_uart_byte(8'h04); // Len
            // Addr (Big Endian)
            send_uart_byte(addr[31:24]);
            send_uart_byte(addr[23:16]);
            send_uart_byte(addr[15:8]);
            send_uart_byte(addr[7:0]);
            // Data (Little Endian)
            send_uart_byte(data[7:0]);
            send_uart_byte(data[15:8]);
            send_uart_byte(data[23:16]);
            send_uart_byte(data[31:24]);
            // Checksum
            send_uart_byte(chk);
            
            #1000; // Paket arası bekleme
        end
    endtask

    task send_boot;
        reg [7:0] chk;
        begin
            chk = 8'h00 + 8'hFF + 8'hFF + 8'hFF + 8'hFF + 8'h00 + 8'h00 + 8'h00 + 8'h00;
            send_uart_byte(8'hAA); // Start
            send_uart_byte(8'h00); // Len (Boot packet from python sends 0)
            send_uart_byte(8'hFF);
            send_uart_byte(8'hFF);
            send_uart_byte(8'hFF);
            send_uart_byte(8'hFF);
            send_uart_byte(8'h00);
            send_uart_byte(8'h00);
            send_uart_byte(8'h00);
            send_uart_byte(8'h00);
            send_uart_byte(chk);
        end
    endtask

    // Hex dosyasından okuyup gönderme
    reg [31:0] inst_mem [0:1023];
    integer num_insts;
    integer i;

    // Resmi Test Senaryosu İçin Testbench
    initial begin
        // Simülasyon grafiklerini kaydet
        $dumpfile("system_top_sim.vcd");
        $dumpvars(0, tb_system_top);

        // --- RESET SEKANSI ---
        rx = 1;
        reset_btn = 0; 
        #100;
        reset_btn = 1; // Reset basılı
        #100;
        reset_btn = 0; // Reset bırak
        #100;
        
        $display("Resmi test senaryosu UART uzerinden baslatiliyor...");
        
        // Hex dosyasını oku (Adres ve komut dizisi olarak varsayıyoruz, 
        // gerçekte parse logic gerekebilir ama biz doğrudan hex okuyacağız)
        // Not: test1_toplama_sayac.hex dosyasının başındaki @... satırını readmemh destekler.
        $readmemh("test1_toplama_sayac.hex", inst_mem);
        
        // Boş olmayan instructionları gönder
        for (i = 0; i < 15; i = i + 1) begin
            if (inst_mem[i] !== 32'hxxxxxxxx) begin
                send_packet(i * 4, inst_mem[i]);
            end
        end
        
        $display("Uygulama yuklendi. Boot sinyali gonderiliyor...");
        send_boot();
        
        $display("İslemcinin calismasi bekleniyor...");
        // İşlemcinin testi koşturması için yeterli zaman
        #5000000; 
        
        $display("Simulasyon tamamlandi.");
        $finish; 
    end 

endmodule