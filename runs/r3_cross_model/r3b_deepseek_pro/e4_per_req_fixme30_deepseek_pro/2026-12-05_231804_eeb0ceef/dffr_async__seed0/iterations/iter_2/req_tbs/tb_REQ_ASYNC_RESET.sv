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
            $fatal(1, "FAIL: [REQ_ASYNC_RESET] %s: q mismatch. Expected %0h, got %0h",
                   scenario, expected_q, q);
        end
        if (so !== expected_q) begin
            $fatal(1, "FAIL: [REQ_ASYNC_RESET] %s: so mismatch. Expected %0h, got %0h",
                   scenario, expected_q, so);
        end
    endtask

    // Apply reset and verify immediate clearing while reset is asserted
    task automatic test_reset_immediate(input string scenario, input logic clk_state);
        logic [SIZE-1:0] pre_reset_val;
        // Set up non-zero value in DUT
        rst = 1'b0;
        se  = 1'b0;
        din = '1;
        si  = '0;
        // Force clock to desired state
        clk = clk_state;
        #(SETUP_TIME);
        // Write a known value to establish initial state
        @(posedge clk);
        #(HOLD_TIME);
        expected_q = din;
        check_outputs({scenario, " - before reset"});

        // Now assert reset while clock is in specified state
        clk = clk_state;
        #(SETUP_TIME);
        rst = 1'b1;
        expected_q = '0;
        // Check immediately after reset assertion (asynchronous behavior)
        #(1); // Small delay for propagation
        check_outputs({scenario, " - immediately after reset assertion"});

        // Hold reset for a while and keep checking
        #(CLK_PERIOD);
        check_outputs({scenario, " - during reset hold"});

        // Deassert reset
        rst = 1'b0;
        #(HOLD_TIME);
        // After reset deassertion, q remains at 0 until next clock edge
        expected_q = '0;
        check_outputs({scenario, " - after reset deassertion, before clock edge"});

        // Next clock edge should capture din (se=0)
        @(posedge clk);
        #(HOLD_TIME);
        expected_q = din;
        check_outputs({scenario, " - after clock edge captures din"});
    endtask

    // Test reset priority over normal operation
    task automatic test_reset_priority_normal();
        logic [SIZE-1:0] test_val;
        test_val = 4'b1010;

        // Setup: write a known value
        rst = 1'b0;
        se  = 1'b0;
        din = test_val;
        si  = '0;
        @(posedge clk);
        #(HOLD_TIME);
        expected_q = test_val;
        check_outputs("reset_priority_normal - initial write");

        // Now set up din for next write, but assert reset before clock edge
        din = 4'b0101;
        #(SETUP_TIME);
        rst = 1'b1;
        expected_q = '0;
        #(1);
        check_outputs("reset_priority_normal - reset asserted, overrides din setup");

        // While reset is high, change din - should have no effect
        din = 4'b1111;
        #(CLK_PERIOD/2);
        check_outputs("reset_priority_normal - din change during reset ignored");

        // Deassert reset
        rst = 1'b0;
        #(HOLD_TIME);
        // After reset deassertion, q remains at 0
        expected_q = '0;
        check_outputs("reset_priority_normal - after reset deassertion");

        // Next clock edge should capture din
        @(posedge clk);
        #(HOLD_TIME);
        expected_q = din;
        check_outputs("reset_priority_normal - after clock edge captures din");
    endtask

    // Test reset priority over scan operation
    task automatic test_reset_priority_scan();
        logic [SIZE-1:0] test_val;
        test_val = 4'b1100;

        // Setup: write a known value in normal mode
        rst = 1'b0;
        se  = 1'b0;
        din = test_val;
        si  = '0;
        @(posedge clk);
        #(HOLD_TIME);
        expected_q = test_val;
        check_outputs("reset_priority_scan - initial write");

        // Switch to scan mode, set up si for next write
        se  = 1'b1;
        si  = 4'b0011;
        #(SETUP_TIME);
        // Assert reset before clock edge - should override scan mode
        rst = 1'b1;
        expected_q = '0;
        #(1);
        check_outputs("reset_priority_scan - reset asserted in scan mode");

        // While reset is high, change si - should have no effect
        si = 4'b1111;
        #(CLK_PERIOD/2);
        check_outputs("reset_priority_scan - si change during reset ignored");

        // Deassert reset
        rst = 1'b0;
        #(HOLD_TIME);
        // After reset deassertion, q remains at 0
        expected_q = '0;
        check_outputs("reset_priority_scan - after reset deassertion in scan mode");

        // Next clock edge should capture si (since se is still high)
        @(posedge clk);
        #(HOLD_TIME);
        expected_q = si;
        check_outputs("reset_priority_scan - after clock edge captures si");
    endtask

    // Test reset assertion during clock high and low
    task automatic test_reset_clock_states();
        // Test reset assertion when clock is low
        test_reset_immediate("reset_clock_low", 1'b0);

        // Test reset assertion when clock is high
        test_reset_immediate("reset_clock_high", 1'b1);
    endtask

    // Test that reset clears output regardless of previous state
    task automatic test_reset_from_various_states();
        logic [SIZE-1:0] test_vals [] = '{4'b0001, 4'b0010, 4'b0100, 4'b1000,
                                          4'b1111, 4'b1010, 4'b0101, 4'b0000};

        foreach (test_vals[i]) begin
            // Write test value in normal mode
            rst = 1'b0;
            se  = 1'b0;
            din = test_vals[i];
            @(posedge clk);
            #(HOLD_TIME);
            expected_q = test_vals[i];
            check_outputs($sformatf("reset_from_state_%0d - initial write", i));

            // Assert reset
            rst = 1'b1;
            expected_q = '0;
            #(1);
            check_outputs($sformatf("reset_from_state_%0d - after reset", i));

            // Deassert reset
            rst = 1'b0;
            #(HOLD_TIME);
            // After reset deassertion, q remains at 0
            expected_q = '0;
            check_outputs($sformatf("reset_from_state_%0d - after reset deassertion", i));

            // Next clock edge captures din
            @(posedge clk);
            #(HOLD_TIME);
            expected_q = din;
            check_outputs($sformatf("reset_from_state_%0d - after clock edge", i));
        end
    endtask

    // Test glitch-like reset pulse
    task automatic test_reset_pulse();
        logic [SIZE-1:0] test_val;
        test_val = 4'b1010;

        // Write initial value
        rst = 1'b0;
        se  = 1'b0;
        din = test_val;
        @(posedge clk);
        #(HOLD_TIME);
        expected_q = test_val;
        check_outputs("reset_pulse - initial write");

        // Apply very short reset pulse (less than clock period)
        rst = 1'b1;
        expected_q = '0;
        #(1);
        check_outputs("reset_pulse - during pulse");
        rst = 1'b0;
        #(HOLD_TIME);
        // After pulse, q remains at 0
        expected_q = '0;
        check_outputs("reset_pulse - after pulse");

        // Verify normal operation resumes
        din = 4'b0101;
        @(posedge clk);
        #(HOLD_TIME);
        expected_q = din;
        check_outputs("reset_pulse - normal operation after pulse");
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        clk = 1'b0;
        rst = 1'b0;
        se  = 1'b0;
        din = '0;
        si  = '0;
        expected_q = '0;

        // Wait for initial stabilization
        #(CLK_PERIOD * 2);

        // Run all test scenarios
        $display("Starting REQ_ASYNC_RESET tests...");

        // Scenario: reset_clock_low
        $display("  Testing reset_clock_low...");
        test_reset_immediate("reset_clock_low", 1'b0);

        // Scenario: reset_clock_high
        $display("  Testing reset_clock_high...");
        test_reset_immediate("reset_clock_high", 1'b1);

        // Scenario: reset_normal_mode
        $display("  Testing reset_normal_mode...");
        test_reset_priority_normal();

        // Scenario: reset_scan_mode
        $display("  Testing reset_scan_mode...");
        test_reset_priority_scan();

        // Additional corner cases
        $display("  Testing reset from various states...");
        test_reset_from_various_states();

        $display("  Testing reset pulse...");
        test_reset_pulse();

        // All tests passed
        $display("PASS: [REQ_ASYNC_RESET]");
        $finish;
    end

endmodule
