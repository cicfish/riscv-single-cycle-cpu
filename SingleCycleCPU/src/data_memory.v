`timescale 1ns/1ps
module data_memory #(
    parameter BASE_ADDRESS=32'h10010000, parameter WORDS=256
)(input wire clk, input wire write_enable,
  input wire [31:0] address, input wire [31:0] write_data,
  output wire [31:0] read_data, output wire address_error);
    reg [31:0] mem [0:WORDS-1];
    wire [31:0] offset = address - BASE_ADDRESS;
    assign address_error = (address < BASE_ADDRESS) || (offset >= WORDS*4) || (address[1:0] != 0);
    assign read_data = address_error ? 32'b0 : mem[offset[31:2]];
    always @(posedge clk) begin
        if (write_enable && !address_error) mem[offset[31:2]] <= write_data;
    end
endmodule
