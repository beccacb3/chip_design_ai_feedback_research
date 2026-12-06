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

    // Check outputs against expected value
    task automatic check_outputs(input string scenario);
        if (q !== expected_q) begin
            $fatal(1, "FAIL: [REQ_ASYNC_RESET] %s: q mismatch. Expected %0d, got %0d",
                   scenario, expected_q, q);
        end
        if (so !== expected_q) begin
            $fatal(1, "FAIL: [REQ_ASYNC_RESET] %s: so mismatch. Expected %0d, got %0d",
                   scenario, expected_q, so);
        end
    endtask

    // Apply reset and verify immediate effect
    task automatic apply_reset_and_check(input string scenario);
        // Assert reset
        rst = 1'b1;
        expected_q = '0;
        #(SETUP_TIME);
        check_outputs(scenario);
        #(HOLD_TIME);
        // Deassert reset
        rst = 1'b0;
        #(SETUP_TIME);
    endtask

    // Initialize DUT to a known non-zero state
    task automatic initialize_dut(input string scenario);
        // Ensure reset is deasserted
        rst = 1'b0;
        se  = 1'b0;
        // Apply a non-zero value through normal operation
        din = {SIZE{1'b1}};
        @(posedge clk);
        #(SETUP_TIME);
        expected_q = din;
        check_outputs({scenario, " - initialization"});
    endtask

    // Initialize DUT to a known non-zero state in scan mode
    task automatic initialize_dut_scan(input string scenario);
        // Ensure reset is deasserted
        rst = 1'b0;
        se  = 1'b1;
        // Apply a non-zero value through scan operation
        si = {SIZE{1'b1}};
        @(posedge clk);
        #(SETUP_TIME);
        expected_q = si;
        check_outputs({scenario, " - scan initialization"});
    endtask

    // Main test sequence
    initial begin
        // Initialize all inputs
        clk = 1'b0;
        rst = 1'b0;
        din = '0;
        se  = 1'b0;
        si  = '0;
        expected_q = '0;

        // Wait for initial stabilization
        #(CLK_PERIOD);

        // ============================================
        // Scenario 1: reset_clock_low
        // Verify asynchronous reset when clock is low
        // ============================================
        begin
            string scenario = "reset_clock_low";
            // Initialize DUT to non-zero value
            initialize_dut(scenario);
            // Ensure clock is low
            clk = 1'b0;
            #(SETUP_TIME);
            // Apply reset and verify immediate effect
            apply_reset_and_check(scenario);
        end

        // ============================================
        // Scenario 2: reset_clock_high
        // Verify asynchronous reset when clock is high
        // ============================================
        begin
            string scenario = "reset_clock_high";
            // Initialize DUT to non-zero value
            initialize_dut(scenario);
            // Ensure clock is high
            @(posedge clk);
            #(SETUP_TIME);
            // Apply reset and verify immediate effect
            apply_reset_and_check(scenario);
        end

        // ============================================
        // Scenario 3: reset_normal_mode
        // Verify asynchronous reset in normal mode (se=0)
        // ============================================
        begin
            string scenario = "reset_normal_mode";
            // Set normal mode
            se = 1'b0;
            // Initialize DUT to non-zero value
            initialize_dut(scenario);
            // Apply reset and verify immediate effect
            apply_reset_and_check(scenario);
            // Verify that after reset deassertion, normal operation resumes
            din = 4'b1010;
            @(posedge clk);
            #(SETUP_TIME);
            expected_q = din;
            check_outputs({scenario, " - post-reset normal operation"});
        end

        // ============================================
        // Scenario 4: reset_scan_mode
        // Verify asynchronous reset in scan mode (se=1)
        // ============================================
        begin
            string scenario = "reset_scan_mode";
            // Set scan mode
            se = 1'b1;
            // Initialize DUT to non-zero value via scan
            initialize_dut_scan(scenario);
            // Apply reset and verify immediate effect
            apply_reset_and_check(scenario);
            // Verify that after reset deassertion, scan operation resumes
            si = 4'b0101;
            @(posedge clk);
            #(SETUP_TIME);
            expected_q = si;
            check_outputs({scenario, " - post-reset scan operation"});
        end

        // ============================================
        // Additional corner case: Reset assertion during clock edge
        // Verify reset overrides clock edge
        // ============================================
        begin
            string scenario = "reset_during_clock_edge";
            // Initialize DUT to non-zero value
            se = 1'b0;
            initialize_dut(scenario);
            // Set din to a different value
            din = 4'b1100;
            // Assert reset just before clock edge
            rst = 1'b1;
            expected_q = '0;
            #(SETUP_TIME);
            check_outputs({scenario, " - reset before edge"});
            // Apply clock edge while reset is asserted
            @(posedge clk);
            #(SETUP_TIME);
            // Output should remain 0, not capture din
            check_outputs({scenario, " - reset during edge"});
            // Deassert reset
            rst = 1'b0;
            #(SETUP_TIME);
        end

        // ============================================
        // Additional corner case: Reset assertion from power-up
        // Verify reset works immediately from unknown state
        // ============================================
        begin
            string scenario = "reset_from_powerup";
            // Assert reset immediately
            rst = 1'b1;
            expected_q = '0;
            #(SETUP_TIME);
            check_outputs(scenario);
            // Deassert reset
            rst = 1'b0;
            #(SETUP_TIME);
        end

        // ============================================
        // Additional corner case: Glitch-free reset behavior
        // Verify reset deassertion doesn't cause spurious changes
        // ============================================
        begin
            string scenario = "reset_deassertion_stable";
            // Initialize DUT to non-zero value
            se = 1'b0;
            initialize_dut(scenario);
            // Assert reset
            rst = 1'b1;
            expected_q = '0;
            #(SETUP_TIME);
            check_outputs({scenario, " - reset asserted"});
            // Deassert reset
            rst = 1'b0;
            #(SETUP_TIME);
            // Value should remain 0 until next clock edge
            check_outputs({scenario, " - reset deasserted, before clock"});
            // Apply clock edge with new data
            din = 4'b0011;
            @(posedge clk);
            #(SETUP_TIME);
            expected_q = din;
            check_outputs({scenario, " - after clock edge"});
        end

        // All tests passed
        $display("PASS: [REQ_ASYNC_RESET]");
        $finish;
    end

endmodule
