`timescale 1ns / 1ps

module loader_fsm (
    input wire clk,
    input wire rst_n,
    
    // UART Arayüzü
    input wire [7:0] rx_data,
    input wire rx_ready,
    
    // BRAM Arayüzü (Yazma Portu)
    output reg [31:0] bram_addr,
    output reg [31:0] bram_wdata,
    output reg bram_we,
    
    // İşlemci Kontrol Sinyali
    output reg cpu_resetn // 0: İşlemci durur (Loader yazar), 1: İşlemci çalışır
);

    // Durum Makinesi
    localparam WAIT_START = 3'b000;
    localparam GET_LEN = 3'b001;
    localparam GET_ADDR = 3'b010;
    localparam GET_DATA = 3'b011;
    localparam GET_CHK = 3'b100;
    localparam VERIFY = 3'b101;
    localparam WRITE_RAM = 3'b110;
    
    reg [2:0] state, next_state;
    
    reg [7:0] len_reg;
    reg [31:0] addr_reg;
    reg [31:0] data_reg;
    reg [7:0] chk_reg;
    
    reg [2:0] byte_count;
    reg [7:0] calc_chk; // Modulo-256 Checksum
    reg boot_flag; // Boot flag added
    
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state <= WAIT_START;
            bram_we <= 0;
            cpu_resetn <= 0; // Başlangıçta işlemci reset altında
            byte_count <= 0;
            calc_chk <= 0;
            boot_flag <= 0;
        end else begin
            bram_we <= 0; // Sadece ilgili durumda 1 olacak
            
            case (state)
                WAIT_START: begin
                    if (rx_ready && rx_data == 8'hAA) begin // Start Byte
                        state <= GET_LEN;
                        calc_chk <= 0;
                    end
                end
                
                GET_LEN: begin
                    if (rx_ready) begin
                        len_reg <= rx_data;
                        calc_chk <= calc_chk + rx_data;
                        byte_count <= 0;
                        state <= GET_ADDR;
                    end
                end
                
                GET_ADDR: begin
                    if (rx_ready) begin
                        // Big-Endian byte birleştirme (MSB first)
                        addr_reg <= {addr_reg[23:0], rx_data};
                        calc_chk <= calc_chk + rx_data;
                        
                        if (byte_count == 3) begin
                            byte_count <= 0;
                            // Eğer adres 0xFFFFFFFF ise BOOT (Yükleme tamamlandı)
                            if ({addr_reg[23:0], rx_data} == 32'hFFFFFFFF) begin
                                boot_flag <= 1;
                            end else begin
                                boot_flag <= 0;
                            end
                            state <= GET_DATA;
                        end else begin
                            byte_count <= byte_count + 1;
                        end
                    end
                end
                
                GET_DATA: begin
                    if (rx_ready) begin
                        // Little-Endian veri birleştirme (LSB first, RISC-V için)
                        // veya Python scriptten gelen sıraya göre (şu an Little-Endian varsayıldı)
                        data_reg <= {rx_data, data_reg[31:8]};
                        calc_chk <= calc_chk + rx_data;
                        
                        if (byte_count == 3) begin
                            state <= GET_CHK;
                        end else begin
                            byte_count <= byte_count + 1;
                        end
                    end
                end
                
                GET_CHK: begin
                    if (rx_ready) begin
                        chk_reg <= rx_data;
                        state <= VERIFY;
                    end
                end
                
                VERIFY: begin
                    if (chk_reg == calc_chk) begin
                        state <= WRITE_RAM;
                    end else begin
                        // Checksum hatalı, paketi yoksay
                        state <= WAIT_START;
                    end
                end
                
                WRITE_RAM: begin
                    if (boot_flag) begin
                        cpu_resetn <= 1; // İşlemciyi başlat
                    end else begin
                        bram_addr <= addr_reg;
                        bram_wdata <= data_reg;
                        bram_we <= 1'b1;
                    end
                    boot_flag <= 0;
                    state <= WAIT_START; // Bir sonraki paketi bekle
                end
                
                default: state <= WAIT_START;
            endcase
        end
    end

endmodule
