module tb_REQ_WB_ACKNOWLEDGE;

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

    // DUT Instance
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

    // Clock Generation
    initial begin
        i_clk = 0;
        forever #5 i_clk = ~i_clk; // 10 time units clock period
    end

    // Test Procedure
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

        // Test Case 1: Acknowledge on valid bus cycle with strobe
        i_wb_cyc = 1;
        i_wb_stb = 1;
        i_wb_we = 1; // Write operation
        i_wb_data = 32'hA5A5A5A5; // Sample data
        #10; // Wait for one clock cycle
        if (!o_wb_ack) begin
            $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] Acknowledge not asserted after valid write cycle.");
        end

        // Test Case 2: No acknowledge when no strobe
        i_wb_stb = 0; // Disable strobe
        #10; // Wait for one clock cycle
        if (o_wb_ack) begin
            $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] Acknowledge asserted without strobe.");
        end

        // Test Case 3: Acknowledge on valid bus cycle with strobe (read operation)
        i_wb_stb = 1; // Enable strobe
        i_wb_we = 0; // Read operation
        #10; // Wait for one clock cycle
        if (!o_wb_ack) begin
            $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] Acknowledge not asserted after valid read cycle.");
        end

        // Test Case 4: No acknowledge when no cycle
        i_wb_cyc = 0; // Disable cycle
        #10; // Wait for one clock cycle
        if (o_wb_ack) begin
            $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] Acknowledge asserted without active cycle.");
        end

        // End of tests
        $display("PASS: [REQ_WB_ACKNOWLEDGE]");
        $finish;
    end

endmodule
