// Output-stationary square tile. Lane zero occupies the least significant byte.
module systolic_array #(parameter integer D = 4)(
    input logic clk, rst, start,
    input logic [8:0] k_len,
    input logic valid, ready_out,
    input logic [8*D-1:0] a_lanes, b_lanes,
    output wire ready_in, valid_out,
    output wire signed [31:0] data_out,
    output logic busy, done
);
    localparam integer OUTPUTS = D*D;
    localparam integer INDEX_W = (OUTPUTS > 1) ? $clog2(OUTPUTS) : 1;
    localparam integer DRAIN = 2*D-1;
    typedef enum logic [1:0] {IDLE, FEED, FLUSH, READ} state_t;
    state_t state;
    logic [8:0] remaining;
    logic [$clog2(DRAIN+1)-1:0] drain_remaining;
    logic [INDEX_W-1:0] read_index;
    wire launch = state == IDLE && start && k_len >= 1 && k_len <= 256;
    wire clear = rst || launch;
    assign ready_in = state == FEED && !rst;
    assign valid_out = state == READ && !rst;
    wire take = ready_in && valid;

    wire signed [7:0] a [0:D-1][0:D], b [0:D][0:D-1];
    wire va [0:D-1][0:D], vb [0:D][0:D-1];
    wire signed [31:0] acc [0:OUTPUTS-1];
    wire [OUTPUTS-1:0] commit;
    assign data_out = acc[read_index];

    // Lane i travels through i boundary registers before entering the grid.
    for (genvar lane=0; lane<D; lane++) begin : boundary
        wire [7:0] west [0:lane], north [0:lane];
        wire present [0:lane];
        assign west[0] = a_lanes[8*lane+:8];
        assign north[0] = b_lanes[8*lane+:8];
        assign present[0] = take;
        for (genvar hop=1; hop<=lane; hop++) begin : delay_lane
            logic [7:0] west_q, north_q;
            logic present_q;
            always_ff @(posedge clk) begin
                present_q <= !clear && present[hop-1];
                west_q <= west[hop-1];
                north_q <= north[hop-1];
            end
            assign west[hop] = west_q;
            assign north[hop] = north_q;
            assign present[hop] = present_q;
        end
        assign a[lane][0] = west[lane];
        assign b[0][lane] = north[lane];
        assign va[lane][0] = present[lane];
        assign vb[0][lane] = present[lane];
    end

    for (genvar row=0; row<D; row++) begin : rows
        for (genvar col=0; col<D; col++) begin : columns
            localparam integer CELL = row*D+col;
            pe cell_pe(
                .clk(clk), .clear(clear), .va(va[row][col]), .vb(vb[row][col]),
                .a(a[row][col]), .b(b[row][col]),
                .va_next(va[row][col+1]), .vb_next(vb[row+1][col]),
                .east(a[row][col+1]), .south(b[row+1][col]),
                .acc(acc[CELL]), .commit(commit[CELL]), .overflow()
            );
        end
    end

    always_ff @(posedge clk) begin
        done <= 0;
        if (rst) begin
            state <= IDLE;
            busy <= 0;
            remaining <= 0;
            drain_remaining <= 0;
            read_index <= 0;
        end else case (state)
            IDLE: if (launch) begin
                state <= FEED;
                busy <= 1;
                read_index <= 0;
                remaining <= k_len;
            end
            FEED: if (take) begin
                remaining <= remaining - 1'b1;
                if (remaining == 1) begin
                    state <= FLUSH;
                    drain_remaining <= DRAIN;
                end
            end
            FLUSH: begin
                drain_remaining <= drain_remaining - 1'b1;
                if (drain_remaining == 1) state <= READ;
            end
            READ: if (ready_out) begin
                if (read_index == OUTPUTS-1) begin
                    state <= IDLE;
                    busy <= 0;
                    done <= 1;
                end else read_index <= read_index + 1'b1;
            end
        endcase
    end
endmodule
