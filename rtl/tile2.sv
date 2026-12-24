// Teaching tile. One pair of A columns and B rows per accepted input.
module tile2(input logic clk,rst,start,valid,ready_out,
             input logic [8:0] k_len,
             input logic signed [7:0] a0,a1,b0,b1,
             output wire ready_in,valid_out,
             output logic signed [31:0] data_out,
             output logic busy,done);
    typedef enum logic [1:0] {IDLE,FEED,DRAIN,READ} state_t;
    state_t state;
    logic [8:0] left;
    logic [1:0] delay_count,index_out;
    wire launch = state==IDLE && start && k_len>=1 && k_len<=256;
    wire clear = rst || launch;
    assign ready_in = state==FEED && !rst;
    assign valid_out = state==READ && !rst;
    wire take = valid && ready_in;
    logic signed [7:0] a_skew,b_skew;
    logic skew_valid;
    wire signed [7:0] a01,a11,b10,b11;
    wire va01,va11,vb10,vb11;
    wire signed [31:0] c00,c01,c10,c11;
    pe p00(clk,clear,take,take,a0,b0,va01,vb10,a01,b10,c00,,);
    pe p01(clk,clear,va01,skew_valid,a01,b_skew,,vb11,,b11,c01,,);
    pe p10(clk,clear,skew_valid,vb10,a_skew,b10,va11,,a11,,c10,,);
    pe p11(clk,clear,va11,vb11,a11,b11,,,,,c11,,);
    always_comb begin
        case(index_out)
            0: data_out=c00;
            1: data_out=c01;
            2: data_out=c10;
            default: data_out=c11;
        endcase
    end
    always_ff @(posedge clk) begin
        skew_valid <= !clear && take;
        a_skew <= a1;
        b_skew <= b1;
        done <= 0;
        if (rst) begin
            state <= IDLE;
            busy <= 0;
            index_out <= 0;
            left <= 0;
            delay_count <= 0;
        end else case(state)
            IDLE: if(launch) begin
                busy <= 1;
                left <= k_len;
                index_out <= 0;
                state <= FEED;
            end
            FEED: if(take) begin
                left <= left-1;
                if(left==1) begin
                    delay_count <= 3; // two hops plus MAC writeback
                    state <= DRAIN;
                end
            end
            DRAIN: begin
                delay_count <= delay_count-1;
                if(delay_count==1) state <= READ;
            end
            READ: if(ready_out) begin
                index_out <= index_out+1;
                if(index_out==3) begin
                    done <= 1;
                    busy <= 0;
                    state <= IDLE;
                end
            end
        endcase
    end
endmodule
