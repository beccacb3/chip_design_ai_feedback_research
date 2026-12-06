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

    // Task to apply reset-like initial conditions
    task automatic init_dut();
        i_clk         = 0;
        i_req         = 0;
        i_write       = 0;
        i_wdata       = 128'h0;
        i_be          = 16'h0;
        i_addr        = 32'h0;
        i_accepted    = 0;
        i_rdata       = 128'h0;
        i_rdata_valid = 0;
        // Wait a few cycles to ensure DUT is in a known state
        repeat(4) @(posedge i_clk);
    endtask

    // Task to drive a read request
    task automatic drive_read_request(input [31:0] addr);
        @(negedge i_clk);
        i_req   = 1;
        i_write = 0;
        i_addr  = addr;
        i_be    = 16'hFFFF;
        i_wdata = 128'h0;
        @(negedge i_clk);
        i_req   = 0;
        i_write = 0;
    endtask

    // Task to drive bus acceptance
    task automatic drive_accepted();
        @(negedge i_clk);
        i_accepted = 1;
        @(negedge i_clk);
        i_accepted = 0;
    endtask

    // Task to drive read data valid with data.
    // i_rdata is held stable across the posedge where the DUT samples it.
    // The task returns after deasserting i_rdata_valid, so the caller
    // can wait the appropriate number of cycles for o_rdata to update.
    task automatic drive_rdata_valid(input [127:0] data);
        @(negedge i_clk);
        i_rdata       = data;
        i_rdata_valid = 1;
        @(negedge i_clk);
        i_rdata       = data;  // keep data stable for one more half-cycle
        i_rdata_valid = 0;
        @(negedge i_clk);
        i_rdata       = 128'h0;
    endtask

    // Main test sequence
    initial begin
        init_dut();

        // ------------------------------------------------------------
        // Scenario: wait_rdata_set
        // Description: The wait for read data valid flag is set when a valid
        // read request is accepted by the bus, indicating the module is
        // waiting for the read data to return.
        // ------------------------------------------------------------
        $display("Test: wait_rdata_set");

        // Drive a read request
        drive_read_request(32'hA000_0000);

        // At this point, o_valid should be high (request forwarded to bus)
        @(posedge i_clk);
        #1; // small delay to avoid race
        if (o_valid !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] wait_rdata_set: Expected o_valid=1 after read request.");
        end

        // Drive bus acceptance
        drive_accepted();

        // After acceptance, the DUT should set wait_rdata_valid_r (internal flag).
        // We cannot directly observe the internal flag, but we can infer it
        // from the behavior: o_valid should go low (request no longer on bus),
        // and the DUT should not produce o_ack until rdata_valid arrives.
        @(posedge i_clk);
        #1;
        if (o_valid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] wait_rdata_set: Expected o_valid=0 after acceptance (waiting for rdata).");
        end

        // o_ack should not be asserted yet
        if (o_ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] wait_rdata_set: Expected o_ack=0 while waiting for rdata_valid.");
        end

        $display("  wait_rdata_set: PASSED");

        // ------------------------------------------------------------
        // Scenario: wait_rdata_clear
        // Description: The wait for read data valid flag is cleared when
        // read data becomes valid, allowing subsequent requests to proceed.
        // ------------------------------------------------------------
        $display("Test: wait_rdata_clear");

        // Now drive rdata_valid with some data
        drive_rdata_valid(128'hDEAD_BEEF_CAFE_BABE_FACE_FEED_BEEF_CAFE);

        // After rdata_valid, the DUT samples i_rdata on the posedge where
        // i_rdata_valid is high. o_rdata updates one cycle later.
        // Wait two posedge cycles: first samples, second updates o_rdata.
        repeat(2) @(posedge i_clk);
        #1;
        if (o_rdata !== 128'hDEAD_BEEF_CAFE_BABE_FACE_FEED_BEEF_CAFE) begin
            $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] wait_rdata_clear: Expected o_rdata to match driven rdata.");
        end

        if (o_ack !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] wait_rdata_clear: Expected o_ack=1 after rdata_valid.");
        end

        // Now the DUT should be ready for a new request.
        // Drive a second read request to verify the wait flag was cleared.
        drive_read_request(32'hB000_0000);

        @(posedge i_clk);
        #1;
        if (o_valid !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] wait_rdata_clear: Expected o_valid=1 for second read request (wait flag should be cleared).");
        end

        // Accept the second request
        drive_accepted();

        @(posedge i_clk);
        #1;
        if (o_valid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] wait_rdata_clear: Expected o_valid=0 after second acceptance.");
        end

        // Drive rdata_valid for second request
        drive_rdata_valid(128'h1234_5678_9ABC_DEF0_0FED_CBA9_8765_4321);

        // Wait two posedge cycles for o_rdata to update
        repeat(2) @(posedge i_clk);
        #1;
        if (o_rdata !== 128'h1234_5678_9ABC_DEF0_0FED_CBA9_8765_4321) begin
            $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] wait_rdata_clear: Expected o_rdata to match second rdata.");
        end

        if (o_ack !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] wait_rdata_clear: Expected o_ack=1 after second rdata_valid.");
        end

        $display("  wait_rdata_clear: PASSED");

        // ------------------------------------------------------------
        // Additional corner: Verify that wait flag is not set for write requests
        // (write requests should not trigger wait_rdata_valid_r)
        // ------------------------------------------------------------
        $display("Test: wait_rdata_not_set_for_write");

        // Drive a write request
        @(negedge i_clk);
        i_req   = 1;
        i_write = 1;
        i_addr  = 32'hC000_0000;
        i_wdata = 128'hAAAA_BBBB_CCCC_DDDD_EEEE_FFFF_0000_1111;
        i_be    = 16'hFFFF;
        @(negedge i_clk);
        i_req   = 0;
        i_write = 0;

        // Accept the write
        drive_accepted();

        // After acceptance, o_ack should be asserted (write doesn't wait for rdata_valid)
        @(posedge i_clk);
        #1;
        if (o_ack !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] wait_rdata_not_set_for_write: Expected o_ack=1 after write acceptance.");
        end

        // A subsequent read should work immediately (no lingering wait flag)
        drive_read_request(32'hD000_0000);
        @(posedge i_clk);
        #1;
        if (o_valid !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] wait_rdata_not_set_for_write: Expected o_valid=1 for read after write.");
        end

        drive_accepted();
        drive_rdata_valid(128'h1111_2222_3333_4444_5555_6666_7777_8888);

        // Wait two posedge cycles for o_rdata to update
        repeat(2) @(posedge i_clk);
        #1;
        if (o_rdata !== 128'h1111_2222_3333_4444_5555_6666_7777_8888) begin
            $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] wait_rdata_not_set_for_write: Expected correct read data after write.");
        end

        if (o_ack !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] wait_rdata_not_set_for_write: Expected o_ack=1 after read data.");
        end

        $display("  wait_rdata_not_set_for_write: PASSED");

        // ------------------------------------------------------------
        // All tests passed
        // ------------------------------------------------------------
        $display("PASS: [REQ_WAIT_RDATA_VALID_STATE]");
        $finish;
    end

endmodule
