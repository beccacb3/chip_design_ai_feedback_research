module tb_REQ_NORMAL_CAPTURE;

    // DUT parameters
    localparam SIZE = 8;

    // DUT signals
    logic [SIZE-1:0] din;
    logic            clk;
    logic            rst;
    logic [SIZE-1:0] q;
    logic            se;
    logic [SIZE-1:0] si;
    logic [SIZE-1:0] so;

    // Expected value tracking
    logic [SIZE-1:0] expected_q;

    // Clock generation
    localparam CLK_PERIOD = 10;
    initial clk = 1'b0;
    always #(CLK_PERIOD/2) clk = ~clk;

    // DUT instantiation
    dffr_async #(.SIZE(SIZE)) dut (
        .din(din),
        .clk(clk),
        .rst(rst),
        .q(q),
        .se(se),
        .si(si),
        .so(so)
    );

    // Task to apply reset and verify
    task automatic apply_reset();
        rst = 1'b1;
        din = '0;
        se  = 1'b0;
        si  = '0;
        @(posedge clk);
        #1; // small delay to allow reset to propagate
        if (q !== '0) begin
            $fatal(1, "FAIL: [REQ_NORMAL_CAPTURE] After async reset, q should be 0, got %0d", q);
        end
        if (so !== '0) begin
            $fatal(1, "FAIL: [REQ_NORMAL_CAPTURE] After async reset, so should be 0, got %0d", so);
        end
        rst = 1'b0;
        expected_q = '0;
    endtask

    // Task to perform a normal capture cycle
    task automatic normal_capture(input logic [SIZE-1:0] data);
        // Ensure we are in normal mode
        se  = 1'b0;
        rst = 1'b0;
        din = data;
        si  = '1; // set si to non-zero to ensure it is not captured
        @(posedge clk);
        #1; // small delay to allow DUT to update
        expected_q = data;
        if (q !== expected_q) begin
            $fatal(1, "FAIL: [REQ_NORMAL_CAPTURE] q mismatch: expected %0d, got %0d", expected_q, q);
        end
        if (so !== expected_q) begin
            $fatal(1, "FAIL: [REQ_NORMAL_CAPTURE] so mismatch: expected %0d, got %0d", expected_q, so);
        end
    endtask

    // Task to verify that q and so hold their value when no capture occurs
    task automatic verify_hold(input logic [SIZE-1:0] expected_val);
        #1;
        if (q !== expected_val) begin
            $fatal(1, "FAIL: [REQ_NORMAL_CAPTURE] q should hold value %0d, got %0d", expected_val, q);
        end
        if (so !== expected_val) begin
            $fatal(1, "FAIL: [REQ_NORMAL_CAPTURE] so should hold value %0d, got %0d", expected_val, so);
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize inputs
        din = '0;
        se  = 1'b0;
        si  = '0;
        rst = 1'b1;
        expected_q = '0;

        // Wait a few clock cycles with reset asserted
        repeat(3) @(posedge clk);
        #1;
        if (q !== '0) begin
            $fatal(1, "FAIL: [REQ_NORMAL_CAPTURE] q should be 0 during reset, got %0d", q);
        end
        if (so !== '0) begin
            $fatal(1, "FAIL: [REQ_NORMAL_CAPTURE] so should be 0 during reset, got %0d", so);
        end

        // Release reset
        rst = 1'b0;
        @(posedge clk);
        #1;
        // After reset release, q should still be 0 until next posedge
        if (q !== '0) begin
            $fatal(1, "FAIL: [REQ_NORMAL_CAPTURE] After reset release, q should remain 0, got %0d", q);
        end

        // Apply reset again to start clean
        apply_reset();

        // =============================================
        // Scenario: normal_zero
        // Capture zero value with se=0, rst=0
        // =============================================
        $display("Running normal_zero test...");
        normal_capture('0);
        // Verify hold after capture
        @(negedge clk); // move away from edge
        verify_hold('0);

        // =============================================
        // Scenario: normal_nonzero
        // Capture non-zero value with se=0, rst=0
        // =============================================
        $display("Running normal_nonzero test...");
        normal_capture(8'hA5);
        @(negedge clk);
        verify_hold(8'hA5);

        // Capture another non-zero value
        normal_capture(8'h5A);
        @(negedge clk);
        verify_hold(8'h5A);

        // =============================================
        // Scenario: normal_distinct_inputs
        // Capture multiple distinct values sequentially
        // =============================================
        $display("Running normal_distinct_inputs test...");
        normal_capture(8'h00);
        @(negedge clk);
        verify_hold(8'h00);

        normal_capture(8'hFF);
        @(negedge clk);
        verify_hold(8'hFF);

        normal_capture(8'h33);
        @(negedge clk);
        verify_hold(8'h33);

        normal_capture(8'hCC);
        @(negedge clk);
        verify_hold(8'hCC);

        normal_capture(8'h55);
        @(negedge clk);
        verify_hold(8'h55);

        normal_capture(8'hAA);
        @(negedge clk);
        verify_hold(8'hAA);

        // =============================================
        // Additional corner case: Verify that se=1 does NOT capture din
        // (This confirms normal capture is disabled when se=1)
        // =============================================
        $display("Verifying se=1 prevents normal capture...");
        // First capture a known value
        normal_capture(8'h12);
        @(negedge clk);
        verify_hold(8'h12);

        // Now set se=1 and change din, value should not be captured
        se  = 1'b1;
        din = 8'hED;
        si  = 8'h34; // scan data
        @(posedge clk);
        #1;
        // q should now be si (scan data), not din
        if (q !== 8'h34) begin
            $fatal(1, "FAIL: [REQ_NORMAL_CAPTURE] With se=1, q should capture si (0x34), got 0x%0h", q);
        end
        if (so !== 8'h34) begin
            $fatal(1, "FAIL: [REQ_NORMAL_CAPTURE] With se=1, so should capture si (0x34), got 0x%0h", so);
        end
        expected_q = 8'h34;

        // Return to normal mode and verify normal capture resumes
        se  = 1'b0;
        din = 8'h78;
        @(posedge clk);
        #1;
        expected_q = 8'h78;
        if (q !== expected_q) begin
            $fatal(1, "FAIL: [REQ_NORMAL_CAPTURE] After returning to normal mode, q mismatch: expected 0x%0h, got 0x%0h", expected_q, q);
        end
        if (so !== expected_q) begin
            $fatal(1, "FAIL: [REQ_NORMAL_CAPTURE] After returning to normal mode, so mismatch: expected 0x%0h, got 0x%0h", expected_q, so);
        end

        // =============================================
        // Corner case: Verify that rst overrides normal capture
        // =============================================
        $display("Verifying rst overrides normal capture...");
        apply_reset();
        normal_capture(8'hAB);
        @(negedge clk);
        verify_hold(8'hAB);

        // Assert reset asynchronously (not at posedge)
        #3;
        rst = 1'b1;
        #1;
        if (q !== '0) begin
            $fatal(1, "FAIL: [REQ_NORMAL_CAPTURE] Async reset should immediately clear q, got 0x%0h", q);
        end
        if (so !== '0) begin
            $fatal(1, "FAIL: [REQ_NORMAL_CAPTURE] Async reset should immediately clear so, got 0x%0h", so);
        end
        expected_q = '0;
        rst = 1'b0;

        // =============================================
        // All tests passed
        // =============================================
        $display("PASS: [REQ_NORMAL_CAPTURE]");
        $finish;
    end

endmodule
