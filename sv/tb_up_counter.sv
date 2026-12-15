// File: tb_up_counter.sv
// SPDX-License-Identifier: Apache-2.0
// Author: reeloc10
// Standard: IEEE 1364-2005 Verilog

`timescale 1ns/1ps

module tb_up_counter;

    localparam WIDTH = 4;

    reg              clk_s;
    reg              rst_n_s;
    reg              en_s;
    wire [WIDTH-1:0] count_s;
    wire             wrap_s;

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
