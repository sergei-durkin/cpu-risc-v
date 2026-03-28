`timescale 1ns / 1ps

module processor_system (
    input logic clk_i,
    input logic rst_i,

    output logic [3:0] vga_r_o,
    output logic [3:0] vga_g_o,
    output logic [3:0] vga_b_o,
    output logic       vga_hs_o,
    output logic       vga_vs_o
);
    import peripheral_pkg::*;

    wire [31:0] instr;
    wire [31:0] instr_addr;

    wire        core_mem_req;
    wire        core_mem_we;
    wire [31:0] core_mem_addr;
    wire [ 2:0] core_mem_size;
    wire [31:0] core_mem_wd;
    wire [31:0] core_mem_rd;

    wire        mem_req;
    wire        mem_we;
    wire [ 3:0] mem_be;
    wire [31:0] mem_addr;
    wire [ 2:0] mem_size;
    wire [31:0] mem_wd;
    wire [31:0] mem_rd;
    wire        mem_ready;
    wire        stall;

    logic sysclk, rst;
    clk_div_10 divider (
        .clk_i(clk_i),
        .rst_i(rst_i),
        .clk_o(sysclk),
        .rst_o(rst)
    );

    processor_core core (
        .clk_i(sysclk),
        .rst_i(rst),

        .stall_i (stall),
        .instr_i (instr),
        .mem_rd_i(core_mem_rd),

        .instr_addr_o(instr_addr),
        .mem_addr_o(core_mem_addr),
        .mem_size_o(core_mem_size),
        .mem_req_o(core_mem_req),
        .mem_we_o(core_mem_we),
        .mem_wd_o(core_mem_wd)
    );

    lsu lsu (
        .clk_i(sysclk),
        .rst_i(rst),

        .core_req_i(core_mem_req),
        .core_we_i(core_mem_we),
        .core_size_i(core_mem_size),
        .core_addr_i(core_mem_addr),
        .core_wd_i(core_mem_wd),
        .core_rd_o(core_mem_rd),
        .core_stall_o(stall),

        .mem_req_o(mem_req),
        .mem_we_o(mem_we),
        .mem_be_o(mem_be),
        .mem_addr_o(mem_addr),
        .mem_wd_o(mem_wd),
        .mem_rd_i(mem_rd),
        .mem_ready_i(mem_ready)
    );

    instr_mem instr_mem (
        .read_addr_i(instr_addr),
        .read_data_o(instr)
    );

    wire        data_mem_req;
    wire [31:0] data_mem_rd;
    assign data_mem_req = (mem_addr[31:24] == DMEM_ADDR_HIGH && mem_req);

    data_mem data_mem (
        .clk_i(sysclk),
        .mem_req_i(data_mem_req),
        .write_enable_i(mem_we),
        .byte_enable_i(mem_be),
        .addr_i(mem_addr),
        .write_data_i(mem_wd),
        .read_data_o(data_mem_rd),
        .ready_o(mem_ready)
    );

    wire        vga_mem_req;
    wire [31:0] vga_mem_rd;
    assign vga_mem_req = (mem_addr[31:24] == VGA_ADDR_HIGH && mem_req);

    vga_controller display (
        .clk_i(sysclk),
        .rst_i(rst),
        .clk100m_i(clk_i),
        .req_i(vga_mem_req),
        .write_enable_i(mem_we),
        .mem_be_i(mem_be),
        .addr_i(mem_addr),
        .write_data_i(mem_wd),
        .read_data_o(vga_mem_rd),
        .vga_r_o(vga_r_o),
        .vga_g_o(vga_g_o),
        .vga_b_o(vga_b_o),
        .vga_hs_o(vga_hs_o),
        .vga_vs_o(vga_vs_o)
    );

    assign mem_rd = (mem_addr[31:24] == DMEM_ADDR_HIGH && mem_req) ? data_mem_rd : 
                    (mem_addr[31:24] == VGA_ADDR_HIGH  && mem_req) ? vga_mem_rd : 0;

endmodule
