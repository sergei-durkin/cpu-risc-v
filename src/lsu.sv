`timescale 1ns / 1ps

module lsu (
    input logic clk_i,
    input logic rst_i,

    input  logic        core_req_i,
    input  logic        core_we_i,
    input  logic [ 2:0] core_size_i,
    input  logic [31:0] core_addr_i,
    input  logic [31:0] core_wd_i,
    output logic [31:0] core_rd_o,
    output logic        core_stall_o,


    output logic        mem_req_o,
    output logic        mem_we_o,
    output logic [ 3:0] mem_be_o,
    output logic [31:0] mem_addr_o,
    output logic [31:0] mem_wd_o,
    input  logic [31:0] mem_rd_i,
    input  logic        mem_ready_i
);

    import decoder_opcodes_pkg::*;

    wire [ 1:0] byte_offset;
    wire        half_offset;

    wire [ 7:0] byte1;
    wire [ 7:0] byte2;
    wire [ 7:0] byte3;
    wire [ 7:0] byte4;

    wire [15:0] hi;
    wire [15:0] lo;

    assign byte_offset = core_addr_i[1:0];
    assign half_offset = core_addr_i[1];

    assign mem_addr_o  = core_addr_i;
    assign mem_req_o   = core_req_i;
    assign mem_we_o    = core_we_i;

    assign byte1 = mem_rd_i[7:0];
    assign byte2 = mem_rd_i[15:8];
    assign byte3 = mem_rd_i[23:16];
    assign byte4 = mem_rd_i[31:24];

    assign hi = mem_rd_i[31:16];
    assign lo = mem_rd_i[15:0];

    logic stall;

    always_ff @(posedge clk_i or posedge rst_i) begin
        if (rst_i) stall <= 0;
        else stall <= core_stall_o;
    end

    assign core_stall_o = stall ? ~mem_ready_i : core_req_i;

    always_comb begin
        mem_be_o = 4'b0;
        case (core_size_i)
            default: mem_be_o = 4'b0;
            LDST_B:  mem_be_o = 4'b0001 << byte_offset;
            LDST_H:  mem_be_o = (half_offset) ? 4'b1100 : 4'b0011;
            LDST_W:  mem_be_o = 4'b1111;
        endcase
    end

    always_comb begin
        core_rd_o = 32'b0;
        case (core_size_i)
            default: core_rd_o = 32'b0;
            LDST_B: begin
                case (byte_offset)
                    default: core_rd_o = 32'b0;
                    2'b00:   core_rd_o = {{24{byte1[7]}}, byte1};
                    2'b01:   core_rd_o = {{24{byte2[7]}}, byte2};
                    2'b10:   core_rd_o = {{24{byte3[7]}}, byte3};
                    2'b11:   core_rd_o = {{24{byte4[7]}}, byte4};
                endcase
            end
            LDST_H: begin
                case (half_offset)
                    default: core_rd_o = 32'b0;
                    1'b0: core_rd_o = {{16{lo[15]}}, lo};
                    1'b1: core_rd_o = {{16{hi[15]}}, hi};
                endcase
            end
            LDST_W: begin
                core_rd_o = mem_rd_i;
            end
            LDST_BU: begin
                case (byte_offset)
                    default: core_rd_o = 32'b0;
                    2'b00:   core_rd_o = {{24{1'b0}}, byte1};
                    2'b01:   core_rd_o = {{24{1'b0}}, byte2};
                    2'b10:   core_rd_o = {{24{1'b0}}, byte3};
                    2'b11:   core_rd_o = {{24{1'b0}}, byte4};
                endcase
            end
            LDST_HU: begin
                case (half_offset)
                    default: core_rd_o = 32'b0;
                    1'b0: core_rd_o = {{16{1'b0}}, lo};
                    1'b1: core_rd_o = {{16{1'b0}}, hi};
                endcase
            end
        endcase
    end

    always_comb begin
        mem_wd_o = 32'b0;
        case (core_size_i)
            default: mem_wd_o = 32'b0;
            LDST_B:  mem_wd_o = {{4{core_wd_i[7:0]}}};
            LDST_H:  mem_wd_o = {{2{core_wd_i[15:0]}}};
            LDST_W:  mem_wd_o = core_wd_i;
        endcase
    end

endmodule
