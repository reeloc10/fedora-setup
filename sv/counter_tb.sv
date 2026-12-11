// File: counter_tb.sv
// SPDX-License-Identifier: Apache-2.0
// Author: reeloc10
// Standard: IEEE 1800-2017 SystemVerilog

`timescale 1ns/1ps

module up_counter #(
    parameter int WIDTH = 4
) (
    input  logic             clk,
    input  logic             rst_n,
    input  logic             en,
    output logic [WIDTH-1:0] count,
    output logic             wrap
);

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            count <= '0;
        end else if (en) begin
            count <= count + {{(WIDTH-1){1'b0}}, 1'b1};
        end
    end

    always_comb begin
        wrap = en && (count == {WIDTH{1'b1}});
    end

endmodule

module tb_up_counter;

    localparam int WIDTH = 4;

    logic             clk;
    logic             rst_n;
    logic             en;
    logic [WIDTH-1:0] count;
    logic             wrap;

    up_counter #(
        .WIDTH(WIDTH)
    ) dut (
        .clk   (clk),
        .rst_n (rst_n),
        .en    (en),
        .count (count),
        .wrap  (wrap)
    );

    always #5 clk = ~clk;

    initial begin
        clk   = 1'b0;
        rst_n = 1'b0;
        en    = 1'b0;

        repeat (2) @(posedge clk);
        rst_n = 1'b1;

        @(posedge clk);
        en = 1'b1;

        repeat (18) @(posedge clk);
        en = 1'b0;

        @(posedge clk);
        $finish;
    end

endmodule
