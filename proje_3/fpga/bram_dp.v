module bram_dp #(parameter DATA_WIDTH = 32, parameter ADDR_WIDTH = 11)(
    input wire clk,
    
    // Port A (Loader Yazar)
    input wire we_a,
    input wire [ADDR_WIDTH-1:0] addr_a,
    input wire [DATA_WIDTH-1:0] din_a,
    
    // Port B (İşlemci Okur/Yazar)
    input wire [3:0] we_b,
    input wire [ADDR_WIDTH-1:0] addr_b,
    input wire [DATA_WIDTH-1:0] din_b,
    output reg [DATA_WIDTH-1:0] dout_b,
    
    // Kontrol: 0 = Loader aktif (Port A), 1 = CPU aktif (Port B)
    input wire cpu_active
);

    // Gowin DPB WRITE_MODE hatasini onlemek icin Single-Port BRAM kullaniyoruz.
    // Loader ve CPU ayni anda bellek erisimi yapmaz:
    //   - cpu_active=0 iken Loader yazar (CPU reset altinda)
    //   - cpu_active=1 iken CPU okur/yazar (Loader bos durur)

    // Mux cikislari
    wire                    mux_we;
    wire [ADDR_WIDTH-1:0]   mux_addr;
    wire [DATA_WIDTH-1:0]   mux_din;

    assign mux_we   = cpu_active ? (|we_b) : we_a;
    assign mux_addr = cpu_active ? addr_b  : addr_a;
    assign mux_din  = cpu_active ? din_b   : din_a;

    // Tek portlu BRAM - Gowin bunu SPB olarak sentezler, hata vermez
    reg [7:0] ram_0 [0:(1<<ADDR_WIDTH)-1];
    reg [7:0] ram_1 [0:(1<<ADDR_WIDTH)-1];
    reg [7:0] ram_2 [0:(1<<ADDR_WIDTH)-1];
    reg [7:0] ram_3 [0:(1<<ADDR_WIDTH)-1];

    always @(posedge clk) begin
        // Yazma
        if (mux_we) begin
            if (!cpu_active) begin
                // Loader: 32-bit tam yazma
                ram_0[mux_addr] <= mux_din[7:0];
                ram_1[mux_addr] <= mux_din[15:8];
                ram_2[mux_addr] <= mux_din[23:16];
                ram_3[mux_addr] <= mux_din[31:24];
            end else begin
                // CPU: Byte-enable yazma
                if (we_b[0]) ram_0[mux_addr] <= mux_din[7:0];
                if (we_b[1]) ram_1[mux_addr] <= mux_din[15:8];
                if (we_b[2]) ram_2[mux_addr] <= mux_din[23:16];
                if (we_b[3]) ram_3[mux_addr] <= mux_din[31:24];
            end
        end
        // Okuma (her zaman)
        dout_b <= {ram_3[mux_addr], ram_2[mux_addr], ram_1[mux_addr], ram_0[mux_addr]};
    end

endmodule