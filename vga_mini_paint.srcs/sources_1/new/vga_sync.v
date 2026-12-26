module vga_sync (
    input  wire       clk,       
    input  wire       rst,       
    output reg        hsync,
    output reg        vsync,
    output wire       video_on,  
    output wire [9:0] pixel_x,   
    output wire [9:0] pixel_y    
);
    reg [1:0] clk_cnt;
    wire p_tick = (clk_cnt == 2'b11);

    always @(posedge clk or posedge rst) begin
        if (rst) clk_cnt <= 2'b00;
        else     clk_cnt <= clk_cnt + 1'b1;
    end

    
    reg [9:0] h_cnt, v_cnt;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            h_cnt <= 10'd0;
            v_cnt <= 10'd0;
        end else if (p_tick) begin
            if (h_cnt == 10'd799) begin
                h_cnt <= 10'd0;
                if (v_cnt == 10'd524)
                    v_cnt <= 10'd0;
                else
                    v_cnt <= v_cnt + 1'b1;
            end else begin
                h_cnt <= h_cnt + 1'b1;
            end
        end
    end

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            hsync <= 1'b1;
            vsync <= 1'b1;
        end else begin
            hsync <= ~((h_cnt >= 10'd656) && (h_cnt < 10'd752));
            vsync <= ~((v_cnt >= 10'd490) && (v_cnt < 10'd492));
        end
    end

    assign video_on = (h_cnt < 10'd640) && (v_cnt < 10'd480);
    assign pixel_x  = h_cnt;
    assign pixel_y  = v_cnt;

endmodule