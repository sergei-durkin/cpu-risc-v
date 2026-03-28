`timescale 1ns / 1ps

module font (
    input  logic [10:0] addr,
    output logic [ 7:0] data
);
    reg [7:0] mem[0:2047];

    initial $readmemh("font.mem", mem);

    always @(*) data = mem[addr];
endmodule
