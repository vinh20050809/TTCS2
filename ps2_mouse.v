module ps2_mouse (
    input  wire       clk,         
    input  wire       rst,
    inout  wire       ps2_clk,
    inout  wire       ps2_data,
    output reg signed [8:0] dx,    
    output reg signed [8:0] dy,    
    output reg        left_btn,    
    output reg        right_btn,   
    output reg        mouse_valid  
);

    reg [7:0] clk_filter;
    reg       ps2c_reg, ps2c_prev;
    wire      fall_edge;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            clk_filter <= 8'hFF;
            ps2c_reg   <= 1'b1;
            ps2c_prev  <= 1'b1;
        end else begin
            clk_filter <= {ps2_clk, clk_filter[7:1]};
            if (clk_filter == 8'hFF)      ps2c_reg <= 1'b1;
            else if (clk_filter == 8'h00) ps2c_reg <= 1'b0;
            ps2c_prev <= ps2c_reg;
        end
    end
    assign fall_edge = ps2c_prev & ~ps2c_reg;

    reg ps2c_out, ps2d_out;
    reg tri_c, tri_d;
    assign ps2_clk  = tri_c ? ps2c_out : 1'bz;
    assign ps2_data = tri_d ? ps2d_out : 1'bz;

    localparam [2:0]
        ST_INIT_LOW = 3'd0, 
        ST_INIT_RTS = 3'd1, 
        ST_TX_BYTE  = 3'd2, 
        ST_TX_ACK   = 3'd3, 
        ST_RX_WAIT  = 3'd4, 
        ST_RX_DATA  = 3'd5; 

    reg [2:0]  state;
    reg [15:0] timer;
    reg [10:0] shift_reg;
    reg [3:0]  bit_cnt;
    reg [1:0]  byte_cnt;
    reg [7:0]  b0, b1, b2;

    localparam [9:0] CMD_F4 = {1'b0, 8'hF4, 1'b0}; 

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            state       <= ST_INIT_LOW;
            timer       <= 16'd0;
            tri_c       <= 1'b0;
            tri_d       <= 1'b0;
            ps2c_out    <= 1'b1;
            ps2d_out    <= 1'b1;
            bit_cnt     <= 4'd0;
            byte_cnt    <= 2'd0;
            mouse_valid <= 1'b0;
            dx          <= 9'd0;
            dy          <= 9'd0;
            left_btn    <= 1'b0;
            right_btn   <= 1'b0;
        end else begin
            mouse_valid <= 1'b0;
            case (state)
                ST_INIT_LOW: begin
                    tri_c    <= 1'b1;
                    ps2c_out <= 1'b0; 
                    tri_d    <= 1'b0;
                    if (timer == 16'd12000) begin 
                        timer <= 16'd0;
                        state <= ST_INIT_RTS;
                    end else begin
                        timer <= timer + 1'b1;
                    end
                end

                ST_INIT_RTS: begin
                    tri_d     <= 1'b1;
                    ps2d_out  <= 1'b0; 
                    tri_c     <= 1'b0; 
                    shift_reg <= {1'b1, 1'b0, 8'hF4, 1'b0}; 
                    bit_cnt   <= 4'd0;
                    state     <= ST_TX_BYTE;
                end

                ST_TX_BYTE: begin
                    if (fall_edge) begin
                        bit_cnt   <= bit_cnt + 1'b1;
                        shift_reg <= {1'b1, shift_reg[10:1]};
                        ps2d_out  <= shift_reg[1];
                        if (bit_cnt == 4'd9) begin
                            tri_d <= 1'b0; 
                            state <= ST_TX_ACK;
                        end
                    end
                end

                ST_TX_ACK: begin
                    if (fall_edge) begin
                        state    <= ST_RX_DATA;
                        bit_cnt  <= 4'd0;
                        byte_cnt <= 2'd0;
                    end
                end

                ST_RX_DATA: begin
                    if (fall_edge) begin
                        shift_reg <= {ps2_data, shift_reg[10:1]};
                        if (bit_cnt == 4'd10) begin
                            bit_cnt <= 4'd0;
                            case (byte_cnt)
                                2'd0: begin
                                    if (shift_reg[4] == 1'b1) begin
                                        b0       <= shift_reg[9:2];
                                        byte_cnt <= 2'd1;
                                    end
                                end
                                2'd1: begin
                                    b1       <= shift_reg[9:2];
                                    byte_cnt <= 2'd2;
                                end
                                2'd2: begin
                                    b2          <= shift_reg[9:2];
                                    byte_cnt    <= 2'd0;
                                    left_btn    <= b0[0];
                                    right_btn   <= b0[1];
                                    dx          <= {b0[4], b1};
                                    dy          <= {b0[5], b2};
                                    mouse_valid <= 1'b1;
                                end
                                default: byte_cnt <= 2'd0;
                            endcase
                        end else begin
                            bit_cnt <= bit_cnt + 1'b1;
                        end
                    end
                end

                default: state <= ST_INIT_LOW;
            endcase
        end
    end

endmodule