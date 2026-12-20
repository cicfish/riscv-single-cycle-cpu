`timescale 1ns/1ps
module control_unit(
    input wire [31:0] instruction,
    output reg reg_write, output reg alu_src, output reg result_src,
    output reg mem_read, output reg mem_write,
    output reg [1:0] branch_type, output reg [1:0] imm_sel,
    output reg [1:0] alu_control, output reg illegal
);
    wire [6:0] opcode = instruction[6:0];
    wire [2:0] funct3 = instruction[14:12];
    wire [6:0] funct7 = instruction[31:25];
    always @(*) begin
        reg_write=0; alu_src=0; result_src=0; mem_read=0; mem_write=0;
        branch_type=0; imm_sel=0; alu_control=0; illegal=1;
        case (opcode)
            7'b0000011: if (funct3==3'b010) begin // LW
                reg_write=1; alu_src=1; result_src=1; mem_read=1; illegal=0;
            end
            7'b0100011: if (funct3==3'b010) begin // SW
                alu_src=1; mem_write=1; imm_sel=2'b01; illegal=0;
            end
            7'b0110011: if (funct3==0) begin
                if (funct7==7'b0000000) begin reg_write=1; illegal=0; end // ADD
                else if (funct7==7'b0100000) begin
                    reg_write=1; alu_control=2'b01; illegal=0; // SUB
                end
            end
            7'b0010011: begin
                if (funct3==3'b000) begin reg_write=1; alu_src=1; illegal=0; end // ADDI
                else if (funct3==3'b110) begin
                    reg_write=1; alu_src=1; alu_control=2'b10; illegal=0; // ORI
                end
            end
            7'b1100011: begin
                if (funct3==3'b000) begin // BEQ
                    branch_type=2'b01; imm_sel=2'b10; alu_control=2'b01; illegal=0;
                end else if (funct3==3'b100) begin // BLT
                    branch_type=2'b10; imm_sel=2'b10; alu_control=2'b01; illegal=0;
                end
            end
            7'b0110111: begin // LUI
                reg_write=1; alu_src=1; imm_sel=2'b11; alu_control=2'b11; illegal=0;
            end
            default: begin end
        endcase
    end
endmodule
