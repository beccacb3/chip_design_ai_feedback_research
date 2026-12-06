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

    // Task to reset DUT to a known state
    task automatic reset_dut();
        i_clk         = 0;
        i_req         = 0;
        i_write       = 0;
        i_wdata       = 128'h0;
        i_be          = 16'h0;
        i_addr        = 32'h0;
        i_accepted    = 0;
        i_rdata       = 128'h0;
        i_rdata_valid = 0;
        repeat(4) @(posedge i_clk);
    endtask

    // Task to perform a read request and check data forwarding
    task automatic check_read_data_forwarding(
        input [31:0]  addr,
        input [127:0] expected_rdata,
        input string  scenario_name
    );
        // Drive read request
        @(negedge i_clk);
        i_req   = 1;
        i_write = 0;
        i_addr  = addr;
        i_be    = 16'hFFFF; // All bytes enabled (not critical for read)
        i_wdata = 128'h0;

        // Wait for o_valid to be asserted (request accepted by bus)
        @(posedge i_clk);
        i_req = 0;
        // Wait until DUT asserts o_valid (request forwarded to bus)
        while (!o_valid) @(posedge i_clk);

        // Bus accepts the request
        @(negedge i_clk);
        i_accepted = 1;

        @(posedge i_clk);
        i_accepted = 0;

        // Now DUT should be waiting for read data (busy_reading_r / wait_rdata_valid_r)
        // Provide read data after some cycles
        repeat(2) @(posedge i_clk);

        @(negedge i_clk);
        i_rdata       = expected_rdata;
        i_rdata_valid = 1;

        @(posedge i_clk);
        i_rdata_valid = 0;

        // Check that o_rdata matches expected data when o_ack is asserted
        // According to spec, o_ack indicates successful completion of read
        // and o_rdata should be valid at that time.
        if (o_ack !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_READ_DATA_FORWARDING] %s: o_ack not asserted after read data valid", scenario_name);
        end

        if (o_rdata !== expected_rdata) begin
            $fatal(1, "FAIL: [REQ_READ_DATA_FORWARDING] %s: o_rdata mismatch. Expected 0x%h, got 0x%h",
                   scenario_name, expected_rdata, o_rdata);
        end

        // Ensure o_valid is deasserted after completion (or at least not stuck)
        @(posedge i_clk);
        // After ack, DUT should return to idle (o_valid low, unless another request pending)
        // We don't strictly require o_valid low immediately, but for a single read it should go low.
        if (o_valid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_READ_DATA_FORWARDING] %s: o_valid not deasserted after read completion", scenario_name);
        end

        $display("PASS: [REQ_READ_DATA_FORWARDING] %s", scenario_name);
    endtask

    // Main test sequence
    initial begin
        reset_dut();

        // Scenario 1: valid_zero_read_data
        check_read_data_forwarding(32'hA000_0000, 128'h0, "valid_zero_read_data");

        // Scenario 2: valid_nonzero_read_data
        check_read_data_forwarding(32'hB000_0000, 128'hDEAD_BEEF_CAFE_BABE_FACE_FEED_BEEF_1234, "valid_nonzero_read_data");

        // Additional corner: all ones
        check_read_data_forwarding(32'hC000_0000, {128{1'b1}}, "valid_all_ones_read_data");

        // Additional corner: alternating bits
        check_read_data_forwarding(32'hD000_0000, 128'hAAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA, "valid_alternating_read_data");

        $display("ALL TESTS PASSED");
        $display("PASS: [REQ_READ_DATA_FORWARDING]");
        $finish;
    end

endmodule
