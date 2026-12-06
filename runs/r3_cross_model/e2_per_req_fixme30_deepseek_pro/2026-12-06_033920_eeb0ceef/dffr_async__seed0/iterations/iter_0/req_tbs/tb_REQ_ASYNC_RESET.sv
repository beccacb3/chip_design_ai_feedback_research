module tb_REQ_ASYNC_RESET;

    // Testbench parameters
    localparam SIZE = 4;
    localparam CLK_PERIOD = 10;
    localparam SETUP_TIME = 2;
    localparam HOLD_TIME  = 2;

    // DUT signals
    logic [SIZE-1:0] din;
    logic            clk;
    logic            rst;
    wire  [SIZE-1:0] q;
    logic            se;
    logic [SIZE-1:0] si;
    wire  [SIZE-1:0] so;

    // Expected value tracking
    logic [SIZE-1:0] expected_q;

    // Clock generation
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

    // Check that so always equals q
    always @(q) begin
        if (so !== q) begin
            $fatal(1, "FAIL: [REQ_ASYNC_RESET] so output does not match q. Expected: %0h, Got: %0h", q, so);
        end
    end

    // Task to apply reset and verify
    task automatic apply_reset_and_check();
        // Apply reset
        rst = 1'b1;
        #(SETUP_TIME);
        // Check that q and so are immediately 0
        if (q !== {SIZE{1'b0}}) begin
            $fatal(1, "FAIL: [REQ_ASYNC_RESET] q not reset to 0 immediately after rst assertion. Got: %0h", q);
        end
        if (so !== {SIZE{1'b0}}) begin
            $fatal(1, "FAIL: [REQ_ASYNC_RESET] so not reset to 0 immediately after rst assertion. Got: %0h", so);
        end
        expected_q = {SIZE{1'b0}};
        // De-assert reset
        rst = 1'b0;
        #(HOLD_TIME);
    endtask

    // Task to apply a normal clock cycle and check
    task automatic apply_clock_normal(input logic [SIZE-1:0] data);
        din = data;
        se = 1'b0;
        si = {SIZE{1'b0}};
        @(posedge clk);
        #(HOLD_TIME);
        expected_q = data;
        if (q !== expected_q) begin
            $fatal(1, "FAIL: [REQ_ASYNC_RESET] q mismatch after normal clock cycle. Expected: %0h, Got: %0h", expected_q, q);
        end
        if (so !== expected_q) begin
            $fatal(1, "FAIL: [REQ_ASYNC_RESET] so mismatch after normal clock cycle. Expected: %0h, Got: %0h", expected_q, so);
        end
    endtask

    // Task to apply a scan clock cycle and check
    task automatic apply_clock_scan(input logic [SIZE-1:0] scan_data);
        din = {SIZE{1'b0}};
        se = 1'b1;
        si = scan_data;
        @(posedge clk);
        #(HOLD_TIME);
        expected_q = scan_data;
        if (q !== expected_q) begin
            $fatal(1, "FAIL: [REQ_ASYNC_RESET] q mismatch after scan clock cycle. Expected: %0h, Got: %0h", expected_q, q);
        end
        if (so !== expected_q) begin
            $fatal(1, "FAIL: [REQ_ASYNC_RESET] so mismatch after scan clock cycle. Expected: %0h, Got: %0h", expected_q, so);
        end
    endtask

    // Task to check reset while clock is low
    task automatic test_reset_clock_low();
        $display("Test: Reset while clock is low");
        // Setup: load a known value
        apply_clock_normal(4'hA);
        // Wait for clock to go low
        @(negedge clk);
        #(SETUP_TIME);
        // Assert reset while clock is low
        rst = 1'b1;
        #(SETUP_TIME);
        if (q !== {SIZE{1'b0}}) begin
            $fatal(1, "FAIL: [REQ_ASYNC_RESET] reset_clock_low: q not reset to 0. Got: %0h", q);
        end
        if (so !== {SIZE{1'b0}}) begin
            $fatal(1, "FAIL: [REQ_ASYNC_RESET] reset_clock_low: so not reset to 0. Got: %0h", so);
        end
        expected_q = {SIZE{1'b0}};
        // De-assert reset
        rst = 1'b0;
        #(HOLD_TIME);
        // Verify that after reset de-assertion, normal operation resumes
        apply_clock_normal(4'h5);
    endtask

    // Task to check reset while clock is high
    task automatic test_reset_clock_high();
        $display("Test: Reset while clock is high");
        // Setup: load a known value
        apply_clock_normal(4'hB);
        // Wait for clock to go high
        @(posedge clk);
        #(SETUP_TIME);
        // Assert reset while clock is high
        rst = 1'b1;
        #(SETUP_TIME);
        if (q !== {SIZE{1'b0}}) begin
            $fatal(1, "FAIL: [REQ_ASYNC_RESET] reset_clock_high: q not reset to 0. Got: %0h", q);
        end
        if (so !== {SIZE{1'b0}}) begin
            $fatal(1, "FAIL: [REQ_ASYNC_RESET] reset_clock_high: so not reset to 0. Got: %0h", so);
        end
        expected_q = {SIZE{1'b0}};
        // De-assert reset
        rst = 1'b0;
        #(HOLD_TIME);
        // Verify that after reset de-assertion, normal operation resumes
        apply_clock_normal(4'h6);
    endtask

    // Task to check reset in normal mode
    task automatic test_reset_normal_mode();
        $display("Test: Reset in normal mode");
        // Setup: load a known value in normal mode
        apply_clock_normal(4'hC);
        // Assert reset
        apply_reset_and_check();
        // Verify normal mode operation after reset
        apply_clock_normal(4'h3);
        apply_clock_normal(4'h7);
    endtask

    // Task to check reset in scan mode
    task automatic test_reset_scan_mode();
        $display("Test: Reset in scan mode");
        // Setup: load a known value in scan mode
        apply_clock_scan(4'hD);
        // Assert reset
        apply_reset_and_check();
        // Verify scan mode operation after reset
        apply_clock_scan(4'hE);
        apply_clock_scan(4'hF);
    endtask

    // Task to check that reset overrides scan enable
    task automatic test_reset_overrides_scan();
        $display("Test: Reset overrides scan enable");
        // Setup: load a known value
        apply_clock_normal(4'h1);
        // Set up for scan mode but assert reset
        se = 1'b1;
        si = 4'hF;
        din = 4'h0;
        rst = 1'b1;
        #(SETUP_TIME);
        if (q !== {SIZE{1'b0}}) begin
            $fatal(1, "FAIL: [REQ_ASYNC_RESET] reset_scan_mode: q not reset to 0 when reset asserted during scan mode. Got: %0h", q);
        end
        if (so !== {SIZE{1'b0}}) begin
            $fatal(1, "FAIL: [REQ_ASYNC_RESET] reset_scan_mode: so not reset to 0 when reset asserted during scan mode. Got: %0h", so);
        end
        expected_q = {SIZE{1'b0}};
        rst = 1'b0;
        #(HOLD_TIME);
        // Verify scan mode still works after reset
        apply_clock_scan(4'h9);
    endtask

    // Task to check that reset is level-sensitive (not edge-triggered)
    task automatic test_reset_level_sensitive();
        $display("Test: Reset is level-sensitive");
        // Setup: load a known value
        apply_clock_normal(4'h2);
        // Assert reset and hold it
        rst = 1'b1;
        #(SETUP_TIME);
        if (q !== {SIZE{1'b0}}) begin
            $fatal(1, "FAIL: [REQ_ASYNC_RESET] reset level-sensitive: q not 0 when rst held high. Got: %0h", q);
        end
        // Try to clock in new data while reset is held
        din = 4'hA;
        se = 1'b0;
        @(posedge clk);
        #(HOLD_TIME);
        if (q !== {SIZE{1'b0}}) begin
            $fatal(1, "FAIL: [REQ_ASYNC_RESET] reset level-sensitive: q changed while rst held high. Got: %0h", q);
        end
        // Try scan mode while reset is held
        se = 1'b1;
        si = 4'hB;
        @(posedge clk);
        #(HOLD_TIME);
        if (q !== {SIZE{1'b0}}) begin
            $fatal(1, "FAIL: [REQ_ASYNC_RESET] reset level-sensitive: q changed in scan mode while rst held high. Got: %0h", q);
        end
        expected_q = {SIZE{1'b0}};
        // De-assert reset
        rst = 1'b0;
        #(HOLD_TIME);
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        clk = 1'b0;
        rst = 1'b0;
        din = {SIZE{1'b0}};
        se  = 1'b0;
        si  = {SIZE{1'b0}};
        expected_q = {SIZE{1'b0}};

        // Wait for initial stabilization
        #(CLK_PERIOD);

        // Apply initial reset to put DUT in known state
        apply_reset_and_check();

        // Run all test scenarios
        test_reset_clock_low();
        test_reset_clock_high();
        test_reset_normal_mode();
        test_reset_scan_mode();
        test_reset_overrides_scan();
        test_reset_level_sensitive();

        // All tests passed
        $display("PASS: [REQ_ASYNC_RESET]");
        $finish;
    end

endmodule
