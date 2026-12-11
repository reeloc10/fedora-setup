// File: counter_tb.sv
// SPDX-License-Identifier: Apache-2.0
// Author: reeloc10
// Standard: IEEE 1800-2017 SystemVerilog

`timescale 1ns/1ps

module up_counter #(
    parameter int WIDTH = 4
) (
    input  logic             clk_i,
    input  logic             rst_n_i,
    input  logic             en_i,
    output logic [WIDTH-1:0] count_o,
    output logic             wrap_o
);

    always_ff @(posedge clk_i or negedge rst_n_i) begin : seq_count
        if (!rst_n_i) begin
            count_o <= '0;
        end else if (en_i) begin
            count_o <= count_o + {{(WIDTH-1){1'b0}}, 1'b1};
        end
    end

    always_comb begin : comb_wrap
        wrap_o = en_i && (count_o == {WIDTH{1'b1}});
    end

endmodule

module tb_up_counter;

    localparam int WIDTH = 4;

    logic             clk_s;
    logic             rst_n_s;
    logic             en_s;
    logic [WIDTH-1:0] count_s;
    logic             wrap_s;

    up_counter #(
        .WIDTH(WIDTH)
    ) i_dut (
        .clk_i   (clk_s),
        .rst_n_i (rst_n_s),
        .en_i    (en_s),
        .count_o (count_s),
        .wrap_o  (wrap_s)
    );

    initial begin : clk_gen
        clk_s = 1'b0;
        forever begin
            #5 clk_s = ~clk_s;
        end
    end

    initial begin : stim_proc
        rst_n_s = 1'b0;
        en_s    = 1'b0;

        repeat (2) @(posedge clk_s);
        rst_n_s = 1'b1;

        @(posedge clk_s);
        en_s = 1'b1;

        repeat (18) @(posedge clk_s);
        en_s = 1'b0;

        @(posedge clk_s);
        $finish;
    end

endmodule
