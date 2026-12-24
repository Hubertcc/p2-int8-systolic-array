`timescale 1ns/1ps
module tb_pe;
    logic clk=0,clear,va,vb;
    logic signed [7:0] a,b;
    wire signed [7:0] east,south;
    wire va_next,vb_next,commit,overflow;
    wire signed [31:0] acc;
    pe dut(.*);
    always #5 clk = ~clk;
    integer count=0, last=0, prior=0, i,j;
    longint signed expected=0;
    bit ov=0;
    task automatic tick(input integer x,y,active,reset);
        begin
            @(negedge clk);
            clear=reset; va=active[0]; vb=active[1]; a=x; b=y;
            @(posedge clk); #1;
            if(reset) begin expected=0; ov=0; prior=0; end
            if(prior) expected=expected+last;
            if(expected>2147483647 || expected< -64'sd2147483648) ov=1;
            expected=$signed(expected[31:0]);
            if($test$plusargs("fault") && count==2) expected=expected+1;
            if(acc!==expected[31:0] || commit!==prior[0] || ov!==overflow)
                $fatal(1,"MAC mismatch cycle=%0d expected=%0d actual=%0d",count,expected,acc);
            if(va_next!==(!clear && va) || vb_next!==(!clear && vb) ||
               east!==(clear?8'd0:a) || south!==(clear?8'd0:b))
                $fatal(1,"hop mismatch cycle=%0d",count);
            prior=!reset && active==3;
            last=x*y;
            count=count+1;
        end
    endtask
    initial begin
        if($test$plusargs("wave")) begin
            $dumpfile("pe.vcd"); $dumpvars(0,tb_pe);
        end
        tick(0,0,0,1);
        tick(-128,-128,3,0);
        tick(7,9,0,0);
        tick(5,-3,3,0);
        tick(7,4,3,1); // cancel a pending write
        tick(-128,127,3,0);
        tick(4,5,1,0);
        tick(1,2,2,0);
        tick(0,0,0,1);
        for(i=0;i<3;i=i+1) tick(i-1,i+2,3,0);
        tick(0,0,0,0);
        tick(0,0,0,1);
        for(i=0;i<64;i=i+1) tick(i-32,2,3,0);
        tick(0,0,0,0);
        if(!$test$plusargs("wave")) begin
            tick(0,0,0,1);
            for(i=-128;i<128;i=i+1)
                for(j=-128;j<128;j=j+1) tick(i,j,3,0);
            tick(0,0,0,0);
            tick(0,0,0,1);
            repeat(131072) tick(-128,-128,3,0);
            tick(0,0,0,0);
            if(!overflow) $fatal(1,"positive wrap missing");
            tick(0,0,0,1);
            repeat(132105) tick(-128,127,3,0);
            tick(0,0,0,0);
            if(!overflow) $fatal(1,"negative wrap missing");
        end
        $display("PASS PE cycles=%0d",count);
        $finish;
    end
endmodule
