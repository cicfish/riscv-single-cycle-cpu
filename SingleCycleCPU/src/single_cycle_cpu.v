`timescale 1ns/1ps
module single_cycle_cpu(
    input wire clk, input wire rst,
    output wire [31:0] dbg_pc, output wire [31:0] dbg_instruction,
    output wire [31:0] dbg_next_pc,
    output wire [31:0] dbg_rs1_value, output wire [31:0] dbg_rs2_value,
    output wire [31:0] dbg_immediate, output wire [31:0] dbg_alu_result,
    output wire dbg_branch_taken, output wire dbg_reg_write,
    output wire [4:0] dbg_rd, output wire [31:0] dbg_wb_data,
    output wire dbg_mem_write, output wire dbg_mem_read,
    output wire [31:0] dbg_mem_address, output wire [31:0] dbg_mem_wdata,
    output wire fault, output wire [2:0] fault_code
);
    wire reg_write,alu_src,result_src,mem_read,mem_write,illegal;
    wire [1:0] branch_type,imm_sel,alu_control;
    wire imem_error,dmem_error;
    wire [31:0] alu_b,mem_read_data;
    wire [31:0] next_pc = dbg_branch_taken ? dbg_pc+dbg_immediate : dbg_pc+32'd4;

    pc_reg u_pc(clk,rst,!fault,next_pc,dbg_pc);
    instruction_memory u_imem(dbg_pc,dbg_instruction,imem_error);
    control_unit u_ctrl(dbg_instruction,reg_write,alu_src,result_src,
                        mem_read,mem_write,branch_type,imm_sel,alu_control,illegal);
    register_file u_rf(clk,rst,dbg_reg_write,dbg_instruction[19:15],
                       dbg_instruction[24:20],dbg_rd,dbg_wb_data,dbg_rs1_value,dbg_rs2_value);
    immediate_generator u_imm(dbg_instruction,imm_sel,dbg_immediate);
    assign alu_b = alu_src ? dbg_immediate : dbg_rs2_value;
    alu u_alu(dbg_rs1_value,alu_b,alu_control,dbg_alu_result);
    branch_unit u_branch(dbg_rs1_value,dbg_rs2_value,branch_type,dbg_branch_taken);
    data_memory u_dmem(clk,dbg_mem_write,dbg_alu_result,dbg_rs2_value,mem_read_data,dmem_error);

    assign fault_code = imem_error ? 3'd1 : illegal ? 3'd2 :
                        ((mem_read || mem_write) && dmem_error) ? 3'd3 : 3'd0;
    assign fault = (fault_code != 0);
    assign dbg_next_pc = fault ? dbg_pc : next_pc;
    assign dbg_reg_write = reg_write && !fault && !rst && (dbg_rd != 0);
    assign dbg_rd = dbg_instruction[11:7];
    assign dbg_wb_data = result_src ? mem_read_data : dbg_alu_result;
    assign dbg_mem_write = mem_write && !fault && !rst;
    assign dbg_mem_read = mem_read && !fault && !rst;
    assign dbg_mem_address = dbg_alu_result;
    assign dbg_mem_wdata = dbg_rs2_value;
endmodule
