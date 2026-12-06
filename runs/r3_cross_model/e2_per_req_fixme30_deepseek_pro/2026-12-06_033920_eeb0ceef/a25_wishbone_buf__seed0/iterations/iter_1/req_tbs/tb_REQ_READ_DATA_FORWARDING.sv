module tb_REQ_READ_DATA_FORWARDING;

    // DUT signals
    logic                       i_clk;
    logic                       i_req;
    logic                       i_write;
    logic [127:0]               i_wdata;
    logic [15:0]                i_be;
    logic [31:0]                i_addr;
    logic [127:0]               o_rdata;
    logic                       o_ack;
    logic                       o_valid;
    logic                       i_accepted;
    logic                       o_write;
    logic [127:0]               o_wdata;
    logic [15:0]                o_be;
    logic [31:0]                o_addr;
    logic [127:0]               i_rdata;
    logic                       i_rdata_valid;

    // DUT instantiation
    a25_wishbone_buf dut (
        .i_clk          (i_clk),
        .i_req          (i_req),
        .i_write        (i_write),
        .i_wdata        (i_wdata),
        .i_be           (i_be),
        .i_addr         (i_addr),
        .o_rdata        (o_rdata),
        .o_ack          (o_ack),
        .o_valid        (o_valid),
        .i_accepted     (i_accepted),
        .o_write        (o_write),
        .o_wdata        (o_wdata),
        .o_be           (o_be),
        .o_addr         (o_addr),
        .i_rdata        (i_rdata),
        .i_rdata_valid  (i_rdata_valid)
    );

    // Clock generation
    always #5 i_clk = ~i_clk;

    // Test control
    initial begin
        // Initialize all inputs
        i_clk         = 0;
        i_req         = 0;
        i_write       = 0;
        i_wdata       = 128'h0;
        i_be          = 16'h0;
        i_addr        = 32'h0;
        i_accepted    = 0;
        i_rdata       = 128'h0;
        i_rdata_valid = 0;

        // Wait for reset-like state (several cycles)
        repeat(5) @(posedge i_clk);

        // ------------------------------------------------------------
        // Test 1: valid_zero_read_data
        // Description: Read data received from the bus is all zeros.
        //              Verify that o_rdata matches the zero data.
        // ------------------------------------------------------------
        $display("Running test: valid_zero_read_data");
        test_read_data_forwarding(128'h00000000000000000000000000000000, "valid_zero_read_data");

        // ------------------------------------------------------------
        // Test 2: valid_nonzero_read_data
        // Description: Read data received from the bus is a non-zero
        //              pattern. Verify that o_rdata matches the pattern.
        // ------------------------------------------------------------
        $display("Running test: valid_nonzero_read_data");
        test_read_data_forwarding(128'hDEADBEEF_CAFEBABE_FACE_FEED_01234567, "valid_nonzero_read_data");

        // All tests passed
        $display("PASS: [REQ_READ_DATA_FORWARDING]");
        $finish;
    end

    // ------------------------------------------------------------
    // Task: test_read_data_forwarding
    // Performs a single read request, drives i_rdata and i_rdata_valid,
    // and checks that o_rdata matches the expected data.
    // ------------------------------------------------------------
    task automatic test_read_data_forwarding(
        input logic [127:0] expected_data,
        input string        test_name
    );
        int timeout;
        logic [127:0] captured_data;

        captured_data = 128'h0;

        // Drive a read request
        @(negedge i_clk);
        i_req   = 1;
        i_write = 0;
        i_addr  = 32'hA000_0000;
        i_be    = 16'hFFFF;
        i_wdata = 128'h0;

        // Wait for the DUT to assert o_valid (up to 100 cycles)
        timeout = 0;
        while (!o_valid && timeout < 100) begin
            @(posedge i_clk);
            timeout++;
        end
        if (timeout >= 100) begin
            $fatal(1, "FAIL: [REQ_READ_DATA_FORWARDING] %s: Timeout waiting for o_valid", test_name);
        end

        // Respond with i_accepted on the next negedge
        @(negedge i_clk);
        i_accepted = 1;
        @(posedge i_clk);
        @(negedge i_clk);
        i_accepted = 0;

        // Deassert i_req after acceptance
        @(negedge i_clk);
        i_req = 0;

        // Now drive the read data back to the DUT
        // Wait a couple of cycles, then assert i_rdata_valid with the expected data
        repeat(2) @(posedge i_clk);
        @(negedge i_clk);
        i_rdata       = expected_data;
        i_rdata_valid = 1;

        // Wait for o_ack to be asserted (up to 100 cycles)
        timeout = 0;
        while (!o_ack && timeout < 100) begin
            @(posedge i_clk);
            timeout++;
        end
        if (timeout >= 100) begin
            $fatal(1, "FAIL: [REQ_READ_DATA_FORWARDING] %s: Timeout waiting for o_ack", test_name);
        end

        // Capture o_rdata at the same time o_ack is high
        captured_data = o_rdata;

        // Deassert i_rdata_valid
        @(negedge i_clk);
        i_rdata_valid = 0;

        // Check that the captured data matches the expected data
        if (captured_data !== expected_data) begin
            $fatal(1, "FAIL: [REQ_READ_DATA_FORWARDING] %s: o_rdata mismatch. Expected 0x%h, got 0x%h",
                   test_name, expected_data, captured_data);
        end

        // Wait a few cycles before next test
        repeat(3) @(posedge i_clk);
    endtask

endmodule
