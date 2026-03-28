`timescale 1ns / 1ps

module vga_mem (
    input logic clk_a_i,
    input logic clk_b_i,

    input logic        req_i,
    input logic        write_enable_i,
    input logic [11:0] write_addr_i,
    input logic [ 6:0] write_data_i,

    input  logic [11:0] read_a_addr_i,
    output logic [ 6:0] read_a_data_o,

    input  logic [11:0] read_b_addr_i,
    output logic [ 6:0] read_b_data_o
);
    reg [6:0] mem[0:2399];

    integer i;
    initial begin
        for (i = 0; i < 2400; i = i + 1) mem[i] = 7'h20;
    end

    always @(posedge clk_a_i) begin
        if (req_i) begin
            if (write_enable_i) mem[write_addr_i] <= write_data_i;
            else read_a_data_o <= mem[read_a_addr_i];
        end
    end

    always @(posedge clk_b_i) begin
        read_b_data_o <= mem[read_b_addr_i];
    end
endmodule
