`timescale 1ns/1ps
module tb_cpu_directed;
    reg clk=0,rst=1;
    always #5 clk=~clk;
    wire [31:0] pc,inst,npc,rv1,rv2,imm,alu_result,wb,ma,md;
    wire branch_taken,rw,mw,mr,fault;
    wire [4:0] rd;
    wire [2:0] fc;
    single_cycle_cpu dut(clk,rst,pc,inst,npc,rv1,rv2,imm,alu_result,
                         branch_taken,rw,rd,wb,mw,mr,ma,md,fault,fc);
    integer i,cycles=0,checks=0,trace;
    reg [31:0] oldpc,oldinst;
    function [31:0] ei;
        input integer value,rs,funct3,dest,opcode;
        begin ei={value[11:0],rs[4:0],funct3[2:0],dest[4:0],opcode[6:0]};end
    endfunction
    function [31:0] er;
        input integer funct7,rsb,rsa,funct3,dest;
        begin er={funct7[6:0],rsb[4:0],rsa[4:0],funct3[2:0],dest[4:0],7'h33};end
    endfunction
    function [31:0] es;
        input integer value,rsb,rsa;
        begin es={value[11:5],rsb[4:0],rsa[4:0],3'b010,value[4:0],7'h23};end
    endfunction
    function [31:0] eb;
        input integer value,rsb,rsa,funct3;
        begin eb={value[12],value[10:5],rsb[4:0],rsa[4:0],funct3[2:0],value[4:1],value[11],7'h63};end
    endfunction
    task check;
        input condition;
        input [8*100-1:0] message;
        begin
            checks=checks+1;
            if(condition !== 1'b1)begin $display("DIRECTED_FAIL %0s",message);$fatal(1,"CPU directed assertion");end
        end
    endtask
    task reset_cpu;
        begin
            @(negedge clk);rst=1;
            repeat(2)@(posedge clk);
            @(negedge clk);rst=0;
        end
    endtask
    initial begin
        for(i=0;i<256;i=i+1)begin dut.u_imem.mem[i]=32'h00000013;dut.u_dmem.mem[i]=0;end
        dut.u_imem.mem[0]=32'h100102b7;
        dut.u_imem.mem[1]=ei(-7,0,0,6,7'h13);
        dut.u_imem.mem[2]=ei(12,0,0,7,7'h13);
        dut.u_imem.mem[3]=er(0,7,6,0,8);
        dut.u_imem.mem[4]=er(32,7,6,0,9);
        dut.u_imem.mem[5]=ei(-2048,0,6,10,7'h13);
        dut.u_imem.mem[6]=es(0,8,5);
        dut.u_imem.mem[7]=ei(0,5,2,11,7'h03);
        dut.u_imem.mem[8]=eb(8,8,11,0);
        dut.u_imem.mem[9]=ei(99,0,0,12,7'h13);
        dut.u_imem.mem[10]=eb(8,7,6,4);
        dut.u_imem.mem[11]=ei(99,0,0,13,7'h13);
        dut.u_imem.mem[12]=eb(8,7,6,0);
        dut.u_imem.mem[13]=ei(123,0,0,14,7'h13);
        dut.u_imem.mem[14]=eb(8,6,7,4);
        dut.u_imem.mem[15]=ei(4,0,0,15,7'h13);
        dut.u_imem.mem[16]=ei(-1,15,0,15,7'h13);
        dut.u_imem.mem[17]=eb(8,0,15,0);
        dut.u_imem.mem[18]=eb(-8,0,0,0);
        dut.u_imem.mem[19]=ei(123,0,0,0,7'h13);
        dut.u_imem.mem[20]=32'h80000837;
        dut.u_imem.mem[21]=ei(1,0,0,17,7'h13);
        dut.u_imem.mem[22]=er(32,17,16,0,18);
        dut.u_imem.mem[23]=er(0,17,18,0,19);
        dut.u_imem.mem[24]=eb(8,18,16,4);
        dut.u_imem.mem[25]=ei(99,0,0,20,7'h13);
        dut.u_imem.mem[26]=es(4,19,5);
        dut.u_imem.mem[27]=ei(4,5,2,21,7'h03);
        dut.u_imem.mem[28]=eb(0,0,0,0);
        trace=$fopen("directed_trace.csv","w");
        $fwrite(trace,"step,pc,instruction,next_pc,x8,x9,x10,x11,x15,x18,x19,x21\n");
        repeat(2)@(posedge clk);
        @(negedge clk);rst=0;
        begin : execution
            for(cycles=0;cycles<200;cycles=cycles+1)begin
                @(posedge clk);oldpc=pc;oldinst=inst;
                check(!fault,"no fault during supported program");
                #1;
                $fwrite(trace,"%0d,%08x,%08x,%08x,%08x,%08x,%08x,%08x,%08x,%08x,%08x,%08x\n",
                    cycles,oldpc,oldinst,pc,dut.u_rf.regs[8],dut.u_rf.regs[9],dut.u_rf.regs[10],dut.u_rf.regs[11],
                    dut.u_rf.regs[15],dut.u_rf.regs[18],dut.u_rf.regs[19],dut.u_rf.regs[21]);
                if(oldpc==32'h00400070)disable execution;
            end
        end
        $fclose(trace);
        check(cycles<200,"directed program reaches done");
        check(dut.u_rf.regs[8]===5 && dut.u_rf.regs[9]===32'hffffffed,"ADD/SUB results");
        check(dut.u_rf.regs[10]===32'hfffff800,"ORI sign extension");
        check(dut.u_rf.regs[11]===5 && dut.u_dmem.mem[0]===5,"SW/LW writeback");
        check(dut.u_rf.regs[12]===0 && dut.u_rf.regs[13]===0 && dut.u_rf.regs[20]===0,"taken branches skip instructions");
        check(dut.u_rf.regs[14]===123 && dut.u_rf.regs[15]===0,"not-taken/backward branches");
        check(dut.u_rf.regs[0]===0,"integrated x0 protection");
        check(dut.u_rf.regs[18]===32'h7fffffff && dut.u_rf.regs[19]===32'h80000000,"overflow wraparound");
        check(dut.u_rf.regs[21]===32'h80000000 && dut.u_dmem.mem[1]===32'h80000000,"load after store dependency");
        check(dut.u_dmem.mem[2]===0,"untouched data memory");

        // Restart with one unsupported instruction. It must freeze state and PC.
        @(negedge clk);rst=1;dut.u_imem.mem[0]=32'hffffffff;
        repeat(2)@(posedge clk);@(negedge clk);rst=0;#1;
        check(fault && fc===2 && !rw && !mw,"illegal instruction gate");
        repeat(2)@(posedge clk);#1;
        check(pc===32'h00400000 && dut.u_rf.regs[21]===0,"fault freezes PC/reset clears state");
        // Deliberately misaligned store must not change memory.
        @(negedge clk);rst=1;dut.u_imem.mem[0]=32'h100102b7;
        dut.u_imem.mem[1]=es(2,0,5);
        repeat(2)@(posedge clk);@(negedge clk);rst=0;
        @(posedge clk);#1;check(fault && fc===3 && !mw,"misaligned store fault");
        @(posedge clk);#1;check(pc===32'h00400004 && dut.u_dmem.mem[0]===5,"misaligned store freezes without writes");
        // A branch by two bytes is a legal encoding but an unsupported target alignment.
        @(negedge clk);rst=1;dut.u_imem.mem[0]=eb(2,0,0,0);
        repeat(2)@(posedge clk);@(negedge clk);rst=0;
        @(posedge clk);#1;check(fault && fc===1,"misaligned fetch target fault");
        $display("CPU_TEST_PASS P4 checks=%0d executed=%0d",checks,cycles+1);
        $finish;
    end
    initial begin #10000;$fatal(1,"directed timeout");end
endmodule
