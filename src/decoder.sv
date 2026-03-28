`timescale 1ns / 1ps

module decoder (
    input logic [31:0] fetched_instr_i,

    output logic [1:0] a_sel_o,
    output logic [2:0] b_sel_o,
    output logic [4:0] alu_op_o,
    output logic [2:0] csr_op_o,
    output logic       csr_we_o,
    output logic       mem_req_o,
    output logic       mem_we_o,
    output logic [2:0] mem_size_o,
    output logic       gpr_we_o,
    output logic [1:0] wb_sel_o,
    output logic       illegal_instr_o,
    output logic       branch_o,
    output logic       jal_o,
    output logic       jalr_o,
    output logic       mret_o
);
    import decoder_opcodes_pkg::*;

    localparam RW = 3'b001;
    localparam RS = 3'b010;
    localparam RC = 3'b011;
    localparam RWI = 3'b101;
    localparam RSI = 3'b110;
    localparam RCI = 3'b111;

    localparam LB = 3'b000;
    localparam LH = 3'b001;
    localparam LW = 3'b010;
    localparam LBU = 3'b100;
    localparam LHU = 3'b101;

    localparam SB = 3'b000;
    localparam SH = 3'b001;
    localparam SW = 3'b010;

    localparam BEQ = 3'b000;
    localparam BNE = 3'b001;
    localparam BLT = 3'b100;
    localparam BGE = 3'b101;
    localparam BLTU = 3'b110;
    localparam BGEU = 3'b111;

    localparam ADDI = 3'b000;
    localparam SLTI = 3'b010;
    localparam SLTIU = 3'b011;
    localparam XORI = 3'b100;
    localparam ORI = 3'b110;
    localparam ANDI = 3'b111;
    localparam SLLI = 3'b001;
    localparam SRI = 3'b101;

    localparam ADD = 3'b000;
    localparam SLL = 3'b001;
    localparam SLT = 3'b010;
    localparam SLTU = 3'b011;
    localparam XOR = 3'b100;
    localparam SR = 3'b101;
    localparam OR = 3'b110;
    localparam AND = 3'b111;

    wire [ 4:0] opcode;
    wire [ 2:0] funct3;
    wire [ 6:0] funct7;
    wire [11:0] csr;
    wire [ 1:0] tail;

    assign opcode = fetched_instr_i[6:2];
    assign funct3 = fetched_instr_i[14:12];
    assign funct7 = fetched_instr_i[31:25];
    assign csr    = fetched_instr_i[31:20];
    assign tail   = fetched_instr_i[1:0];

    always_comb begin
        a_sel_o         = '0;
        b_sel_o         = '0;
        alu_op_o        = '0;
        csr_op_o        = '0;
        csr_we_o        = '0;
        mem_req_o       = '0;
        mem_we_o        = '0;
        mem_size_o      = '0;
        gpr_we_o        = '0;
        wb_sel_o        = '0;
        illegal_instr_o = '0;
        branch_o        = '0;
        jal_o           = '0;
        jalr_o          = '0;
        mret_o          = '0;

        if (tail == 2'b11) begin
            case (opcode)
                default: illegal_instr_o = 1;
                LUI_OPCODE: begin
                    a_sel_o  = OP_A_ZERO;
                    b_sel_o  = OP_B_IMM_U;
                    gpr_we_o = 1;
                    alu_op_o = ALU_ADD;
                    wb_sel_o = WB_EX_RESULT;
                end
                AUIPC_OPCODE: begin
                    a_sel_o  = OP_A_CURR_PC;
                    b_sel_o  = OP_B_IMM_U;
                    gpr_we_o = 1;
                    alu_op_o = ALU_ADD;
                    wb_sel_o = WB_EX_RESULT;
                end
                JAL_OPCODE: begin
                    jal_o    = 1;
                    a_sel_o  = OP_A_CURR_PC;
                    b_sel_o  = OP_B_INCR;
                    gpr_we_o = 1;
                    alu_op_o = ALU_ADD;
                    wb_sel_o = WB_EX_RESULT;
                end
                JALR_OPCODE: begin
                    if (funct3 == 3'b000) begin
                        jalr_o   = 1;
                        a_sel_o  = OP_A_CURR_PC;
                        b_sel_o  = OP_B_INCR;
                        gpr_we_o = 1;
                        alu_op_o = ALU_ADD;
                        wb_sel_o = WB_EX_RESULT;
                    end else begin
                        illegal_instr_o = 1;
                    end
                end
                BRANCH_OPCODE: begin
                    a_sel_o  = OP_A_RS1;
                    b_sel_o  = OP_B_RS2;
                    gpr_we_o = 0;
                    wb_sel_o = WB_EX_RESULT;

                    case (funct3)
                        default: illegal_instr_o = 1;
                        BEQ:     alu_op_o = ALU_EQ;
                        BNE:     alu_op_o = ALU_NE;
                        BLT:     alu_op_o = ALU_LTS;
                        BGE:     alu_op_o = ALU_GES;
                        BLTU:    alu_op_o = ALU_LTU;
                        BGEU:    alu_op_o = ALU_GEU;
                    endcase

                    branch_o = ~illegal_instr_o;
                end
                LOAD_OPCODE: begin
                    mem_we_o = 0;

                    a_sel_o  = OP_A_RS1;
                    b_sel_o  = OP_B_IMM_I;
                    alu_op_o = ALU_ADD;
                    wb_sel_o = WB_LSU_DATA;

                    case (funct3)
                        default: illegal_instr_o = 1;
                        LB: mem_size_o = LDST_B;
                        LH: mem_size_o = LDST_H;
                        LW: mem_size_o = LDST_W;
                        LBU: mem_size_o = LDST_BU;
                        LHU: mem_size_o = LDST_HU;
                    endcase

                    gpr_we_o  = ~illegal_instr_o;
                    mem_req_o = ~illegal_instr_o;
                end
                STORE_OPCODE: begin
                    a_sel_o  = OP_A_RS1;
                    b_sel_o  = OP_B_IMM_S;
                    alu_op_o = ALU_ADD;
                    gpr_we_o = 0;

                    case (funct3)
                        default: illegal_instr_o = 1;
                        SB: mem_size_o = LDST_B;
                        SH: mem_size_o = LDST_H;
                        SW: mem_size_o = LDST_W;
                    endcase

                    mem_we_o  = ~illegal_instr_o;
                    mem_req_o = ~illegal_instr_o;
                end
                OP_IMM_OPCODE: begin
                    a_sel_o  = OP_A_RS1;
                    b_sel_o  = OP_B_IMM_I;
                    wb_sel_o = WB_EX_RESULT;

                    case (funct3)
                        default: illegal_instr_o = 1;
                        ADDI:    alu_op_o = ALU_ADD;
                        SLTI:    alu_op_o = ALU_SLTS;
                        SLTIU:   alu_op_o = ALU_SLTU;
                        XORI:    alu_op_o = ALU_XOR;
                        ORI:     alu_op_o = ALU_OR;
                        ANDI:    alu_op_o = ALU_AND;
                        SLLI: begin
                            if (funct7 == 7'b0000000) alu_op_o = ALU_SLL;
                            else illegal_instr_o = 1;
                        end
                        SRI: begin
                            if (funct7 == 7'b0100000) begin
                                alu_op_o = ALU_SRA;
                            end else if (funct7 == 7'b0000000) begin
                                alu_op_o = ALU_SRL;
                            end else begin
                                illegal_instr_o = 1;
                            end
                        end
                    endcase

                    gpr_we_o = ~illegal_instr_o;
                end
                OP_OPCODE: begin
                    a_sel_o  = OP_A_RS1;
                    b_sel_o  = OP_B_RS2;
                    wb_sel_o = WB_EX_RESULT;

                    if (funct7 == 7'b0100000) begin
                        case (funct3)
                            default: illegal_instr_o = 1;
                            ADD: alu_op_o = ALU_SUB;
                            SR: alu_op_o = ALU_SRA;
                        endcase
                    end else if (funct7 == 7'b0000000) begin
                        case (funct3)
                            default: illegal_instr_o = 1;
                            ADD:     alu_op_o = ALU_ADD;
                            SLL:     alu_op_o = ALU_SLL;
                            SLT:     alu_op_o = ALU_SLTS;
                            SLTU:    alu_op_o = ALU_SLTU;
                            XOR:     alu_op_o = ALU_XOR;
                            SR:      alu_op_o = ALU_SRL;
                            OR:      alu_op_o = ALU_OR;
                            AND:     alu_op_o = ALU_AND;
                        endcase
                    end else begin
                        illegal_instr_o = 1;
                    end

                    gpr_we_o = ~illegal_instr_o;
                end
                MISC_MEM_OPCODE: begin
                    if (funct3 != 3'b000) illegal_instr_o = 1;
                end
                SYSTEM_OPCODE: begin
                    mret_o = (fetched_instr_i == 32'b001100000010_00000_000_00000_1110011);

                    if (mret_o == 0) begin
                        case (funct3)
                            default: illegal_instr_o = 1;
                            RW:      csr_op_o = CSR_RW;
                            RS:      csr_op_o = CSR_RS;
                            RC:      csr_op_o = CSR_RC;
                            RWI:     csr_op_o = CSR_RWI;
                            RSI:     csr_op_o = CSR_RSI;
                            RCI:     csr_op_o = CSR_RCI;
                        endcase

                        csr_we_o = ~illegal_instr_o;
                        gpr_we_o = ~illegal_instr_o;

                        wb_sel_o = (illegal_instr_o == 0) ? WB_CSR_DATA : 0;
                    end
                end
            endcase
        end else begin
            illegal_instr_o = 1;
        end
    end

endmodule
