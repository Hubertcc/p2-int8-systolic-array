`timescale 1ns/1ps
module tb_benchmark;
    localparam integer K=64, D=4;
    logic clk=0, rst=1;
    always #5 clk=~clk;

    logic start1=0, valid1=0, start4=0, valid4=0;
    logic [7:0] a1,b1;
    logic [31:0] a4,b4;
    wire ready1,ready4,out1,out4,done1,done4;
    wire signed [31:0] c1,c4;
    systolic_array #(.D(1)) serial(
        .clk(clk),.rst(rst),.start(start1),.valid(valid1),.ready_in(ready1),
        .k_len(9'd64),.a_lanes(a1),.b_lanes(b1),.ready_out(1'b1),
        .valid_out(out1),.data_out(c1),.done(done1),.busy()
    );
    systolic_array #(.D(4)) parallel_array(
        .clk(clk),.rst(rst),.start(start4),.valid(valid4),.ready_in(ready4),
        .k_len(9'd64),.a_lanes(a4),.b_lanes(b4),.ready_out(1'b1),
        .valid_out(out4),.data_out(c4),.done(done4),.busy()
    );
    integer a [0:D-1][0:K-1], b [0:K-1][0:D-1];
    integer expected [0:D-1][0:D-1];
    integer row,col,k,lane;
    integer first1=-1,last1=-1,first4=-1,last4=-1,edge_index=0;
    integer inputs1=0,inputs4=0,outputs1=0,outputs4=0;
    always @(posedge clk) begin
        edge_index++;
        if(edge_index>2000) $fatal(1,"benchmark timeout");
        if(valid1 && ready1) begin
            if(first1<0) first1=edge_index;
            inputs1++;
        end
        if(valid4 && ready4) begin
            if(first4<0) first4=edge_index;
            inputs4++;
        end
        if(out1) begin
            if(outputs1>=16 || c1!==expected[outputs1/D][outputs1%D])
                $fatal(1,"single PE output %0d value=%0d",outputs1,c1);
            outputs1++;
            last1=edge_index;
        end
        if(out4) begin
            if(outputs4>=16 || c4!==expected[outputs4/D][outputs4%D])
                $fatal(1,"array output %0d value=%0d",outputs4,c4);
            outputs4++;
            last4=edge_index;
        end
    end

    initial begin
        for(row=0;row<D;row++)
            for(k=0;k<K;k++) a[row][k]=(29*row+13*k+3)%256-128;
        for(k=0;k<K;k++)
            for(col=0;col<D;col++) b[k][col]=(37*col+19*k+7)%256-128;
        for(row=0;row<D;row++) for(col=0;col<D;col++) begin
            expected[row][col]=0;
            for(k=0;k<K;k++) expected[row][col]+=a[row][k]*b[k][col];
        end
        @(negedge clk); rst=0; start4=1;
        @(negedge clk); start4=0;
        for(k=0;k<K;k++) begin
            valid4=1;
            for(lane=0;lane<D;lane++) begin
                a4[8*lane+:8]=a[lane][k];
                b4[8*lane+:8]=b[k][lane];
            end
            @(negedge clk);
        end
        valid4=0;
        wait(done4);
        for(row=0;row<D;row++) for(col=0;col<D;col++) begin
            @(negedge clk); start1=1;
            @(negedge clk); start1=0;
            for(k=0;k<K;k++) begin
                valid1=1; a1=a[row][k]; b1=b[k][col];
                @(negedge clk);
            end
            valid1=0;
            wait(done1);
        end
        @(negedge clk);
        if(inputs1!=1024 || inputs4!=64 || outputs1!=16 || outputs4!=16 ||
           last1-first1+1!=1071 || last4-first4+1!=87)
            $fatal(1,"benchmark handshake/latency mismatch");
        $display("PASS benchmark MACs=1024 outputs_each=16 single_PE=%0d cycles array16_PE=%0d cycles speedup=%0.4f",
                 last1-first1+1,last4-first4+1,real'(last1-first1+1)/(last4-first4+1));
        $finish;
    end
endmodule
