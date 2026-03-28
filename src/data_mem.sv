`timescale 1ns / 1ps

module data_mem (
    input  logic        clk_i,
    input  logic        mem_req_i,
    input  logic        write_enable_i,
    input  logic [ 3:0] byte_enable_i,
    input  logic [31:0] addr_i,
    input  logic [31:0] write_data_i,
    output logic [31:0] read_data_o,
    output logic        ready_o
);
    import memory_pkg::DATA_MEM_SIZE_BYTES;
    import memory_pkg::DATA_MEM_SIZE_WORDS;

    localparam W = $clog2(DATA_MEM_SIZE_BYTES);

    logic [31:0] ram[DATA_MEM_SIZE_WORDS];
    initial begin
        for (int i = 0; i < DATA_MEM_SIZE_WORDS; i++) ram[i] = '0;
    end

    reg   [31:0] rd;
    logic [31:0] cur;
    logic [31:0] next;

    assign ready_o = 1;
    assign cur     = ram[addr_i[W-1:2]];

    always_comb begin
        next = cur;
        if (write_enable_i) begin
            if (byte_enable_i[0]) next[7:0] = write_data_i[7:0];
            if (byte_enable_i[1]) next[15:8] = write_data_i[15:8];
            if (byte_enable_i[2]) next[23:16] = write_data_i[23:16];
            if (byte_enable_i[3]) next[31:24] = write_data_i[31:24];
        end
    end

    always_ff @(posedge clk_i) begin
        if (mem_req_i) begin
            if (write_enable_i) begin
                ram[addr_i[W-1:2]] <= next;
            end else begin
                rd <= cur;
            end
        end
    end

    assign read_data_o = rd;

endmodule
