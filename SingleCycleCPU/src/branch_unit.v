`timescale 1ns/1ps
module branch_unit(
    input wire [31:0] a, input wire [31:0] b,
    input wire [1:0] branch_type, output wire taken
);
    assign taken = ((branch_type == 2'b01) && (a == b)) ||
                   ((branch_type == 2'b10) && ($signed(a) < $signed(b)));
endmodule
