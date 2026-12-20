`timescale 1ns/1ps
module tb_cpu;
    reg clk=0,rst=1;
    always #5 clk=~clk;
    wire [31:0] pc,inst,npc,rv1,rv2,imm,alu_result,wb,ma,md;
    wire branch_taken,rw,mw,mr,fault;
    wire [4:0] rd;
    wire [2:0] fc;
    single_cycle_cpu dut(clk,rst,pc,inst,npc,rv1,rv2,imm,alu_result,
                         branch_taken,rw,rd,wb,mw,mr,ma,md,fault,fc);
    reg [31:0] input_words[0:295],done_pc;
    integer offset;
    reg [31:0] initial_memory[0:255],expected[0:4];
    reg [8*64-1:0] case_name;
    reg [8*256-1:0] filename;
    integer i,j,step,trace,memfile,summary,got,config_file;
    reg [31:0] oldpc,oldinst,temp;
    initial begin
        case_name="random";
        config_file=$fopen("current_case.txt","r");
        if(config_file)begin got=$fscanf(config_file,"%s",case_name);$fclose(config_file);end
        got=$value$plusargs("CASE=%s",case_name);
        for(i=0;i<256;i=i+1)begin dut.u_imem.mem[i]=32'h00000013;dut.u_dmem.mem[i]=0;end
        // First block holds the default memory image. Other inputs replace only the array.
        $readmemh("data.txt",input_words,0,295);
        for(i=0;i<256;i=i+1)dut.u_dmem.mem[i]=input_words[i];
        case(case_name)
            "random": offset=0;
            "ascending": offset=256;
            "descending": offset=261;
            "duplicates": offset=266;
            "equal": offset=271;
            "signed": offset=276;
            "extremes": offset=281;
            "reference": offset=286;
            "instruction": offset=291;
            default: $fatal(1,"unknown case: %0s",case_name);
        endcase
        for(i=0;i<5;i=i+1)dut.u_dmem.mem[i]=input_words[offset+i];
        if(case_name=="instruction")begin
            $readmemb("test_binary.txt",dut.u_imem.mem,0,28);
            done_pc=32'h00400070;
        end else begin
            $readmemh("text.txt",dut.u_imem.mem,0,17);
            done_pc=32'h00400044;
        end
        for(i=0;i<256;i=i+1)initial_memory[i]=dut.u_dmem.mem[i];
        for(i=0;i<5;i=i+1)expected[i]=initial_memory[i];
        for(i=0;i<5;i=i+1)for(j=i+1;j<5;j=j+1)begin
            if($signed(expected[j])<$signed(expected[i]))begin temp=expected[i];expected[i]=expected[j];expected[j]=temp;end
        end
        $sformat(filename,"%0s_cpu_trace.csv",case_name);trace=$fopen(filename,"w");
        if(!trace)$fatal(1,"cannot create CPU trace");
        $fwrite(trace,"step,pc,instruction,next_pc");
        for(i=0;i<32;i=i+1)$fwrite(trace,",x%0d",i);
        for(i=0;i<256;i=i+1)$fwrite(trace,",m%0d",i);
        $fwrite(trace,"\n");
        repeat(2)@(posedge clk);
        @(negedge clk);rst=0;
        begin : execute
            for(step=0;step<10000;step=step+1)begin
                @(posedge clk);oldpc=pc;oldinst=inst;
                if(fault !== 0)begin $display("fault at pc=%08x code=%0d",pc,fc);$fatal(1,"unexpected CPU fault");end
                #1;
                if(^pc===1'bx)$fatal(1,"unknown PC");
                $fwrite(trace,"%0d,%08x,%08x,%08x",step,oldpc,oldinst,pc);
                for(i=0;i<32;i=i+1)begin
                    if(^dut.u_rf.regs[i]===1'bx)$fatal(1,"unknown register");
                    $fwrite(trace,",%08x",dut.u_rf.regs[i]);
                end
                for(i=0;i<256;i=i+1)begin
                    if(^dut.u_dmem.mem[i]===1'bx)$fatal(1,"unknown memory");
                    $fwrite(trace,",%08x",dut.u_dmem.mem[i]);
                end
                $fwrite(trace,"\n");
                if(oldpc==done_pc)disable execute;
            end
        end
        $fclose(trace);
        if(step>=10000)$fatal(1,"CPU cycle limit exceeded");
        if(case_name!="instruction")begin
            for(i=0;i<5;i=i+1)if(dut.u_dmem.mem[i]!==expected[i])$fatal(1,"incorrect signed sort");
        end
        for(i=5;i<256;i=i+1)if(dut.u_dmem.mem[i]!==initial_memory[i])$fatal(1,"non-target memory changed");
        $sformat(filename,"%0s_cpu_memory.hex",case_name);memfile=$fopen(filename,"w");
        for(i=0;i<256;i=i+1)$fwrite(memfile,"%08x\n",dut.u_dmem.mem[i]);
        $fclose(memfile);
        $sformat(filename,"%0s_cpu_summary.txt",case_name);summary=$fopen(filename,"w");
        $fwrite(summary,"engine=Vivado 2019.2 xsim\nsteps=%0d\narray=",step+1);
        for(i=0;i<5;i=i+1)begin
            if(i!=0)$fwrite(summary,",");$fwrite(summary,"%0d",$signed(dut.u_dmem.mem[i]));
        end
        $fwrite(summary,"\n");$fclose(summary);
        $display("CPU_TEST_PASS case=%0s steps=%0d",case_name,step+1);
        $finish;
    end
    initial begin #100100;$fatal(1,"CPU simulation timeout");end
endmodule
