module tb_REQ_NORMAL_CAPTURE;

    // DUT parameters
    parameter SIZE = 8;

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
    always #5 clk = ~clk;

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

    // Task to apply reset
    task automatic apply_reset();
        rst = 1'b1;
        din = '0;
        se  = 1'b0;
        si  = '0;
        @(negedge clk);
        rst = 1'b0;
        expected_q = '0;
        @(negedge clk);
    endtask

    // Task to perform a normal capture cycle (se=0, rst=0)
    task automatic normal_capture(input logic [SIZE-1:0] data);
        din = data;
        se  = 1'b0;
        si  = '0;
        @(negedge clk); // Drive away from posedge
        @(posedge clk);
        expected_q = data;
        #1; // Allow outputs to settle
    endtask

    // Task to check outputs against expected value
    task automatic check_outputs(input string scenario);
        if (q !== expected_q) begin
            $fatal(1, "FAIL: [REQ_NORMAL_CAPTURE] %s: q mismatch. Expected %0d, got %0d",
                   scenario, expected_q, q);
        end
        if (so !== expected_q) begin
            $fatal(1, "FAIL: [REQ_NORMAL_CAPTURE] %s: so mismatch. Expected %0d, got %0d",
                   scenario, expected_q, so);
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        clk = 1'b0;
        rst = 1'b0;
        din = '0;
        se  = 1'b0;
        si  = '0;
        expected_q = '0;

        // Apply reset to start from known state
        apply_reset();

        // Verify reset state
        check_outputs("after_reset");

        // --- Scenario: normal_zero ---
        // Capture zero value with se=0, rst=0
        normal_capture('0);
        check_outputs("normal_zero");

        // --- Scenario: normal_nonzero ---
        // Capture non-zero value with se=0, rst=0
        normal_capture(8'hA5);
        check_outputs("normal_nonzero");

        // --- Scenario: normal_distinct_inputs ---
        // Capture several distinct values to ensure no cross-coupling
        normal_capture(8'hFF);
        check_outputs("normal_distinct_inputs_FF");

        normal_capture(8'h55);
        check_outputs("normal_distinct_inputs_55");

        normal_capture(8'hAA);
        check_outputs("normal_distinct_inputs_AA");

        normal_capture(8'h01);
        check_outputs("normal_distinct_inputs_01");

        normal_capture(8'h10);
        check_outputs("normal_distinct_inputs_10");

        // Verify that after toggling se, normal capture still works correctly.
        // Set se=1 temporarily (scan mode), then return to se=0 and capture.
        se  = 1'b1;
        si  = 8'h3C;
        din = 8'h00;
        @(negedge clk);
        @(posedge clk);
        #1;
        // Note: q may have changed due to scan mode (si captured).
        // This is expected per specification. We do not check q here
        // because [REQ_NORMAL_CAPTURE] only governs se=0 behavior.

        // Return to normal mode and capture a new value.
        // This verifies that normal capture still functions after scan mode.
        normal_capture(8'h7E);
        check_outputs("normal_after_scan_toggle");

        // All checks passed
        $display("PASS: [REQ_NORMAL_CAPTURE]");
        $finish;
    end

endmodule
