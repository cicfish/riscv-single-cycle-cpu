`timescale 1ns/1ps
module tb_modules;
    reg clk=0;
    always #5 clk=~clk;
    reg rst=1, we=0;
    reg [4:0] rs1=0,rs2=0,rd=0;
    reg [31:0] wd=0;
    wire [31:0] q1,q2;
    register_file rf(clk,rst,we,rs1,rs2,rd,wd,q1,q2);
    reg pc_en=0;
    reg [31:0] npc=0;
    wire [31:0] pc;
    pc_reg pcreg(clk,rst,pc_en,npc,pc);
    reg [31:0] inst=0;
    reg [1:0] sel=0;
    wire [31:0] imm;
    immediate_generator igen(inst,sel,imm);
    reg [31:0] a=0,b=0;
    reg [1:0] ac=0,bt=0;
    wire [31:0] result;
    wire taken;
    alu arithmetic(a,b,ac,result);
    branch_unit branch(a,b,bt,taken);
    reg [31:0] decode_inst=0;
    wire rw,asrc,res,mr,mw,illegal;
    wire [1:0] branch_type,imm_sel,alu_control;
    control_unit control(decode_inst,rw,asrc,res,mr,mw,branch_type,imm_sel,alu_control,illegal);
    reg [31:0] ia=32'h00400000,da=32'h10010000,dw=0;
    reg dwe=0;
    wire [31:0] iq,dq;
    wire ie,de;
    instruction_memory imem(ia,iq,ie);
    data_memory dmem(clk,dwe,da,dw,dq,de);
    integer checks=0,i;

    task check;
        input condition;
        input [8*100-1:0] message;
        begin
            checks=checks+1;
            if (condition !== 1'b1) begin
                $display("MODULE_FAIL check=%0d: %0s",checks,message);
                $fatal(1,"module assertion failed");
            end
        end
    endtask
    task dc;
        input [31:0] code;
        input er,ea,es,emr,emw;
        input [1:0] eb,ei,ealu;
        begin
            decode_inst=code; #1;
            check({rw,asrc,res,mr,mw,branch_type,imm_sel,alu_control,illegal} ===
                  {er,ea,es,emr,emw,eb,ei,ealu,1'b0},"complete decode/control matrix");
        end
    endtask
    task imm12;
        input integer value;
        reg [11:0] bits12;
        begin
            bits12=value;
            inst={bits12,20'b0}; sel=0; #1;
            check(imm===value,"I immediate sign extension");
            inst={bits12[11:5],13'b0,bits12[4:0],7'b0};sel=1;#1;
            check(imm===value,"S immediate split/reconstruction");
        end
    endtask
    task immb;
        input integer value;
        reg [12:0] bits13;
        begin
            bits13=value;
            inst={bits13[12],bits13[10:5],13'b0,bits13[4:1],bits13[11],7'b0};
            sel=2;#1;check(imm===value,"B immediate byte offset/reconstruction");
        end
    endtask
    task store;
        input [31:0] addr,value;
        begin
            @(negedge clk);da=addr;dw=value;dwe=1;
            @(posedge clk);#1;
            @(negedge clk);dwe=0;
        end
    endtask

    initial begin
        for(i=0;i<256;i=i+1) begin imem.mem[i]=32'h00000013;dmem.mem[i]=0;end
        repeat(2) @(posedge clk);#1;
        check(pc===32'h00400000,"PC reset base");
        for(i=0;i<32;i=i+1)check(rf.regs[i]===0,"register reset");
        @(negedge clk);rst=0;pc_en=1;npc=32'h00400004;
        @(posedge clk);#1;check(pc===32'h00400004,"PC enabled update");
        @(negedge clk);pc_en=0;npc=32'h00400008;
        @(posedge clk);#1;check(pc===32'h00400004,"PC stall");
        for(i=1;i<32;i=i+1)begin
            @(negedge clk);we=1;rd=i;wd=32'ha5a50000+i;
            @(posedge clk);#1;rs1=i;rs2=32-i;#1;
            check(q1===(32'ha5a50000+i),"write/read every nonzero register");
        end
        @(negedge clk);we=1;rd=0;wd=32'hffffffff;rs1=0;rs2=31;
        @(posedge clk);#1;check(q1===0 && rf.regs[0]===0,"x0 write protection");
        check(q2===32'ha5a5001f,"second asynchronous read port");
        @(negedge clk);we=0;rd=31;wd=0;
        @(posedge clk);#1;check(q2===32'ha5a5001f,"write-enable hold");

        a=32'hffffffff;b=1;ac=0;#1;check(result===0,"ADD wraparound");
        a=32'h7fffffff;#1;check(result===32'h80000000,"ADD signed boundary");
        a=0;b=1;ac=1;#1;check(result===32'hffffffff,"SUB negative result");
        a=32'h80000000;b=1;#1;check(result===32'h7fffffff,"SUB wraparound");
        a=32'h00ff00ff;b=32'hff00ff00;ac=2;#1;check(result===32'hffffffff,"bitwise OR");
        ac=3;b=32'h12345000;#1;check(result===b,"LUI ALU pass B");
        a=32'h80000000;b=32'h7fffffff;bt=2;#1;check(taken===1,"BLT signed extremes true");
        a=32'h7fffffff;b=32'h80000000;#1;check(taken===0,"BLT signed extremes false");
        a=32'hffffffff;b=0;#1;check(taken===1,"BLT negative vs zero");
        a=3;b=3;#1;check(taken===0,"BLT equality false");
        bt=1;#1;check(taken===1,"BEQ equality true");
        b=4;#1;check(taken===0,"BEQ inequality false");
        bt=0;a=b;#1;check(taken===0,"nonbranch disabled");

        imm12(-2048);imm12(-1);imm12(0);imm12(1);imm12(2047);
        for(i=-2048;i<=2047;i=i+257)imm12(i);
        immb(-4096);immb(-4);immb(0);immb(4);immb(4094);
        inst=32'h12345fff;sel=3;#1;check(imm===32'h12345000,"U immediate lower zeros");
        inst=32'hfffff000;#1;check(imm===32'hfffff000,"U immediate high bits");

        dc(32'h00002083,1,1,1,1,0,0,0,0); // LW
        dc(32'h00102023,0,1,0,0,1,0,1,0); // SW
        dc(32'h002080b3,1,0,0,0,0,0,0,0); // ADD
        dc(32'h402080b3,1,0,0,0,0,0,0,1); // SUB
        dc(32'hfff0e093,1,1,0,0,0,0,0,2); // ORI
        dc(32'h00208063,0,0,0,0,0,1,2,1); // BEQ
        dc(32'hfff08093,1,1,0,0,0,0,0,0); // ADDI
        dc(32'h0020c063,0,0,0,0,0,2,2,1); // BLT
        dc(32'h123450b7,1,1,0,0,0,0,3,3); // LUI
        decode_inst=32'h022080b3;#1;check(illegal && !rw && !mw,"reject unsupported funct7");
        decode_inst=32'h00000003;#1;check(illegal && !rw,"reject unsupported load size");
        decode_inst=32'h00209063;#1;check(illegal && branch_type==0,"reject unsupported branch");
        decode_inst=32'h00000000;#1;check(illegal && !rw && !mw,"reject unknown opcode");

        imem.mem[0]=32'h11223344;imem.mem[255]=32'h55667788;
        ia=32'h00400000;#1;check(!ie && iq===32'h11223344,"IMEM first word");
        ia=32'h004003fc;#1;check(!ie && iq===32'h55667788,"IMEM last word");
        ia=32'h003ffffc;#1;check(ie && iq===0,"IMEM below range");
        ia=32'h00400400;#1;check(ie,"IMEM above range");
        ia=32'h00400002;#1;check(ie,"IMEM alignment");
        store(32'h10010000,32'h12345678);#1;check(!de && dq===32'h12345678,"DMEM first word");
        store(32'h100103fc,32'h87654321);#1;check(!de && dq===32'h87654321,"DMEM last word");
        store(32'h10010004,32'habcdef01);#1;check(dq===32'habcdef01,"DMEM adjacent word");
        store(32'h10010002,32'hffffffff);#1;check(de,"DMEM misalignment");
        check(dmem.mem[0]===32'h12345678 && dmem.mem[1]===32'habcdef01,"invalid write cannot alter neighbors");
        store(32'h10010400,32'hffffffff);#1;check(de,"DMEM above range");
        da=32'h1000fffc;#1;check(de,"DMEM below range");
        @(negedge clk);rst=1;
        @(posedge clk);#1;check(pc===32'h00400000 && rf.regs[31]===0,"reset after execution");
        check(dmem.mem[0]===32'h12345678,"reset does not erase loaded data");
        $display("P3_MODULES_PASS checks=%0d",checks);
        $finish;
    end
    initial begin #20000;$fatal(1,"module test timeout");end
endmodule
