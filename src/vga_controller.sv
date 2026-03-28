`timescale 1ns / 1ps

module vga_controller (
    input logic        clk_i,
    input logic        rst_i,
    input logic        clk100m_i,
    input logic        req_i,
    input logic        write_enable_i,
    input logic [ 3:0] mem_be_i,
    input logic [31:0] addr_i,
    input logic [31:0] write_data_i,

    output logic [31:0] read_data_o,
    output logic [ 3:0] vga_r_o,
    output logic [ 3:0] vga_g_o,
    output logic [ 3:0] vga_b_o,
    output logic        vga_hs_o,
    output logic        vga_vs_o
);
    wire video_enable;
    wire [9:0] x, y;

    vga_timing vga_timing (
        .clk_i(clk100m_i),
        .rst_i(rst_i),
        .vga_hs_o(vga_hs_o),
        .vga_vs_o(vga_vs_o),
        .video_enable_o(video_enable),
        .p_tick(),
        .x_o(x),
        .y_o(y)
    );

    wire [ 6:0] col = x[9:3];
    wire [ 4:0] row = y[9:4];
    wire [ 2:0] dx = x[2:0];
    wire [ 3:0] dy = y[3:0];

    wire [11:0] vram_addr = row * 80 + col;
    wire [ 6:0] vram_data;
    wire [ 7:0] row_bits;

    reg  [ 2:0] dx_reg;
    reg  [ 3:0] dy_reg;
    reg         in_display_reg;

    always @(posedge clk100m_i) begin
        dx_reg         <= dx;
        dy_reg         <= dy;
        in_display_reg <= video_enable;
    end

    wire [11:0] rw_addr;
    assign rw_addr = addr_i[11:0];

    wire [6:0] write_data = write_data_i[6:0];

    wire [6:0] read_a_data_o;
    assign read_data_o = {25'b0, read_a_data_o};

    vga_mem vga_mem (
        .clk_a_i(clk_i),
        .clk_b_i(clk100m_i),
        .req_i  (req_i),

        .write_enable_i(write_enable_i),
        .write_addr_i  (rw_addr),
        .write_data_i  (write_data),

        .read_a_addr_i(rw_addr),
        .read_a_data_o(read_a_data_o),

        .read_b_addr_i(vram_addr),
        .read_b_data_o(vram_data)
    );

    font font (
        .addr({vram_data, dy_reg}),
        .data(row_bits)
    );

    always @(*) begin
        if (~in_display_reg) begin
            vga_r_o = 4'b0;
            vga_g_o = 4'b0;
            vga_b_o = 4'b0;
        end else if (row_bits[7-dx_reg]) begin
            vga_r_o = 4'b1111;
            vga_g_o = 4'b1111;
            vga_b_o = 4'b1111;
        end else begin
            vga_r_o = 4'b0;
            vga_g_o = 4'b0;
            vga_b_o = 4'b0;
        end
    end
endmodule
