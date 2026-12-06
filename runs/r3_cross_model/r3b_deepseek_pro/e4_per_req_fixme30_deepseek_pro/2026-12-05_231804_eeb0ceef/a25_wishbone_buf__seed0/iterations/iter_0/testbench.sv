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

    // Task to initialize all inputs
    task automatic init_inputs();
        i_req        <= 0;
        i_write      <= 0;
        i_wdata      <= 128'h0;
        i_be         <= 16'h0;
        i_addr       <= 32'h0;
        i_accepted   <= 0;
        i_rdata      <= 128'h0;
        i_rdata_valid <= 0;
    endtask

    // Task to perform a read request and check data forwarding
    task automatic check_read_data_forwarding(
        input [31:0]  addr,
        input [127:0] expected_rdata,
        input string  scenario_name
    );
        // Drive read request
        @(negedge i_clk);
        i_req   <= 1;
        i_write <= 0;
        i_addr  <= addr;
        i_be    <= 16'hFFFF; // All bytes enabled (not critical for read)

        // Wait for o_valid to be asserted (request accepted by bus)
        // The DUT asserts o_valid when it presents a request to the bus
        // We need to wait until the DUT outputs the request and it gets accepted
        @(negedge i_clk);
        // At this point, the DUT should have o_valid high if it's presenting a read request
        // We need to simulate bus acceptance
        i_accepted <= 1;

        // Wait one cycle for acceptance to be registered
        @(negedge i_clk);
        i_req      <= 0;
        i_accepted <= 0;

        // Now the DUT should be waiting for read data (busy_reading_r set)
        // Provide the read data
        @(negedge i_clk);
        i_rdata       <= expected_rdata;
        i_rdata_valid <= 1;

        // Wait for DUT to register the valid data and present o_rdata
        @(negedge i_clk);
        i_rdata_valid <= 0;

        // Check that o_rdata matches expected data
        // The DUT should present o_rdata when it has valid read data
        // According to spec: "Once the data is available, it is passed to the master device (o_rdata)"
        if (o_rdata !== expected_rdata) begin
            $fatal(1, "FAIL: [REQ_READ_DATA_FORWARDING] %s: o_rdata mismatch. Expected 0x%h, got 0x%h",
                   scenario_name, expected_rdata, o_rdata);
        end

        // Also check that o_ack is asserted to indicate completion
        if (o_ack !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_READ_DATA_FORWARDING] %s: o_ack not asserted when read data is valid",
                   scenario_name);
        end

        // Clear any remaining state
        @(negedge i_clk);
    endtask

    // Main test sequence
    initial begin
        // Initialize
        i_clk = 0;
        init_inputs();

        // Apply reset-like condition: wait a few cycles with no requests
        repeat(5) @(negedge i_clk);

        // Test 1: valid_zero_read_data
        $display("Running test: valid_zero_read_data");
        check_read_data_forwarding(32'h0000_1000, 128'h0, "valid_zero_read_data");

        // Test 2: valid_nonzero_read_data
        $display("Running test: valid_nonzero_read_data");
        check_read_data_forwarding(32'h0000_2000, 128'hDEAD_BEEF_CAFE_BABE_FACE_FEED_BEEF_DEAD, "valid_nonzero_read_data");

        // Additional corner case: all ones
        $display("Running test: valid_all_ones_read_data");
        check_read_data_forwarding(32'h0000_3000, {128{1'b1}}, "valid_all_ones_read_data");

        // Additional corner case: alternating bits
        $display("Running test: valid_alternating_read_data");
        check_read_data_forwarding(32'h0000_4000, 128'hAAAA_AAAA_AAAA_AAAA_5555_5555_5555_5555, "valid_alternating_read_data");

        // All tests passed
        $display("PASS: [REQ_READ_DATA_FORWARDING]");
        $finish;
    end

endmodule
