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
    localparam CLK_PERIOD = 10;
    initial clk = 0;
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
        rst = 1;
        din = '0;
        se  = 0;
        si  = '0;
        expected_q = '0;
        repeat(2) @(posedge clk);
        // Check reset value
        if (q !== '0 || so !== '0) begin
            $fatal(1, "FAIL: [REQ_NORMAL_CAPTURE] After async reset, q=%0d, so=%0d, expected 0", q, so);
        end
        rst = 0;
        @(negedge clk); // Move away from edge
    endtask

    // Task to perform a normal capture cycle
    task automatic normal_capture(input logic [SIZE-1:0] data);
        // Setup inputs away from clock edge
        din = data;
        se  = 0;
        si  = '0; // si should be ignored
        expected_q = data;
        @(negedge clk); // Ensure setup time
        @(posedge clk); // Capture edge
        #1; // Small delay for output to settle
        // Check outputs
        if (q !== expected_q) begin
            $fatal(1, "FAIL: [REQ_NORMAL_CAPTURE] After normal capture, q=%0d, expected=%0d", q, expected_q);
        end
        if (so !== expected_q) begin
            $fatal(1, "FAIL: [REQ_NORMAL_CAPTURE] After normal capture, so=%0d, expected=%0d", so, expected_q);
        end
        @(negedge clk); // Move away from edge for next operation
    endtask

    // Task to verify that se=1 does not affect normal capture when se=0
    task automatic verify_se_isolation();
        logic [SIZE-1:0] test_data;
        test_data = 8'hA5;
        // First, set se=1 and si to some value, but don't clock
        se = 1;
        si = 8'hFF;
        din = test_data;
        @(negedge clk);
        // Now switch to se=0 and capture
        se = 0;
        expected_q = test_data;
        @(posedge clk);
        #1;
        if (q !== expected_q) begin
            $fatal(1, "FAIL: [REQ_NORMAL_CAPTURE] se isolation failed: q=%0d, expected=%0d", q, expected_q);
        end
        if (so !== expected_q) begin
            $fatal(1, "FAIL: [REQ_NORMAL_CAPTURE] se isolation failed: so=%0d, expected=%0d", so, expected_q);
        end
        @(negedge clk);
    endtask

    // Main test sequence
    initial begin
        // Initialize all inputs
        din = '0;
        se  = 0;
        si  = '0;
        rst = 0;
        expected_q = '0;

        // Apply reset to start from known state
        apply_reset();

        // Test scenario: normal_zero
        $display("Running test: normal_zero");
        normal_capture(8'h00);

        // Test scenario: normal_nonzero
        $display("Running test: normal_nonzero");
        normal_capture(8'hFF);

        // Test scenario: normal_distinct_inputs
        $display("Running test: normal_distinct_inputs");
        normal_capture(8'hA5);
        normal_capture(8'h5A);
        normal_capture(8'h33);
        normal_capture(8'hCC);

        // Verify that se=1 does not interfere with normal capture when se=0
        $display("Running test: se isolation");
        verify_se_isolation();

        // Verify multiple consecutive captures
        $display("Running test: consecutive captures");
        normal_capture(8'h01);
        normal_capture(8'h02);
        normal_capture(8'h04);
        normal_capture(8'h08);
        normal_capture(8'h10);
        normal_capture(8'h20);
        normal_capture(8'h40);
        normal_capture(8'h80);

        // Verify that q and so track each other
        $display("Running test: q and so tracking");
        din = 8'hAB;
        se  = 0;
        expected_q = 8'hAB;
        @(negedge clk);
        @(posedge clk);
        #1;
        if (q !== so) begin
            $fatal(1, "FAIL: [REQ_NORMAL_CAPTURE] q=%0d and so=%0d do not match", q, so);
        end

        // All tests passed
        $display("PASS: [REQ_NORMAL_CAPTURE]");
        $finish;
    end

endmodule
