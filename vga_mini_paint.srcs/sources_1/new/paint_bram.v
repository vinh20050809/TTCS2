module paint_bram (
    input  wire       clk,
    input  wire       we,          
    input  wire [16:0] wr_addr,    
    input  wire [2:0]  wr_data,    
    input  wire [16:0] rd_addr,    
    output reg  [2:0]  rd_data     
);

    (* ram_style = "block" *) reg [2:0] mem [0:76799];

    integer i;
    initial begin
        for (i = 0; i < 76800; i = i + 1)
            mem[i] = 3'b111;
    end

    always @(posedge clk) begin
        if (we)
            mem[wr_addr] <= wr_data;
        rd_data <= mem[rd_addr];
    end

endmodule