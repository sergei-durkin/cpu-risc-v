`timescale 1ns / 1ps

module vga_timing (
    input clk_i,
    input rst_i,

    output       video_enable_o,  // ON while pixel counts for x and y and within display area
    output       vga_hs_o,        // horizontal sync
    output       vga_vs_o,        // vertical sync
    output       p_tick_o,        // the 25MHz pixel/second rate signal, pixel tick
    output [9:0] x_o,             // pixel count/position of pixel x, max 0-799
    output [9:0] y_o              // pixel count/position of pixel y, max 0-524
);
    parameter HD = 640;  // horizontal display area width in pixels
    parameter HF = 48;  // horizontal front porch width in pixels
    parameter HB = 16;  // horizontal back porch width in pixels
    parameter HR = 96;  // horizontal retrace width in pixels
    parameter HMAX = HD + HF + HB + HR - 1;  // max value of horizontal counter = 799

    parameter VD = 480;  // vertical display area length in pixels 
    parameter VF = 10;  // vertical front porch length in pixels  
    parameter VB = 33;  // vertical back porch length in pixels   
    parameter VR = 2;  // vertical retrace length in pixels  
    parameter VMAX = VD + VF + VB + VR - 1;  // max value of vertical counter = 524   

    reg [1:0] r_25MHz;
    wire w_25MHz;

    always @(posedge clk_i or posedge rst_i)
        if (rst_i) r_25MHz <= 0;
        else r_25MHz <= r_25MHz + 1;

    assign w_25MHz = (r_25MHz == 0) ? 1 : 0;

    reg [9:0] h_count_reg, h_count_next;
    reg [9:0] v_count_reg, v_count_next;

    reg v_sync_reg, h_sync_reg;
    wire v_sync_next, h_sync_next;

    always @(posedge clk_i or posedge rst_i)
        if (rst_i) begin
            v_count_reg <= 0;
            h_count_reg <= 0;
            v_sync_reg  <= 1'b0;
            h_sync_reg  <= 1'b0;
        end else begin
            v_count_reg <= v_count_next;
            h_count_reg <= h_count_next;
            v_sync_reg  <= v_sync_next;
            h_sync_reg  <= h_sync_next;
        end

    always @(posedge clk_i or posedge rst_i)
        if (rst_i) h_count_next <= 0;
        else if (w_25MHz)
            if (h_count_reg == HMAX) h_count_next <= 0;
            else h_count_next <= h_count_reg + 1;

    always @(posedge clk_i or posedge rst_i)
        if (rst_i) v_count_next <= 0;
        else if (w_25MHz)
            if (h_count_reg == HMAX)
                if (v_count_reg == VMAX) v_count_next <= 0;
                else v_count_next <= v_count_reg + 1;

    assign h_sync_next    = (h_count_reg >= (HD + HB) && h_count_reg <= (HD + HB + HR - 1));
    assign v_sync_next    = (v_count_reg >= (VD + VF) && v_count_reg <= (VD + VF + VR - 1));

    assign video_enable_o = (h_count_reg < HD) && (v_count_reg < VD);

    assign vga_hs_o       = h_sync_reg;
    assign vga_vs_o       = v_sync_reg;
    assign x_o            = h_count_reg;
    assign y_o            = v_count_reg;
    assign p_tick_o       = w_25MHz;

endmodule
