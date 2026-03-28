`timescale 1ns / 1ps
module clk_div_10 (
    input  logic clk_i,
    input  logic rst_i,
    output logic clk_o,
    output logic rst_o
);
    localparam RST_WIDTH = 4;

    logic [3:0] por_cnt = 4'b0;
    logic       por_active = 1'b1;

    always_ff @(posedge clk_i) begin
        if (por_active) begin
            por_cnt <= por_cnt + 1;
            if (por_cnt == 4'hF) por_active <= 1'b0;
        end
    end

    wire        rst_combined = rst_i | por_active;

    logic [2:0] cnt;
    logic       clk_div;

    always_ff @(posedge clk_i) begin
        if (rst_combined) begin
            cnt     <= 0;
            clk_div <= 0;
        end else begin
            if (cnt == 4) begin
                cnt     <= 0;
                clk_div <= ~clk_div;
            end else begin
                cnt <= cnt + 1;
            end
        end
    end

    assign clk_o = clk_div;

    logic [RST_WIDTH-1:0] rst_shift;

    always_ff @(posedge clk_o) begin
        if (rst_combined) begin
            rst_shift <= {RST_WIDTH{1'b1}};
        end else begin
            rst_shift <= {rst_shift[RST_WIDTH-2:0], 1'b0};
        end
    end

    assign rst_o = rst_shift[RST_WIDTH-1];

endmodule
