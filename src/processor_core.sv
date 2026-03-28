`timescale 1ns / 1ps

module processor_core (
    input logic clk_i,
    input logic rst_i,

    input logic        stall_i,
    input logic [31:0] instr_i,
    input logic [31:0] mem_rd_i,

    output logic [31:0] instr_addr_o,
    output logic [31:0] mem_addr_o,
    output logic [ 2:0] mem_size_o,
    output logic        mem_req_o,
    output logic        mem_we_o,
    output logic [31:0] mem_wd_o
);
    reg  [31:0] PC = 32'b0;

    wire        gpr_we;
    wire [31:0] alu_a;
    wire [31:0] alu_b;

    wire [ 1:0] a_sel;
    wire [ 2:0] b_sel;

    wire [ 4:0] alu_op;
    wire [ 3:0] csr_op;
    wire        csr_we;
    wire [ 1:0] wb_sel;
    wire        illegal;
    wire        branch;
    wire        jal;
    wire        jalr;
    wire        mret;
    wire [31:0] wb_data;
    wire [31:0] alu_result;
    wire        alu_flag;

    wire [31:0] read_data1;
    wire [31:0] read_data2;

    wire [ 4:0] rs1;
    wire [ 4:0] rs2;
    wire [ 4:0] rd;

    decoder dec (
        .fetched_instr_i(instr_i),

        .a_sel_o(a_sel),
        .b_sel_o(b_sel),
        .alu_op_o(alu_op),
        .csr_op_o(csr_op),
        .csr_we_o(csr_we),
        .mem_req_o(mem_req_o),
        .mem_we_o(mem_we_o),
        .mem_size_o(mem_size_o),
        .gpr_we_o(gpr_we),
        .wb_sel_o(wb_sel),
        .illegal_instr_o(illegal),
        .branch_o(branch),
        .jal_o(jal),
        .jalr_o(jalr),
        .mret_o(mret)
    );

    wire [11:0] imm_i;
    wire [11:0] imm_s;
    wire [12:0] imm_b;
    wire [19:0] imm_u;
    wire [20:0] imm_j;

    wire [31:0] imm_i_32;
    wire [31:0] imm_s_32;
    wire [31:0] imm_b_32;
    wire [31:0] imm_u_32;
    wire [31:0] imm_j_32;

    wire [ 4:0] shamt;
    wire [31:0] shamt_32;

    wire [31:0] imm_32;

    assign rs1 = instr_i[19:15];
    assign rs2 = instr_i[24:20];
    assign rd = instr_i[11:7];

    assign imm_i = instr_i[31:20];
    assign imm_s = {instr_i[31:25], instr_i[11:7]};
    assign imm_b = {instr_i[31], instr_i[7], instr_i[30:25], instr_i[11:8], 1'b0};
    assign imm_u = instr_i[31:12];
    assign imm_j = {instr_i[31], instr_i[19:12], instr_i[20], instr_i[30:21], 1'b0};

    assign imm_i_32 = {{20{imm_i[11]}}, imm_i};
    assign imm_s_32 = {{20{imm_s[11]}}, imm_s};
    assign imm_b_32 = {{19{imm_b[12]}}, imm_b};
    assign imm_u_32 = {imm_u, 12'b000000000000};
    assign imm_j_32 = {{11{imm_j[20]}}, imm_j};

    assign shamt = instr_i[24:20];
    assign shamt_32 = {27'b000000000000000000000000000, shamt};

    assign alu_a = (a_sel == 2'b00) ? read_data1 :
                   (a_sel == 2'b01) ? PC :
                   (a_sel == 2'b10) ? 32'd0 : 0;

    assign alu_b = (b_sel == 3'b000) ? read_data2 :
                   (b_sel == 3'b001) ? imm_i_32 :
                   (b_sel == 3'b010) ? imm_u_32 :
                   (b_sel == 3'b011) ? imm_s_32 :
                   (b_sel == 3'b100) ? 32'd4 : 0;

    always_ff @(posedge clk_i or posedge rst_i) begin
        if (rst_i) PC <= 32'b0;
        else if (stall_i == 0) begin
            if (jalr) PC <= (read_data1 + imm_i_32) & ~32'h1;
            else if (jal || (alu_flag && branch)) begin
                PC <= PC + (branch ? imm_b_32 : imm_j_32);
            end else PC <= PC + 32'd4;
        end
    end

    alu alu (
        .a_i(alu_a),
        .b_i(alu_b),
        .alu_op_i(alu_op),

        .result_o(alu_result),
        .flag_o  (alu_flag)
    );

    assign mem_addr_o = alu_result;
    assign wb_data = (wb_sel == 2'b00) ? alu_result : mem_rd_i;
    assign mem_wd_o = read_data2;

    register_file regs (
        .clk_i(clk_i),
        .write_enable_i(gpr_we),

        .write_addr_i(rd),
        .read_addr1_i(rs1),
        .read_addr2_i(rs2),

        .write_data_i(wb_data),
        .read_data1_o(read_data1),
        .read_data2_o(read_data2)
    );

    assign instr_addr_o = PC;

endmodule
