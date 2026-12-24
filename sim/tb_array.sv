`timescale 1ns/1ps
module tb_array #(parameter integer D = 4);
    localparam integer OUTPUTS = D*D, DEPTH = 2*D-1;
    logic clk=0, rst=1, start=0, valid=0, ready_out=0;
    logic [8:0] k_len=0;
    logic [8*D-1:0] a_lanes=0,b_lanes=0;
    wire ready_in, valid_out, busy, done;
    wire signed [31:0] data_out;
    systolic_array #(.D(D)) dut(.*);
    always #5 clk = ~clk;

    integer case_id=-1, cycle=0;
    logic [DEPTH-1:0] history=0;
    // All cells on a diagonal receive the same accepted k on the same edge.
    integer writes [0:DEPTH-1];

    task automatic step(
        input bit reset, launch_signal, send_data, read_ready,
        input integer k_config,
        input logic [8*D-1:0] a_word, b_word,
        input bit expect_in, expect_out, expect_busy, expect_done, new_job,
        input integer expected_data
    );
        logic [OUTPUTS-1:0] expected_commit;
        integer row, diagonal;
        begin
            @(negedge clk);
            rst=reset; start=launch_signal; valid=send_data; ready_out=read_ready;
            k_len=k_config; a_lanes=a_word; b_lanes=b_word;
            @(posedge clk);
            if(ready_in!==expect_in || valid_out!==expect_out)
                $fatal(1,"case=%0d edge=%0d ready/valid",case_id,cycle);
            if(expect_out && data_out!==expected_data)
                $fatal(1,"case=%0d edge=%0d expected=%0d got=%0d",
                        case_id,cycle,expected_data,data_out);
            expected_commit=0;
            if(reset || new_job) begin
                history=0;
                for(diagonal=0; diagonal<DEPTH; diagonal++) writes[diagonal]=0;
            end else begin
                if(history!=0) begin
                    for(row=0; row<D; row++)
                        expected_commit[row*D+:D]=history[row+:D];
                    for(diagonal=0; diagonal<DEPTH; diagonal++)
                        if(history[diagonal]) writes[diagonal]++;
                end
                history={history[DEPTH-2:0],send_data && expect_in};
            end
            #1;
            if(dut.commit!==expected_commit)
                $fatal(1,"case=%0d edge=%0d commit expected=%h got=%h",
                        case_id,cycle,expected_commit,dut.commit);
            if(done!==expect_done || busy!==expect_busy)
                $fatal(1,"case=%0d edge=%0d busy/done",case_id,cycle);
            cycle++;
        end
    endtask

    // Cancel during FEED, FLUSH and READ. A subsequent complete job checks that
    // each reset discarded all in-flight and unread state.
    task automatic abort_job(input integer phase);
        integer wait_edge;
        begin
            step(0,1,1,1,phase==0 ? 2 : 1,0,0,0,0,1,0,1,0);
            step(0,0,1,1,1,{D{8'h80}},{D{8'h80}},1,0,1,0,0,0);
            if(phase==2)
                for(wait_edge=0; wait_edge<DEPTH; wait_edge++)
                    step(0,0,0,0,0,0,0,0,0,1,0,0,0);
            step(1,1,1,1,1,0,0,0,0,0,0,0,0);
            step(0,0,1,1,1,0,0,0,0,0,0,0,0);
        end
    endtask

    integer fd, count, random_count, checked=0, outputs=0;
    integer elements, gap, stall, expected, seq_index, first_cycle, input_gaps, output_stalls;
    integer k_index, out_index, gap_index, drain_index, phase;
    logic [8*D-1:0] vector_a, vector_b;
    string vectors, wave;
    initial begin
        if(!$value$plusargs("vectors=%s",vectors)) $fatal(1,"missing vectors");
        fd=$fopen(vectors,"r");
        if(!fd || $fscanf(fd,"%d",random_count)!=1) $fatal(1,"invalid manifest");
        count=random_count==0 ? 5 : random_count;
        if($value$plusargs("wave=%s",wave)) begin
            $dumpfile(wave); $dumpvars(0,tb_array);
        end
        step(1,0,0,0,0,0,0,0,0,0,0,0,0);
        if(!random_count) begin
            step(0,1,1,1,0,0,0,0,0,0,0,0,0);
            step(0,1,1,1,257,0,0,0,0,0,0,0,0);
        end
        for(case_id=0; case_id<count; case_id++) begin
            if(!random_count && case_id<3) abort_job(case_id);
            if($fscanf(fd,"%d",elements)!=1 || elements<1 || elements>256)
                $fatal(1,"missing/invalid K case=%0d",case_id);
            step(0,1,1,1,elements,0,0,0,0,1,0,1,0);
            input_gaps=0;
            output_stalls=0;
            for(k_index=0; k_index<elements; k_index++) begin
                if($fscanf(fd,"%h %h %d",vector_a,vector_b,gap)!=3 || gap<0 || gap>3)
                    $fatal(1,"invalid input case=%0d k=%0d",case_id,k_index);
                for(gap_index=0; gap_index<gap; gap_index++)
                    step(0,0,0,1,0,0,0,1,0,1,0,0,0);
                if(k_index==0) first_cycle=cycle;
                else input_gaps+=gap;
                // A busy start with a conflicting K must have no effect.
                step(0,1,1,1,256,vector_a,vector_b,1,0,1,0,0,0);
            end
            for(drain_index=0; drain_index<DEPTH; drain_index++)
                step(0,1,1,1,1,0,0,0,0,1,0,0,0);
            for(seq_index=0; seq_index<DEPTH; seq_index++)
                if(writes[seq_index]!=elements)
                    $fatal(1,"case=%0d wrong write count on PE diagonal=%0d",case_id,seq_index);
            for(out_index=0; out_index<OUTPUTS; out_index++) begin
                if($fscanf(fd,"%d %d",expected,stall)!=2 || stall<0 || stall>3)
                    $fatal(1,"invalid answer case=%0d output=%0d",case_id,out_index);
                if($test$plusargs("bad_answer") && case_id==0 && out_index==0)
                    expected++;
                output_stalls+=stall;
                for(gap_index=0; gap_index<stall; gap_index++)
                    step(0,1,1,0,1,0,0,0,1,1,0,0,expected);
                step(0,1,0,1,1,0,0,0,1,out_index!=OUTPUTS-1,
                     out_index==OUTPUTS-1,0,expected);
                outputs++;
            end
            if(cycle-first_cycle!=elements+DEPTH+OUTPUTS+input_gaps+output_stalls)
                $fatal(1,"case=%0d latency",case_id);
            if(!random_count) $display("directed %0d K=%0d cycles=%0d",case_id,elements,cycle-first_cycle);
            checked++;
        end
        if($fscanf(fd,"%s",vectors)==1) $fatal(1,"trailing vectors");
        $fclose(fd);
        step(0,0,1,1,1,0,0,0,0,0,0,0,0);
        $display("PASS array cases=%0d outputs=%0d cycles=%0d", checked, outputs, cycle);
        $finish;
    end
endmodule
