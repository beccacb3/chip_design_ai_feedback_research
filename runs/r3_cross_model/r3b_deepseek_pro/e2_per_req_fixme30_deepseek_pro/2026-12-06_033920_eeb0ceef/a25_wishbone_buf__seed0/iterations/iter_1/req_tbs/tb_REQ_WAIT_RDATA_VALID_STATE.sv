module tb_REQ_WAIT_RDATA_VALID_STATE;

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

    // Task to apply reset sequence
    task automatic apply_reset();
        i_req         <= 0;
        i_write       <= 0;
        i_wdata       <= 0;
        i_be          <= 0;
        i_addr        <= 0;
        i_accepted    <= 0;
        i_rdata       <= 0;
        i_rdata_valid <= 0;
        @(posedge i_clk);
        @(posedge i_clk);
    endtask

    // Task to drive a read request
    task automatic drive_read_request(input [31:0] addr);
        i_req   <= 1;
        i_write <= 0;
        i_addr  <= addr;
        i_be    <= 16'hFFFF;
        i_wdata <= 128'h0;
    endtask

    // Task to drive a write request
    task automatic drive_write_request(input [31:0] addr, input [127:0] wdata, input [15:0] be);
        i_req   <= 1;
        i_write <= 1;
        i_addr  <= addr;
        i_wdata <= wdata;
        i_be    <= be;
    endtask

    // Task to clear request
    task automatic clear_request();
        i_req   <= 0;
        i_write <= 0;
        i_addr  <= 0;
        i_wdata <= 0;
        i_be    <= 0;
    endtask

    // Task to wait for a specific number of clock cycles
    task automatic wait_cycles(input int n);
        repeat (n) @(posedge i_clk);
    endtask

    // Main test sequence
    initial begin
        i_clk = 0;
        i_req = 0;
        i_write = 0;
        i_wdata = 0;
        i_be = 0;
        i_addr = 0;
        i_accepted = 0;
        i_rdata = 0;
        i_rdata_valid = 0;

        apply_reset();

        // ------------------------------------------------------------
        // Test 1: wait_rdata_set
        // Description: The wait for read data valid flag is set when a valid
        // read request is accepted by the bus, indicating the module is waiting
        // for the read data to return. While waiting, the read completion
        // (o_ack for the read) should NOT occur until i_rdata_valid is asserted.
        // ------------------------------------------------------------
        $display("Running Test 1: wait_rdata_set");

        // Drive a read request
        drive_read_request(32'hA000_0000);
        @(posedge i_clk);

        // The DUT should present the read request on the bus outputs
        if (o_valid !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] Test 1: Expected o_valid=1 after read request, got %b", o_valid);
        end
        if (o_write !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] Test 1: Expected o_write=0 for read, got %b", o_write);
        end

        // Simulate bus acceptance of the read request
        i_accepted <= 1;
        @(posedge i_clk);
        i_accepted <= 0;

        // After acceptance, the DUT sets wait_rdata_valid_r internally.
        // The read is not yet complete; o_ack should NOT be asserted yet.
        if (o_ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] Test 1: Expected o_ack=0 before read data valid, got %b", o_ack);
        end

        // Clear the request
        clear_request();
        @(posedge i_clk);

        // o_ack should still be 0 because read data has not arrived
        if (o_ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] Test 1: Expected o_ack=0 while waiting for read data (after clear), got %b", o_ack);
        end

        // Now provide read data valid
        i_rdata       <= 128'hABCD_EF01_2345_6789_ABCD_EF01_2345_6789;
        i_rdata_valid <= 1;
        @(posedge i_clk);
        i_rdata_valid <= 0;

        // After read data valid, the DUT should output the read data and assert o_ack
        if (o_ack !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] Test 1: Expected o_ack=1 after read data valid, got %b", o_ack);
        end
        if (o_rdata !== 128'hABCD_EF01_2345_6789_ABCD_EF01_2345_6789) begin
            $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] Test 1: Read data mismatch, got %h", o_rdata);
        end

        // Clear and wait
        clear_request();
        @(posedge i_clk);

        $display("Test 1 PASSED");

        // ------------------------------------------------------------
        // Test 2: wait_rdata_clear
        // Description: The wait for read data valid flag is cleared when
        // read data becomes valid, allowing subsequent requests to proceed.
        // After the flag is cleared, a new read request can be accepted
        // and completed normally.
        // ------------------------------------------------------------
        $display("Running Test 2: wait_rdata_clear");

        // First, issue a read request and complete it fully to ensure clean state
        drive_read_request(32'hC000_0000);
        @(posedge i_clk);
        i_accepted <= 1;
        @(posedge i_clk);
        i_accepted <= 0;
        clear_request();
        @(posedge i_clk);

        i_rdata       <= 128'h1111_2222_3333_4444_5555_6666_7777_8888;
        i_rdata_valid <= 1;
        @(posedge i_clk);
        i_rdata_valid <= 0;

        // Check read completion
        if (o_ack !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] Test 2: Expected o_ack=1 after first read data valid, got %b", o_ack);
        end
        if (o_rdata !== 128'h1111_2222_3333_4444_5555_6666_7777_8888) begin
            $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] Test 2: First read data mismatch, got %h", o_rdata);
        end

        clear_request();
        @(posedge i_clk);

        // Now the wait_rdata_valid_r flag should be cleared.
        // Issue another read request and verify it proceeds normally.
        drive_read_request(32'hE000_0000);
        @(posedge i_clk);

        if (o_valid !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] Test 2: Expected o_valid=1 for second read request, got %b", o_valid);
        end
        if (o_write !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] Test 2: Expected o_write=0 for second read, got %b", o_write);
        end

        i_accepted <= 1;
        @(posedge i_clk);
        i_accepted <= 0;
        clear_request();
        @(posedge i_clk);

        // o_ack should not be asserted yet (waiting for read data)
        if (o_ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] Test 2: Expected o_ack=0 before second read data valid, got %b", o_ack);
        end

        // Provide read data
        i_rdata       <= 128'hAAAA_BBBB_CCCC_DDDD_EEEE_FFFF_0000_1111;
        i_rdata_valid <= 1;
        @(posedge i_clk);
        i_rdata_valid <= 0;

        // Check o_ack and o_rdata
        if (o_ack !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] Test 2: Expected o_ack=1 after second read data valid, got %b", o_ack);
        end
        if (o_rdata !== 128'hAAAA_BBBB_CCCC_DDDD_EEEE_FFFF_0000_1111) begin
            $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] Test 2: Second read data mismatch, got %h", o_rdata);
        end

        clear_request();
        @(posedge i_clk);

        // Now immediately issue a new read request to confirm the flag was cleared
        // and the DUT can accept another read
        drive_read_request(32'hF000_0000);
        @(posedge i_clk);

        if (o_valid !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] Test 2: Expected o_valid=1 for third read request (flag cleared), got %b", o_valid);
        end

        i_accepted <= 1;
        @(posedge i_clk);
        i_accepted <= 0;
        clear_request();
        @(posedge i_clk);

        i_rdata       <= 128'hDEAD_BEEF_CAFE_BABE_1234_5678_9ABC_DEF0;
        i_rdata_valid <= 1;
        @(posedge i_clk);
        i_rdata_valid <= 0;

        if (o_ack !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] Test 2: Expected o_ack=1 after third read data valid, got %b", o_ack);
        end
        if (o_rdata !== 128'hDEAD_BEEF_CAFE_BABE_1234_5678_9ABC_DEF0) begin
            $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] Test 2: Third read data mismatch, got %h", o_rdata);
        end

        clear_request();
        @(posedge i_clk);

        $display("Test 2 PASSED");

        // ------------------------------------------------------------
        // All tests passed
        // ------------------------------------------------------------
        $display("PASS: [REQ_WAIT_RDATA_VALID_STATE]");
        $finish;
    end

endmodule
