module top_vga_paint (
    input  wire       clk,        
    input  wire       rst,        
    input  wire       btn_clear,  
    inout  wire       ps2_clk,
    inout  wire       ps2_data,
    output wire       hsync,
    output wire       vsync,
    output reg  [3:0] vga_r,
    output reg  [3:0] vga_g,
    output reg  [3:0] vga_b
);

    wire       video_on;
    wire [9:0] px, py;

    vga_sync u_vga (
        .clk(clk), .rst(rst),
        .hsync(hsync), .vsync(vsync),
        .video_on(video_on),
        .pixel_x(px), .pixel_y(py)
    );

    wire signed [8:0] dx, dy;
    wire left_btn, right_btn, mouse_valid;

    ps2_mouse u_mouse (
        .clk(clk), .rst(rst),
        .ps2_clk(ps2_clk), .ps2_data(ps2_data),
        .dx(dx), .dy(dy),
        .left_btn(left_btn), .right_btn(right_btn),
        .mouse_valid(mouse_valid)
    );

    reg [9:0] mouse_x, mouse_y;
    wire signed [10:0] next_x = $signed({1'b0, mouse_x}) + dx;
    wire signed [10:0] next_y = $signed({1'b0, mouse_y}) - dy; 

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            mouse_x <= 10'd320;
            mouse_y <= 10'd240;
        end else if (mouse_valid) begin
            if (next_x < 0)        mouse_x <= 10'd0;
            else if (next_x > 639) mouse_x <= 10'd639;
            else                   mouse_x <= next_x[9:0];

            if (next_y < 0)        mouse_y <= 10'd0;
            else if (next_y > 479) mouse_y <= 10'd479;
            else                   mouse_y <= next_y[9:0];
        end
    end

    reg [2:0] current_color;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            current_color <= 3'b000; 
        end else if (left_btn && (mouse_y < 10'd40)) begin
            case (mouse_x / 10'd80)
                3'd0: current_color <= 3'b000; 
                3'd1: current_color <= 3'b100; 
                3'd2: current_color <= 3'b010; 
                3'd3: current_color <= 3'b001; 
                3'd4: current_color <= 3'b110; 
                3'd5: current_color <= 3'b011; 
                3'd6: current_color <= 3'b101; 
                3'd7: current_color <= 3'b111; 
            endcase
        end
    end

    reg        clearing;
    reg [16:0] clr_addr;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            clearing <= 1'b0;
            clr_addr <= 17'd0;
        end else if (btn_clear && !clearing) begin
            clearing <= 1'b1;
            clr_addr <= 17'd0;
        end else if (clearing) begin
            if (clr_addr == 17'd76799) begin
                clearing <= 1'b0;
                clr_addr <= 17'd0;
            end else begin
                clr_addr <= clr_addr + 1'b1;
            end
        end
    end

    wire [8:0] m_x_bram = mouse_x[9:1];
    wire [7:0] m_y_bram = mouse_y[8:1];
    wire [16:0] wr_addr_paint = m_y_bram * 17'd320 + m_x_bram;

    wire [8:0] px_bram = px[9:1];
    wire [7:0] py_bram = py[8:1];
    wire [16:0] rd_addr_vga = py_bram * 17'd320 + px_bram;

    wire       bram_we   = clearing ? 1'b1 : (left_btn && (mouse_y >= 10'd40));
    wire [16:0] bram_wa  = clearing ? clr_addr : wr_addr_paint;
    wire [2:0] bram_wd   = clearing ? 3'b111 : current_color;
    wire [2:0] bram_rd;

    paint_bram u_bram (
        .clk(clk),
        .we(bram_we),
        .wr_addr(bram_wa),
        .wr_data(bram_wd),
        .rd_addr(rd_addr_vga),
        .rd_data(bram_rd)
    );

    wire is_cursor = (px >= mouse_x) && (px < mouse_x + 10'd6) &&
                     (py >= mouse_y) && (py < mouse_y + 10'd6);

    reg [2:0] final_rgb;
    always @(*) begin
        if (is_cursor) begin
            final_rgb = 3'b000; 
        end else if (py < 10'd40) begin
            case (px / 10'd80)
                3'd0: final_rgb = 3'b000; 
                3'd1: final_rgb = 3'b100; 
                3'd2: final_rgb = 3'b010; 
                3'd3: final_rgb = 3'b001; 
                3'd4: final_rgb = 3'b110; 
                3'd5: final_rgb = 3'b011; 
                3'd6: final_rgb = 3'b101; 
                3'd7: final_rgb = 3'b111; 
            endcase
        end else begin
            final_rgb = bram_rd;
        end
    end

    always @(posedge clk) begin
        if (video_on) begin
            vga_r <= final_rgb[2] ? 4'hF : 4'h0;
            vga_g <= final_rgb[1] ? 4'hF : 4'h0;
            vga_b <= final_rgb[0] ? 4'hF : 4'h0;
        end else begin
            vga_r <= 4'h0;
            vga_g <= 4'h0;
            vga_b <= 4'h0;
        end
    end

endmodule