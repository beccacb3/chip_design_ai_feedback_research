module tb_REQ_WRITE_REQUEST_BUFFERING;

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

    // Expected state tracking
    logic [127:0] expected_wdata [0:1];
    logic [15:0]  expected_be    [0:1];
    logic [31:0]  expected_addr  [0:1];
    logic         expected_write [0:1];
    logic [1:0]   expected_wp;
    logic [1:0]   expected_rp;
    logic [1:0]   expected_used;
    logic         expected_ack_owed;
    logic         expected_busy_reading;
    logic         expected_wait_rdata_valid;

    // Helper to reset expected state
    task reset_expected;
        integer i;
        expected_wp              = 2'd0;
        expected_rp              = 2'd0;
        expected_used            = 2'd0;
        expected_ack_owed        = 1'b0;
        expected_busy_reading    = 1'b0;
        expected_wait_rdata_valid = 1'b0;
        for (i = 0; i < 2; i = i + 1) begin
            expected_wdata[i] = 128'd0;
            expected_be[i]    = 16'd0;
            expected_addr[i]  = 32'd0;
            expected_write[i] = 1'b0;
        end
    endtask

    // Drive inputs to idle state
    task drive_idle;
        i_req        <= 1'b0;
        i_write      <= 1'b0;
        i_wdata      <= 128'd0;
        i_be         <= 16'd0;
        i_addr       <= 32'd0;
        i_accepted   <= 1'b0;
        i_rdata      <= 128'd0;
        i_rdata_valid <= 1'b0;
    endtask

    // Apply reset sequence: drive idle, then wait a few cycles
    task apply_reset;
        drive_idle();
        repeat(4) @(posedge i_clk);
        reset_expected();
    endtask

    // Check DUT outputs against expected state
    task check_outputs;
        logic exp_valid;
        exp_valid = (expected_used > 0) || expected_busy_reading;
        if (o_valid !== exp_valid) begin
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] o_valid mismatch. Expected %b, got %b at time %t",
                   exp_valid, o_valid, $time);
        end

        if (expected_used > 0) begin
            if (o_write !== expected_write[expected_rp]) begin
                $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] o_write mismatch. Expected %b, got %b at time %t",
                       expected_write[expected_rp], o_write, $time);
            end
            if (o_wdata !== expected_wdata[expected_rp]) begin
                $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] o_wdata mismatch. Expected %h, got %h at time %t",
                       expected_wdata[expected_rp], o_wdata, $time);
            end
            if (o_be !== expected_be[expected_rp]) begin
                $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] o_be mismatch. Expected %h, got %h at time %t",
                       expected_be[expected_rp], o_be, $time);
            end
            if (o_addr !== expected_addr[expected_rp]) begin
                $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] o_addr mismatch. Expected %h, got %h at time %t",
                       expected_addr[expected_rp], o_addr, $time);
            end
        end else begin
            if (o_write !== i_write) begin
                $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] o_write (empty buf) mismatch. Expected %b, got %b at time %t",
                       i_write, o_write, $time);
            end
            if (o_wdata !== i_wdata) begin
                $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] o_wdata (empty buf) mismatch. Expected %h, got %h at time %t",
                       i_wdata, o_wdata, $time);
            end
            if (o_be !== i_be) begin
                $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] o_be (empty buf) mismatch. Expected %h, got %h at time %t",
                       i_be, o_be, $time);
            end
            if (o_addr !== i_addr) begin
                $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] o_addr (empty buf) mismatch. Expected %h, got %h at time %t",
                       i_addr, o_addr, $time);
            end
        end
    endtask

    // Wait for a specified number of clock cycles
    task wait_cycles;
        input int n;
        repeat(n) @(posedge i_clk);
    endtask

    // ------------------------------------------------------------
    // Test: write_request_with_buffer_space
    // ------------------------------------------------------------
    task test_write_request_with_buffer_space;
        $display("Running test_write_request_with_buffer_space...");
        apply_reset();

        @(negedge i_clk);
        i_req   <= 1'b1;
        i_write <= 1'b1;
        i_wdata <= 128'hAAAA_BBBB_CCCC_DDDD_1111_2222_3333_4444;
        i_be    <= 16'hFFFF;
        i_addr  <= 32'hDEAD_BEEF;
        i_accepted <= 1'b0;

        @(posedge i_clk);
        expected_wdata[expected_wp] = 128'hAAAA_BBBB_CCCC_DDDD_1111_2222_3333_4444;
        expected_be[expected_wp]    = 16'hFFFF;
        expected_addr[expected_wp]  = 32'hDEAD_BEEF;
        expected_write[expected_wp] = 1'b1;
        expected_wp   = expected_wp + 1'b1;
        expected_used = expected_used + 1'b1;
        check_outputs();

        @(negedge i_clk);
        drive_idle();
        @(posedge i_clk);
        check_outputs();

        $display("PASS: test_write_request_with_buffer_space");
    endtask

    // ------------------------------------------------------------
    // Test: write_request_buffer_one_slot
    // ------------------------------------------------------------
    task test_write_request_buffer_one_slot;
        $display("Running test_write_request_buffer_one_slot...");
        apply_reset();

        @(negedge i_clk);
        i_req   <= 1'b1;
        i_write <= 1'b1;
        i_wdata <= 128'h1111_1111_1111_1111_1111_1111_1111_1111;
        i_be    <= 16'h00FF;
        i_addr  <= 32'h0000_0001;
        i_accepted <= 1'b0;

        @(posedge i_clk);
        expected_wdata[expected_wp] = 128'h1111_1111_1111_1111_1111_1111_1111_1111;
        expected_be[expected_wp]    = 16'h00FF;
        expected_addr[expected_wp]  = 32'h0000_0001;
        expected_write[expected_wp] = 1'b1;
        expected_wp   = expected_wp + 1'b1;
        expected_used = expected_used + 1'b1;
        check_outputs();

        @(negedge i_clk);
        i_req   <= 1'b1;
        i_write <= 1'b1;
        i_wdata <= 128'h2222_2222_2222_2222_2222_2222_2222_2222;
        i_be    <= 16'hFF00;
        i_addr  <= 32'h0000_0002;
        i_accepted <= 1'b0;

        @(posedge i_clk);
        expected_wdata[expected_wp] = 128'h2222_2222_2222_2222_2222_2222_2222_2222;
        expected_be[expected_wp]    = 16'hFF00;
        expected_addr[expected_wp]  = 32'h0000_0002;
        expected_write[expected_wp] = 1'b1;
        expected_wp   = expected_wp + 1'b1;
        expected_used = expected_used + 1'b1;
        check_outputs();

        @(negedge i_clk);
        drive_idle();
        @(posedge i_clk);
        check_outputs();

        $display("PASS: test_write_request_buffer_one_slot");
    endtask

    // ------------------------------------------------------------
    // Test: write_request_buffer_full
    // ------------------------------------------------------------
    task test_write_request_buffer_full;
        $display("Running test_write_request_buffer_full...");
        apply_reset();

        // Fill first slot
        @(negedge i_clk);
        i_req   <= 1'b1;
        i_write <= 1'b1;
        i_wdata <= 128'hAAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA;
        i_be    <= 16'hAAAA;
        i_addr  <= 32'hAAAA_AAAA;
        i_accepted <= 1'b0;

        @(posedge i_clk);
        expected_wdata[expected_wp] = 128'hAAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA;
        expected_be[expected_wp]    = 16'hAAAA;
        expected_addr[expected_wp]  = 32'hAAAA_AAAA;
        expected_write[expected_wp] = 1'b1;
        expected_wp   = expected_wp + 1'b1;
        expected_used = expected_used + 1'b1;
        check_outputs();

        // Fill second slot
        @(negedge i_clk);
        i_req   <= 1'b1;
        i_write <= 1'b1;
        i_wdata <= 128'hBBBB_BBBB_BBBB_BBBB_BBBB_BBBB_BBBB_BBBB;
        i_be    <= 16'hBBBB;
        i_addr  <= 32'hBBBB_BBBB;
        i_accepted <= 1'b0;

        @(posedge i_clk);
        expected_wdata[expected_wp] = 128'hBBBB_BBBB_BBBB_BBBB_BBBB_BBBB_BBBB_BBBB;
        expected_be[expected_wp]    = 16'hBBBB;
        expected_addr[expected_wp]  = 32'hBBBB_BBBB;
        expected_write[expected_wp] = 1'b1;
        expected_wp   = expected_wp + 1'b1;
        expected_used = expected_used + 1'b1;
        check_outputs();

        // Buffer is now full (expected_used == 2)
        // Attempt a third write request
        @(negedge i_clk);
        i_req   <= 1'b1;
        i_write <= 1'b1;
        i_wdata <= 128'hDEAD_BEEF_DEAD_BEEF_DEAD_BEEF_DEAD_BEEF;
        i_be    <= 16'hCCCC;
        i_addr  <= 32'hFFFF_FFFF;
        i_accepted <= 1'b0;

        @(posedge i_clk);
        // Buffer should remain unchanged (no push)
        check_outputs();

        if (o_ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] o_ack asserted when buffer full. Expected 0, got %b at time %t",
                   o_ack, $time);
        end

        @(negedge i_clk);
        drive_idle();
        @(posedge i_clk);
        check_outputs();

        $display("PASS: test_write_request_buffer_full");
    endtask

    // ------------------------------------------------------------
    // Test: buffered_read_request
    // ------------------------------------------------------------
    task test_buffered_read_request;
        $display("Running test_buffered_read_request...");
        apply_reset();

        @(negedge i_clk);
        i_req   <= 1'b1;
        i_write <= 1'b0;
        i_wdata <= 128'h0;
        i_be    <= 16'h0;
        i_addr  <= 32'h1234_5678;
        i_accepted <= 1'b0;

        @(posedge i_clk);
        expected_wdata[expected_wp] = 128'h0;
        expected_be[expected_wp]    = 16'h0;
        expected_addr[expected_wp]  = 32'h1234_5678;
        expected_write[expected_wp] = 1'b0;
        expected_wp   = expected_wp + 1'b1;
        expected_used = expected_used + 1'b1;
        check_outputs();

        @(negedge i_clk);
        drive_idle();
        @(posedge i_clk);
        check_outputs();

        $display("PASS: test_buffered_read_request");
    endtask

    // ------------------------------------------------------------
    // Test: buffered_write_request
    // ------------------------------------------------------------
    task test_buffered_write_request;
        $display("Running test_buffered_write_request...");
        apply_reset();

        @(negedge i_clk);
        i_req   <= 1'b1;
        i_write <= 1'b1;
        i_wdata <= 128'hFEDC_BA98_7654_3210_0123_4567_89AB_CDEF;
        i_be    <= 16'hBEEF;
        i_addr  <= 32'hCAFE_BABE;
        i_accepted <= 1'b0;

        @(posedge i_clk);
        expected_wdata[expected_wp] = 128'hFEDC_BA98_7654_3210_0123_4567_89AB_CDEF;
        expected_be[expected_wp]    = 16'hBEEF;
        expected_addr[expected_wp]  = 32'hCAFE_BABE;
        expected_write[expected_wp] = 1'b1;
        expected_wp   = expected_wp + 1'b1;
        expected_used = expected_used + 1'b1;
        check_outputs();

        @(negedge i_clk);
        drive_idle();
        @(posedge i_clk);
        check_outputs();

        $display("PASS: test_buffered_write_request");
    endtask

    // ------------------------------------------------------------
    // Main test sequence
    // ------------------------------------------------------------
    initial begin
        i_clk = 1'b0;
        drive_idle();
        reset_expected();

        test_write_request_with_buffer_space();
        test_write_request_buffer_one_slot();
        test_write_request_buffer_full();
        test_buffered_read_request();
        test_buffered_write_request();

        $display("PASS: [REQ_WRITE_REQUEST_BUFFERING]");
        $finish;
    end

endmodule
