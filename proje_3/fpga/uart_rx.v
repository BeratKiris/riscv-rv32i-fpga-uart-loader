`timescale 1ns / 1ps

module uart_rx #(
    parameter CLK_FREQ = 50000000, // 50 MHz
    parameter BAUD_RATE = 115200
)(
    input wire clk,
    input wire rst_n,
    input wire rx,
    output reg [7:0] data_out,
    output reg data_ready
);

    localparam CLOCKS_PER_BIT = CLK_FREQ / BAUD_RATE;
    
    // FSM Durumları
    localparam IDLE = 3'b000;
    localparam START_BIT = 3'b001;
    localparam DATA_BITS = 3'b010;
    localparam STOP_BIT = 3'b011;
    localparam CLEANUP = 3'b100;
    
    reg [2:0] state = IDLE;
    reg [15:0] clk_count = 0;
    reg [2:0] bit_index = 0;
    reg [7:0] shift_reg = 0;
    
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state <= IDLE;
            clk_count <= 0;
            bit_index <= 0;
            shift_reg <= 0;
            data_out <= 0;
            data_ready <= 0;
        end else begin
            case (state)
                IDLE: begin
                    data_ready <= 0;
                    clk_count <= 0;
                    bit_index <= 0;
                    if (rx == 1'b0) begin // Start bit algılandı
                        state <= START_BIT;
                    end
                end
                
                START_BIT: begin
                    if (clk_count == (CLOCKS_PER_BIT / 2)) begin
                        if (rx == 1'b0) begin // Start biti doğrulandı
                            clk_count <= 0;
                            state <= DATA_BITS;
                        end else begin
                            state <= IDLE; // Hatalı algılama
                        end
                    end else begin
                        clk_count <= clk_count + 1;
                    end
                end
                
                DATA_BITS: begin
                    if (clk_count < CLOCKS_PER_BIT - 1) begin
                        clk_count <= clk_count + 1;
                    end else begin
                        clk_count <= 0;
                        shift_reg[bit_index] <= rx; // LSB First
                        
                        if (bit_index < 7) begin
                            bit_index <= bit_index + 1;
                        end else begin
                            bit_index <= 0;
                            state <= STOP_BIT;
                        end
                    end
                end
                
                STOP_BIT: begin
                    if (clk_count < CLOCKS_PER_BIT - 1) begin
                        clk_count <= clk_count + 1;
                    end else begin
                        clk_count <= 0;
                        if (rx == 1'b1) begin // Doğru stop biti
                            data_out <= shift_reg;
                            data_ready <= 1'b1;
                        end
                        state <= CLEANUP;
                    end
                end
                
                CLEANUP: begin
                    data_ready <= 1'b0;
                    state <= IDLE;
                end
                
                default: state <= IDLE;
            endcase
        end
    end

endmodule
