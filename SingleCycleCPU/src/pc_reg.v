`timescale 1ns/1ps
module pc_reg #(parameter RESET_PC = 32'h00400000)(
    input wire clk, input wire rst, input wire enable,
    input wire [31:0] next_pc, output reg [31:0] pc
);
    always @(posedge clk) begin
        if (rst) pc <= RESET_PC;
        else if (enable) pc <= next_pc;
    end
endmodule
