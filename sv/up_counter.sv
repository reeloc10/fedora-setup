// File: up_counter.sv
// SPDX-License-Identifier: Apache-2.0
// Author: reeloc10
// Standard: IEEE 1800-2017 SystemVerilog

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
