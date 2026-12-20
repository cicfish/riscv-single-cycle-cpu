`timescale 1ns/1ps
module immediate_generator(
    input wire [31:0] instruction, input wire [1:0] imm_sel,
    output reg [31:0] immediate
);
    always @(*) begin
        case (imm_sel)
            2'b00: immediate = {{20{instruction[31]}},instruction[31:20]};
            2'b01: immediate = {{20{instruction[31]}},instruction[31:25],instruction[11:7]};
            2'b10: immediate = {{19{instruction[31]}},instruction[31],instruction[7],
                                instruction[30:25],instruction[11:8],1'b0};
            2'b11: immediate = {instruction[31:12],12'b0};
            default: immediate = 0;
        endcase
    end
endmodule
