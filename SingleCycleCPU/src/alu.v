`timescale 1ns/1ps
module alu(
    input wire [31:0] operand_a, input wire [31:0] operand_b,
    input wire [1:0] alu_control, output reg [31:0] result
);
    always @(*) begin
        case (alu_control)
            2'b00: result = operand_a + operand_b;
            2'b01: result = operand_a - operand_b;
            2'b10: result = operand_a | operand_b;
            2'b11: result = operand_b;
            default: result = 0;
        endcase
    end
endmodule
