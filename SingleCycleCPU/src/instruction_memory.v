`timescale 1ns/1ps
module instruction_memory #(
    parameter BASE_ADDRESS=32'h00400000, parameter WORDS=256
)(input wire [31:0] address, output wire [31:0] instruction,
  output wire address_error);
    reg [31:0] mem [0:WORDS-1];
    wire [31:0] offset = address - BASE_ADDRESS;
    assign address_error = (address < BASE_ADDRESS) || (offset >= WORDS*4) || (address[1:0] != 0);
    assign instruction = address_error ? 32'b0 : mem[offset[31:2]];
endmodule
