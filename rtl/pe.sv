// One registered hop, independent of the local MAC writeback.
module mac(input logic clk, clear, valid,
           input logic signed [7:0] a,b,
           output logic signed [31:0] acc,
           output logic commit, overflow);
    logic signed [15:0] product;
    logic pending;
    wire signed [32:0] total = {acc[31],acc} + {{17{product[15]}},product};
    always_ff @(posedge clk) begin
        if (clear) begin
            pending <= 0;
            product <= 0;
            acc <= 0;
            commit <= 0;
            overflow <= 0;
        end else begin
            pending <= valid;
            commit <= pending;
            if (valid) product <= a*b;
            if (pending) begin
                acc <= total[31:0];
                if (total[32] != total[31]) overflow <= 1;
            end
        end
    end
endmodule

module pe(input logic clk,clear,va,vb,
          input logic signed [7:0] a,b,
          output logic va_next,vb_next,
          output logic signed [7:0] east,south,
          output wire signed [31:0] acc,
          output wire commit, overflow);
    always_ff @(posedge clk) begin
        va_next <= !clear && va;
        vb_next <= !clear && vb;
        east <= clear ? 0 : a;
        south <= clear ? 0 : b;
    end
    mac u_mac(clk,clear,va && vb,a,b,acc,commit,overflow);
endmodule
