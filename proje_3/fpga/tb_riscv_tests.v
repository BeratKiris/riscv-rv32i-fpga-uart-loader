`timescale 1ns / 1ps

module tb_riscv_tests();

    // Sinyaller
    reg clk;
    reg resetn;
    
    // PicoRV32 Arayüz Sinyalleri
    wire        mem_valid;
    wire        mem_instr;
    reg         mem_ready;
    wire [31:0] mem_addr;
    wire [31:0] mem_wdata;
    wire [3:0]  mem_wstrb;
    wire [31:0] mem_rdata;

    // Bellek Sinyalleri
    wire [31:0] bram_rdata;
    wire bram_valid;

    // 50 MHz Saat Üretimi (20ns periyot)
    initial begin
        clk = 0;
        forever #10 clk = ~clk;
    end

    // PicoRV32 İşlemci Çekirdeği
    picorv32 cpu_inst (
        .clk         (clk),
        .resetn      (resetn),
        .mem_valid   (mem_valid),
        .mem_instr   (mem_instr),
        .mem_ready   (mem_ready),
        .mem_addr    (mem_addr),
        .mem_wdata   (mem_wdata),
        .mem_wstrb   (mem_wstrb),
        .mem_rdata   (mem_rdata)
    );

    // Dual-Port BRAM (Sadece B portunu işlemci için kullanıyoruz)
    bram_dp #(
        .DATA_WIDTH(32),
        .ADDR_WIDTH(10) // 4KB Bellek (1024x32)
    ) bram_inst (
        .clk(clk),
        // Port A (Kullanılmıyor)
        .we_a(1'b0),
        .addr_a(10'b0),
        .din_a(32'b0),
        
        // Port B (İşlemciye Bağlı)
        .we_b(|mem_wstrb && (mem_addr < 32'h00001000)),
        .addr_b(mem_addr[11:2]),
        .din_b(mem_wdata),
        .dout_b(bram_rdata)
    );

    // Bellek Ön Yüklemesi (Test Dosyasını Yükle)
    initial begin
        // test dosyasının hex formatında ve doğru konumda olduğundan emin olun
        $readmemh("../tests/resmi_test_B.hex", bram_inst.mem);
        $display("Bellek resmi_test_B.hex ile yuklendi.");
    end

    // Memory-Mapped I/O ve Ready Sinyali Mantığı
    assign mem_rdata = bram_rdata;

    always @(posedge clk) begin
        mem_ready <= 0;
        
        if (mem_valid && !mem_ready) begin
            mem_ready <= 1; // 1 cycle gecikmeyle cevap ver
            
            // GPIO Yazma İşlemi (Memory Mapped I/O) -> Adres 0x10000000
            // RISC-V mimari testleri sonuçları bu şekilde dışarı aktarabilir.
            if (mem_addr == 32'h10000000 && |mem_wstrb) begin
                if (mem_wdata == 32'h00000001) begin
                    $display("========================================");
                    $display("   [BASARILI] RISC-V TESTI GECTI!       ");
                    $display("========================================");
                end else begin
                    $display("========================================");
                    $display("   [HATA] RISC-V TESTI BASARISIZ!       ");
                    $display("   Hata Kodu: 0x%08X", mem_wdata);
                    $display("========================================");
                end
                #100;
                $finish; // Test bittiğinde simülasyonu sonlandır
            end
        end
    end

    // Başlangıç ve Zaman Aşımı (Timeout) Kontrolü
    initial begin
        $dumpfile("tb_riscv_tests_sim.vcd");
        $dumpvars(0, tb_riscv_tests);

        // İşlemciyi Resetle
        resetn = 0;
        #100;
        resetn = 1;
        $display("Islemci calismaya basladi...");

        // Sonsuz döngüye girmemesi için timeout
        #500000;
        $display("Zaman asimi (Timeout). Test bitmedi.");
        $finish;
    end

endmodule
