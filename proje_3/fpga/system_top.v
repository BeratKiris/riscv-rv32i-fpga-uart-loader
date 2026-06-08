`timescale 1ns / 1ps

module system_top #(parameter SIMULATION = 0) (
    input wire clk,
    input wire reset_btn,
    input wire rx,
    output wire [3:0] leds
);

    wire rst_n = ~reset_btn;
    wire cpu_resetn;
    
    // İşlemci ve Bellek sinyalleri
    wire [31:0] mem_addr, mem_wdata, mem_rdata;
    wire [3:0]  mem_wstrb;
    wire        mem_valid, mem_ready;

    // BRAM ve Loader Sinyalleri
    wire [31:0] loader_addr, loader_data;
    wire loader_we;
    
    // UART Sinyalleri
    wire [7:0] rx_data_out;
    wire rx_data_ready;

    // MEMORY-MAPPED I/O VE READY MANTIĞI
    reg mem_ready_reg;
    assign mem_ready = mem_ready_reg;

    always @(posedge clk) begin
        if (!cpu_resetn) begin
            mem_ready_reg <= 0;
        end else begin
            // PicoRV32 için standart bus tepkisi:
            // mem_valid geldiği anda 1 cycle gecikmeyle mem_ready üret
            mem_ready_reg <= mem_valid && !mem_ready;
        end
    end

    // PicoRV32 Çekirdeği
    picorv32 cpu_inst (
        .clk(clk), .resetn(cpu_resetn), .mem_valid(mem_valid),
        .mem_instr(), .mem_ready(mem_ready), .mem_addr(mem_addr),
        .mem_wdata(mem_wdata), .mem_wstrb(mem_wstrb), .mem_rdata(mem_rdata)
    );

    // UART Alıcı
    uart_rx #(
        .CLK_FREQ(50000000),
        .BAUD_RATE(115200)
    ) uart_inst (
        .clk(clk),
        .rst_n(rst_n),
        .rx(rx),
        .data_out(rx_data_out),
        .data_ready(rx_data_ready)
    );

    // Loader FSM
    loader_fsm loader_inst (
        .clk(clk),
        .rst_n(rst_n),
        .rx_data(rx_data_out),
        .rx_ready(rx_data_ready),
        .bram_addr(loader_addr),
        .bram_wdata(loader_data),
        .bram_we(loader_we),
        .cpu_resetn(cpu_resetn)
    );

    // BRAM Bellek (Tek portlu, Loader/CPU mux ile paylaşılır)
    bram_dp #(
        .DATA_WIDTH(32),
        .ADDR_WIDTH(11)
    ) main_memory (
        .clk(clk),
        
        // Port A (Loader)
        .we_a(loader_we),
        .addr_a(loader_addr[12:2]),
        .din_a(loader_data),
        
        // Port B (PicoRV32)
        .we_b(mem_wstrb),
        .addr_b(mem_addr[12:2]),
        .din_b(mem_wdata),
        .dout_b(mem_rdata),
        
        // Kontrol: cpu_resetn=1 ise CPU aktif, 0 ise Loader aktif
        .cpu_active(cpu_resetn)
    );

    // Basit Memory-Mapped I/O (LED Çıkışı)
    reg [3:0] led_reg;
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            led_reg <= 4'b0000;
        end else if (mem_valid && mem_ready && (mem_wstrb != 0) && (mem_addr == 32'h0000_1000)) begin
            led_reg <= mem_wdata[3:0];
        end
    end
    assign leds = led_reg;

endmodule