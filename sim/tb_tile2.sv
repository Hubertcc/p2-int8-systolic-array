`timescale 1ns/1ps
module tb_tile2;
    logic clk=0,rst=1,start=0,valid=0,ready_out=1;
    logic [8:0] k_len=3;
    logic signed [7:0] a0,a1,b0,b1;
    wire ready_in,valid_out,busy,done;
    wire signed [31:0] data_out;
    tile2 dut(.*);
    always #5 clk=~clk;
    integer t,gap,k,n;
    task automatic check(input integer w,x,y,z);
        if(dut.c00!==w || dut.c01!==x || dut.c10!==y || dut.c11!==z)
            $fatal(1,"tile mismatch gap=%0d edge=%0d got=%0d,%0d,%0d,%0d",gap,t,
                   dut.c00,dut.c01,dut.c10,dut.c11);
    endtask
    initial begin
        $dumpfile("tile2.vcd"); $dumpvars(0,tb_tile2);
        for(gap=0;gap<=1;gap=gap+1) begin
            @(negedge clk); rst=0; start=1;
            for(t=0;t<=9+gap;t=t+1) begin
                @(negedge clk); start=0;
                k=t-((gap && t>=2)?1:0);
                valid=(k<3 && !(gap && t==1));
                case(k)
                    0: begin a0=1; a1=-4; b0=7; b1=-8; end
                    1: begin a0=-2; a1=5; b0=9; b1=10; end
                    2: begin a0=3; a1=-6; b0=-11; b1=12; end
                    default: begin a0=0; a1=0; b0=0; b1=0; end
                endcase
                if($test$plusargs("skew_fault") && t==0) b1=10;
                n=t-gap;
                @(posedge clk);
                if(valid_out!==(n>=6) || (valid && !ready_in)) $fatal(1,"interface");
                if(valid_out) case(n)
                    6: if(data_out!==-44) $fatal(1,"C00");
                    7: if(data_out!==8) $fatal(1,"C01");
                    8: if(data_out!==83) $fatal(1,"C10");
                    9: if(data_out!==10) $fatal(1,"C11");
                endcase
                #1;
                if(done!==(n==9) || busy!==(n!=9)) $fatal(1,"completion");
                if(t==0) check(0,0,0,0);
                else if(t==1) check(7,0,0,0);
                else if(t==2 && gap) check(7,-8,-28,0);
                // k=0 is already in flight when the bubble enters.
                else if(t==3 && gap) check(-11,-8,-28,32);
                else case(n)
                    2: check(-11,-8,-28,0);
                    3: check(-44,-28,17,32);
                    4: check(-44,8,83,82);
                    default: check(-44,8,83,10);
                endcase
                $display("gap=%0d edge=%0d acc=%0d,%0d,%0d,%0d done=%b",
                     gap,t,dut.c00,dut.c01,dut.c10,dut.c11,done);
            end
        end
        $display("PASS tile2 edges=21 outputs=8");
        $finish;
    end
endmodule
