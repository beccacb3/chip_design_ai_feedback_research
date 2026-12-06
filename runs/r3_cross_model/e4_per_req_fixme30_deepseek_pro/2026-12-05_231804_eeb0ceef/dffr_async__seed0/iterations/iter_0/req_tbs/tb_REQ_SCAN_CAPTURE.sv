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
    wire [SIZE-1:0] q;
    logic se;
    logic [SIZE-1:0] si;
    wire [SIZE-1:0] so;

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
        input logic [SIZE-1:0] scan_input,
        input string scenario_name
    );
        // Setup: ensure reset is deasserted and se is high
        rst = 0;
        se = 1;
        si = scan_input;
        din = ~scan_input; // Set din to opposite to verify si is selected
        expected_q = scan_input;

        // Wait for setup time before clock edge
        #(SETUP_TIME);

        // Apply clock edge
        @(posedge clk);

        // Wait for hold time after clock edge
        #(HOLD_TIME);

        // Check q output
        if (q !== expected_q) begin
            $fatal(1, "FAIL: [REQ_SCAN_CAPTURE] %s: q mismatch. Expected %0h, got %0h",
                   scenario_name, expected_q, q);
        end

        // Check so output (should equal q)
        if (so !== expected_q) begin
            $fatal(1, "FAIL: [REQ_SCAN_CAPTURE] %s: so mismatch. Expected %0h, got %0h",
                   scenario_name, expected_q, so);
        end

        // Verify so equals q
        if (so !== q) begin
            $fatal(1, "FAIL: [REQ_SCAN_CAPTURE] %s: so does not equal q. so=%0h, q=%0h",
                   scenario_name, so, q);
        end
    endtask

    // Task to verify scan mode does not capture din
    task automatic verify_scan_ignores_din(
        input logic [SIZE-1:0] scan_val,
        input logic [SIZE-1:0] din_val
    );
        rst = 0;
        se = 1;
        si = scan_val;
        din = din_val;
        expected_q = scan_val;

        #(SETUP_TIME);
        @(posedge clk);
        #(HOLD_TIME);

        if (q !== expected_q) begin
            $fatal(1, "FAIL: [REQ_SCAN_CAPTURE] scan_ignores_din: q mismatch. Expected %0h, got %0h",
                   expected_q, q);
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        din = '0;
        si = '0;
        se = 0;
        rst = 0;
        expected_q = '0;

        // Apply reset to start from known state
        apply_reset();

        // Verify reset state
        if (q !== '0) begin
            $fatal(1, "FAIL: [REQ_SCAN_CAPTURE] After reset, q should be 0, got %0h", q);
        end

        // Test 1: scan_zero - Capture zero through scan
        check_scan_capture('0, "scan_zero");

        // Test 2: scan_nonzero - Capture non-zero pattern through scan
        check_scan_capture(8'hA5, "scan_nonzero");

        // Test 3: scan_distinct_inputs - Verify multiple distinct scan inputs
        check_scan_capture(8'hFF, "scan_distinct_inputs_FF");
        check_scan_capture(8'h00, "scan_distinct_inputs_00");
        check_scan_capture(8'h55, "scan_distinct_inputs_55");
        check_scan_capture(8'hAA, "scan_distinct_inputs_AA");
        check_scan_capture(8'h12, "scan_distinct_inputs_12");
        check_scan_capture(8'h34, "scan_distinct_inputs_34");

        // Additional verification: scan mode ignores din
        verify_scan_ignores_din(8'h5A, 8'hA5);
        verify_scan_ignores_din(8'h0F, 8'hF0);
        verify_scan_ignores_din(8'h33, 8'hCC);

        // Verify that after scan operations, normal operation still works
        // (brief sanity check that se=0 captures din)
        rst = 0;
        se = 0;
        din = 8'h77;
        expected_q = 8'h77;
        #(SETUP_TIME);
        @(posedge clk);
        #(HOLD_TIME);
        if (q !== expected_q) begin
            $fatal(1, "FAIL: [REQ_SCAN_CAPTURE] normal_mode_after_scan: q mismatch. Expected %0h, got %0h",
                   expected_q, q);
        end

        // All checks passed
        $display("PASS: [REQ_SCAN_CAPTURE]");
        $finish;
    end

endmodule
