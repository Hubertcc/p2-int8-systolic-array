// Timing fixture only. Launch and capture registers model synchronous neighbors.
module timing_harness #(parameter integer D=4)(
    input wire clk, rst, start, valid, ready_out,
    input wire [8:0] k_len,
    input wire [8*D-1:0] a_lanes,b_lanes,
    output logic ready_in,valid_out,busy,done,
    output logic [31:0] data_out
);
    wire buffered_clk;
    BUFG clock_buffer(.I(clk),.O(buffered_clk));

    logic rst_q,start_q,valid_q,ready_out_q;
    logic [8:0] k_q;
    logic [8*D-1:0] a_q,b_q;
    wire ready_core,valid_core,busy_core,done_core;
    wire [31:0] data_core;
    always_ff @(posedge buffered_clk) begin
        {rst_q,start_q,valid_q,ready_out_q,k_q,a_q,b_q} <=
            {rst,start,valid,ready_out,k_len,a_lanes,b_lanes};
        {ready_in,valid_out,busy,done,data_out} <=
            {ready_core,valid_core,busy_core,done_core,data_core};
    end
    (* keep_hierarchy="yes" *) systolic_array #(.D(D)) core(
        .clk(buffered_clk),.rst(rst_q),.start(start_q),.valid(valid_q),
        .ready_out(ready_out_q),.k_len(k_q),.a_lanes(a_q),.b_lanes(b_q),
        .ready_in(ready_core),.valid_out(valid_core),.busy(busy_core),
        .done(done_core),.data_out(data_core)
    );
endmodule
