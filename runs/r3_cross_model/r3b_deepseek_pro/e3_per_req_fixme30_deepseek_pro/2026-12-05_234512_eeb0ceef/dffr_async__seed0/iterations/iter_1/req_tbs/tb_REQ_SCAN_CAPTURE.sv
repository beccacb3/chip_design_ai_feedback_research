module tb_REQ_SCAN_CAPTURE;
    // Testbench parameters
    localparam SIZE = 8;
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
        clk = 1'b0;
        forever #(CLK_PERIOD/2) clk = ~clk;
    end

    // Main test sequence
    initial begin
        // Initialize all inputs
        din = {SIZE{1'b0}};
        si  = {SIZE{1'b0}};
        se  = 1'b0;
        rst = 1'b1;
        expected_q = {SIZE{1'b0}};

        // Apply reset and wait for it to take effect
        @(posedge clk);
        #(SETUP_TIME);
        rst = 1'b0;

        // Wait a few cycles to ensure reset is deasserted
        repeat(2) @(posedge clk);

        // ------------------------------------------------------------
        // Test 1: scan_zero - Scan capture of all zeros
        // ------------------------------------------------------------
        test_scan_capture("scan_zero", {SIZE{1'b0}});

        // ------------------------------------------------------------
        // Test 2: scan_nonzero - Scan capture of all ones
        // ------------------------------------------------------------
        test_scan_capture("scan_nonzero", {SIZE{1'b1}});

        // ------------------------------------------------------------
        // Test 3: scan_distinct_inputs - Scan capture of alternating pattern
        // ------------------------------------------------------------
        test_scan_capture("scan_distinct_inputs", 8'b10101010);

        // ------------------------------------------------------------
        // Test 4: scan_distinct_inputs - Scan capture of another distinct pattern
        // ------------------------------------------------------------
        test_scan_capture("scan_distinct_inputs_2", 8'b01010101);

        // ------------------------------------------------------------
        // Test 5: Verify that scan capture works after normal operation
        // ------------------------------------------------------------
        // First do a normal capture
        se = 1'b0;
        din = 8'b11110000;
        expected_q = din;
        @(posedge clk);
        #(HOLD_TIME);
        check_outputs("normal_capture_before_scan");

        // Then do a scan capture
        test_scan_capture("scan_after_normal", 8'b00001111);

        // ------------------------------------------------------------
        // Test 6: Verify that scan capture works with different SIZE patterns
        // ------------------------------------------------------------
        test_scan_capture("scan_pattern_0x55", 8'h55);
        test_scan_capture("scan_pattern_0xAA", 8'hAA);
        test_scan_capture("scan_pattern_0x0F", 8'h0F);
        test_scan_capture("scan_pattern_0xF0", 8'hF0);

        // All tests passed
        $display("PASS: [REQ_SCAN_CAPTURE]");
        $finish;
    end

    // ------------------------------------------------------------
    // Task: test_scan_capture
    // Description: Tests scan capture behavior for a given scan input value
    // ------------------------------------------------------------
    task automatic test_scan_capture(string test_name, logic [SIZE-1:0] scan_value);
        // Ensure rst is deasserted
        rst = 1'b0;

        // Set up scan mode
        se = 1'b1;
        si = scan_value;
        din = ~scan_value; // Set din to opposite to verify si is selected

        // Expected value after clock edge
        expected_q = scan_value;

        // Wait for clock edge
        @(posedge clk);

        // Allow time for outputs to settle
        #(HOLD_TIME);

        // Check outputs
        check_outputs(test_name);
    endtask

    // ------------------------------------------------------------
    // Task: check_outputs
    // Description: Checks q and so against expected_q
    // ------------------------------------------------------------
    task automatic check_outputs(string test_name);
        if (q !== expected_q) begin
            $fatal(1, "FAIL: [REQ_SCAN_CAPTURE] Test '%s': q mismatch. Expected %h, got %h",
                   test_name, expected_q, q);
        end

        if (so !== expected_q) begin
            $fatal(1, "FAIL: [REQ_SCAN_CAPTURE] Test '%s': so mismatch. Expected %h, got %h",
                   test_name, expected_q, so);
        end

        // Verify that so equals q (as per specification: so is continuously assigned to q)
        if (so !== q) begin
            $fatal(1, "FAIL: [REQ_SCAN_CAPTURE] Test '%s': so (%h) does not equal q (%h)",
                   test_name, so, q);
        end
    endtask

endmodule
