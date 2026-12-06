module tb_REQ_WB_STALL;

    // Parameters
    localparam BW = 32;

    // DUT Signals
    reg i_clk;
    reg i_rst;
    reg i_ce;
    reg i_wb_cyc;
    reg i_wb_stb;
    reg i_wb_we;
    reg [(BW-1):0] i_wb_data;
    wire o_wb_ack;
    wire o_wb_stall;
    wire [(BW-1):0] o_wb_data;
    wire o_int;

    // Instantiate the DUT
    ziptimer #(.BW(BW)) dut (
        .i_clk(i_clk),
        .i_rst(i_rst),
        .i_ce(i_ce),
        .i_wb_cyc(i_wb_cyc),
        .i_wb_stb(i_wb_stb),
        .i_wb_we(i_wb_we),
        .i_wb_data(i_wb_data),
        .o_wb_ack(o_wb_ack),
        .o_wb_stall(o_wb_stall),
        .o_wb_data(o_wb_data),
        .o_int(o_int)
    );

    // Clock generation
    initial begin
        i_clk = 0;
        forever #5 i_clk = ~i_clk; // 10 time units clock period
    end

    // Test procedure
    initial begin
        // Initialize signals
        i_rst = 1;
        i_ce = 0;
        i_wb_cyc = 0;
        i_wb_stb = 0;
        i_wb_we = 0;
        i_wb_data = 0;

        // Release reset
        #10;
        i_rst = 0;

        // Check stall condition
        check_stall_deasserted();

        // Finish simulation
        $display("PASS: [REQ_WB_STALL]");
        $finish;
    end

    // Task to check stall condition
    task check_stall_deasserted;
        // Wait for a clock cycle to ensure DUT has settled
        @(posedge i_clk);
        
        // Check that o_wb_stall is always 0
        if (o_wb_stall !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WB_STALL] o_wb_stall is asserted.");
        end

        // Perform a write operation to ensure DUT is ready
        i_wb_cyc = 1;
        i_wb_stb = 1;
        i_wb_we = 1;
        i_wb_data = 32'hA5A5A5A5; // Example data
        @(posedge i_clk);
        
        // Acknowledge the write operation
        if (o_wb_ack !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_WB_STALL] Write operation not acknowledged.");
        end

        // Check stall condition again
        if (o_wb_stall !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WB_STALL] o_wb_stall is asserted after write.");
        end

        // End write operation
        i_wb_cyc = 0;
        i_wb_stb = 0;
        i_wb_we = 0;
        @(posedge i_clk);

        // Final check for stall condition
        if (o_wb_stall !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WB_STALL] o_wb_stall is asserted after operations.");
        end
    endtask

endmodule
