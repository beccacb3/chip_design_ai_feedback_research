module tb_REQ_SCAN_CAPTURE;
    // Testbench parameters
    localparam SIZE = 8;
    localparam CLK_PERIOD = 10;
    localparam SETUP_TIME = 2;
    localparam HOLD_TIME = 2;

    // DUT signals
    logic [SIZE-1:0] din;
    logic clk;
    logic rst;
    logic [SIZE-1:0] q;
    logic se;
    logic [SIZE-1:0] si;
    logic [SIZE-1:0] so;

    // Expected value tracking
    logic [SIZE-1:0] expected_q;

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

    // Clock generation
    initial begin
        clk = 0;
        forever #(CLK_PERIOD/2) clk = ~clk;
    end

    // Task to apply reset
    task automatic apply_reset();
        rst = 1;
        din = '0;
        si = '0;
        se = 0;
        expected_q = '0;
        repeat(2) @(posedge clk);
        rst = 0;
        @(posedge clk);
    endtask

    // Task to perform scan capture and check
    task automatic check_scan_capture(
        input [SIZE-1:0] scan_input,
        input [SIZE-1:0] data_input,
        input string scenario_name
    );
        // Setup inputs away from clock edge
        @(negedge clk);
        se = 1;
        si = scan_input;
        din = data_input;
        expected_q = scan_input;

        // Wait for positive edge
        @(posedge clk);

        // Allow for propagation delay
        #(HOLD_TIME);

        // Check q output
        if (q !== expected_q) begin
            $fatal(1, "FAIL: [REQ_SCAN_CAPTURE] %s: q mismatch. Expected %h, got %h",
                   scenario_name, expected_q, q);
        end

        // Check so output (should equal q)
        if (so !== q) begin
            $fatal(1, "FAIL: [REQ_SCAN_CAPTURE] %s: so mismatch. Expected %h, got %h",
                   scenario_name, q, so);
        end

        // Verify that din was NOT captured (q should be si, not din)
        if (q === din && din !== scan_input) begin
            $fatal(1, "FAIL: [REQ_SCAN_CAPTURE] %s: q captured din instead of si. q=%h, din=%h, si=%h",
                   scenario_name, q, din, scan_input);
        end

        $display("PASS: [REQ_SCAN_CAPTURE] %s check passed (si=%h, q=%h, so=%h)",
                 scenario_name, scan_input, q, so);
    endtask

    // Task to verify scan mode persists correctly
    task automatic verify_scan_persistence(
        input [SIZE-1:0] first_scan,
        input [SIZE-1:0] second_scan,
        input string scenario_name
    );
        // First scan capture
        check_scan_capture(first_scan, ~first_scan, {scenario_name, "_first"});

        // Second scan capture with different value
        check_scan_capture(second_scan, ~second_scan, {scenario_name, "_second"});

        // Verify q holds the second scan value
        #(HOLD_TIME);
        if (q !== second_scan) begin
            $fatal(1, "FAIL: [REQ_SCAN_CAPTURE] %s: q did not hold second scan value. Expected %h, got %h",
                   scenario_name, second_scan, q);
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize all inputs
        din = '0;
        si = '0;
        se = 0;
        rst = 0;
        expected_q = '0;

        // Apply reset to start from known state
        apply_reset();

        // Verify reset state
        if (q !== '0) begin
            $fatal(1, "FAIL: [REQ_SCAN_CAPTURE] After reset, q is not zero. Got %h", q);
        end
        if (so !== '0) begin
            $fatal(1, "FAIL: [REQ_SCAN_CAPTURE] After reset, so is not zero. Got %h", so);
        end

        $display("INFO: Reset verified, starting scan capture tests");

        // Test 1: scan_zero - Capture zero through scan
        check_scan_capture('0, '1, "scan_zero");

        // Test 2: scan_nonzero - Capture non-zero pattern through scan
        check_scan_capture(8'hA5, 8'h5A, "scan_nonzero");

        // Test 3: scan_distinct_inputs - Verify scan captures si, not din
        check_scan_capture(8'hFF, 8'h00, "scan_distinct_inputs_FF_vs_00");
        check_scan_capture(8'h00, 8'hFF, "scan_distinct_inputs_00_vs_FF");
        check_scan_capture(8'h33, 8'hCC, "scan_distinct_inputs_33_vs_CC");
        check_scan_capture(8'hCC, 8'h33, "scan_distinct_inputs_CC_vs_33");

        // Test 4: Verify scan mode works after normal operation
        @(negedge clk);
        se = 0;
        din = 8'hAB;
        expected_q = 8'hAB;
        @(posedge clk);
        #(HOLD_TIME);
        if (q !== expected_q) begin
            $fatal(1, "FAIL: [REQ_SCAN_CAPTURE] Normal capture failed. Expected %h, got %h",
                   expected_q, q);
        end

        // Now switch to scan mode and verify it overrides normal operation
        check_scan_capture(8'hCD, 8'hEF, "scan_after_normal_op");

        // Test 5: Multiple consecutive scan captures
        verify_scan_persistence(8'h11, 8'h22, "scan_consecutive");

        // Test 6: Scan with all ones and all zeros patterns
        check_scan_capture({SIZE{1'b1}}, {SIZE{1'b0}}, "scan_all_ones");
        check_scan_capture({SIZE{1'b0}}, {SIZE{1'b1}}, "scan_all_zeros");

        // Test 7: Verify scan capture with alternating bit patterns
        check_scan_capture(8'h55, 8'hAA, "scan_alternating_55");
        check_scan_capture(8'hAA, 8'h55, "scan_alternating_AA");

        // Test 8: Verify so always equals q during scan operations
        @(negedge clk);
        se = 1;
        si = 8'h99;
        din = 8'h66;
        expected_q = 8'h99;
        @(posedge clk);
        #(HOLD_TIME);
        if (so !== q) begin
            $fatal(1, "FAIL: [REQ_SCAN_CAPTURE] so does not equal q during scan. so=%h, q=%h", so, q);
        end

        // Test 9: Verify scan capture with reset deasserted and se=1
        // This is the core requirement: posedge clk, rst=0, se=1 => q=si
        @(negedge clk);
        rst = 0;
        se = 1;
        si = 8'h7E;
        din = 8'h81;
        expected_q = 8'h7E;
        @(posedge clk);
        #(HOLD_TIME);
        if (q !== expected_q) begin
            $fatal(1, "FAIL: [REQ_SCAN_CAPTURE] Core requirement failed: q should be si when rst=0, se=1. Expected %h, got %h",
                   expected_q, q);
        end

        // Test 10: Verify scan capture with maximum width boundary values
        check_scan_capture(8'h01, 8'hFE, "scan_boundary_01");
        check_scan_capture(8'h80, 8'h7F, "scan_boundary_80");

        $display("PASS: [REQ_SCAN_CAPTURE]");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #1000;
        $fatal(1, "FAIL: [REQ_SCAN_CAPTURE] Simulation timeout - tests did not complete");
    end

endmodule
