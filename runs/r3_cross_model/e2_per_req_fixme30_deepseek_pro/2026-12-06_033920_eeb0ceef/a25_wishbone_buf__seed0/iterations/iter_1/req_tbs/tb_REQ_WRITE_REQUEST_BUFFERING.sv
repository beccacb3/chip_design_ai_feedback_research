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

    // Expected buffer model
    typedef struct packed {
        logic        write;
        logic [127:0] wdata;
        logic [15:0]  be;
        logic [31:0]  addr;
    } buf_entry_t;

    buf_entry_t expected_buf [0:1];
    logic [1:0]  expected_wp;
    logic [1:0]  expected_rp;
    logic [1:0]  expected_used;
    logic        expected_ack_owed;
    logic        expected_busy_reading;
    logic        expected_wait_rdata_valid;

    // Task to initialize expected state
    task automatic init_expected;
        expected_wp      = 2'b00;
        expected_rp      = 2'b00;
        expected_used    = 2'b00;
        expected_ack_owed = 1'b0;
        expected_busy_reading = 1'b0;
        expected_wait_rdata_valid = 1'b0;
        expected_buf[0]  = '0;
        expected_buf[1]  = '0;
    endtask

    // Task to reset DUT and expected state
    task automatic do_reset;
        i_clk   = 0;
        i_req   = 0;
        i_write = 0;
        i_wdata = '0;
        i_be    = '0;
        i_addr  = '0;
        i_accepted = 0;
        i_rdata = '0;
        i_rdata_valid = 0;
        init_expected;
        repeat(5) @(posedge i_clk);
    endtask

    // Task to drive a request on the input interface
    task automatic drive_request(
        input logic        write,
        input logic [127:0] wdata,
        input logic [15:0]  be,
        input logic [31:0]  addr
    );
        i_req   <= 1;
        i_write <= write;
        i_wdata <= wdata;
        i_be    <= be;
        i_addr  <= addr;
    endtask

    // Task to clear request inputs
    task automatic clear_request;
        i_req   <= 0;
        i_write <= 0;
        i_wdata <= '0;
        i_be    <= '0;
        i_addr  <= '0;
    endtask

    // Task to apply bus acceptance
    task automatic apply_accepted;
        i_accepted <= 1;
    endtask

    task automatic clear_accepted;
        i_accepted <= 0;
    endtask

    // Task to apply read data valid with data
    task automatic apply_rdata_valid(input logic [127:0] rdata);
        i_rdata <= rdata;
        i_rdata_valid <= 1;
    endtask

    task automatic clear_rdata_valid;
        i_rdata <= '0;
        i_rdata_valid <= 0;
    endtask

    // Task to wait for a specified number of clock cycles
    task automatic wait_cycles(input int n);
        repeat(n) @(posedge i_clk);
    endtask

    // Task to check DUT outputs against expected buffer state
    task automatic check_outputs;
        logic [127:0] exp_o_wdata;
        logic         exp_o_write;
        logic [15:0]  exp_o_be;
        logic [31:0]  exp_o_addr;
        logic         exp_o_valid;
        logic         exp_o_ack;
        logic         buffer_full;
        logic         push_cond;
        logic [0:0]   rp_idx;

        // Determine expected outputs based on expected state
        if (expected_used > 0) begin
            rp_idx = expected_rp[0];
            exp_o_wdata = expected_buf[rp_idx].wdata;
            exp_o_write = expected_buf[rp_idx].write;
            exp_o_be    = expected_buf[rp_idx].be;
            exp_o_addr  = expected_buf[rp_idx].addr;
        end else begin
            exp_o_wdata = i_wdata;
            exp_o_write = i_write;
            exp_o_be    = i_be;
            exp_o_addr  = i_addr;
        end

        buffer_full = (expected_used == 2'b10);
        exp_o_valid = (expected_used != 0) |
                      (i_req && !expected_busy_reading && !(buffer_full && i_write));

        push_cond = i_req && !expected_busy_reading && !(buffer_full && i_write);
        exp_o_ack = (push_cond && i_write) |
                    (i_rdata_valid && expected_wait_rdata_valid) |
                    expected_ack_owed;

        if (o_wdata !== exp_o_wdata) begin
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] o_wdata mismatch: expected %h, got %h", exp_o_wdata, o_wdata);
        end
        if (o_write !== exp_o_write) begin
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] o_write mismatch: expected %b, got %b", exp_o_write, o_write);
        end
        if (o_be !== exp_o_be) begin
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] o_be mismatch: expected %h, got %h", exp_o_be, o_be);
        end
        if (o_addr !== exp_o_addr) begin
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] o_addr mismatch: expected %h, got %h", exp_o_addr, o_addr);
        end
        if (o_valid !== exp_o_valid) begin
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] o_valid mismatch: expected %b, got %b", exp_o_valid, o_valid);
        end
        if (o_ack !== exp_o_ack) begin
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] o_ack mismatch: expected %b, got %b", exp_o_ack, o_ack);
        end
    endtask

    // Task to update expected state on a clock edge
    task automatic update_expected_state;
        logic push;
        logic pop;
        logic buffer_full;
        logic o_valid_comb;
        logic set_ack_owed;
        logic [0:0] wp_idx;

        buffer_full = (expected_used == 2'b10);

        push = i_req && !expected_busy_reading && !(buffer_full && i_write);

        o_valid_comb = (expected_used != 0) |
                       (i_req && !expected_busy_reading && !(buffer_full && i_write));
        pop = o_valid_comb && i_accepted && (expected_used != 0);

        if (push) begin
            wp_idx = expected_wp[0];
            expected_buf[wp_idx].write = i_write;
            expected_buf[wp_idx].wdata = i_wdata;
            expected_buf[wp_idx].be    = i_be;
            expected_buf[wp_idx].addr  = i_addr;
            expected_wp = expected_wp + 2'b01;
            expected_used = expected_used + 2'b01;
        end

        if (pop) begin
            expected_rp = expected_rp + 2'b01;
            expected_used = expected_used - 2'b01;
        end

        set_ack_owed = i_req && i_write && buffer_full && i_accepted && !expected_busy_reading;

        if (set_ack_owed) begin
            expected_ack_owed = 1'b1;
        end else if (expected_ack_owed && !set_ack_owed) begin
            if (!i_req) begin
                expected_ack_owed = 1'b0;
            end
        end

        if (push && !i_write && i_accepted) begin
            expected_busy_reading = 1'b1;
            expected_wait_rdata_valid = 1'b1;
        end
        if (i_rdata_valid) begin
            expected_busy_reading = 1'b0;
            expected_wait_rdata_valid = 1'b0;
        end
    endtask

    // Main test sequence
    initial begin
        do_reset;

        // ------------------------------------------------------------
        // Test 1: write_request_with_buffer_space
        // ------------------------------------------------------------
        $display("Test 1: write_request_with_buffer_space");
        @(negedge i_clk);
        drive_request(1'b1, 128'hAAAA_BBBB_CCCC_DDDD_EEEE_FFFF_0000_1111, 16'hFFFF, 32'hDEAD_BEEF);
        i_accepted <= 0;
        i_rdata_valid <= 0;
        @(posedge i_clk);
        update_expected_state;
        check_outputs;

        if (expected_used != 2'b01) begin
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Test 1: Expected buffer used = 1, got %0d", expected_used);
        end
        if (expected_buf[0].wdata !== 128'hAAAA_BBBB_CCCC_DDDD_EEEE_FFFF_0000_1111) begin
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Test 1: Buffered wdata mismatch");
        end
        if (expected_buf[0].addr !== 32'hDEAD_BEEF) begin
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Test 1: Buffered addr mismatch");
        end
        if (expected_buf[0].be !== 16'hFFFF) begin
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Test 1: Buffered be mismatch");
        end
        if (expected_buf[0].write !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Test 1: Buffered write flag mismatch");
        end

        @(negedge i_clk);
        clear_request;
        @(posedge i_clk);
        update_expected_state;
        check_outputs;

        // ------------------------------------------------------------
        // Test 2: write_request_buffer_one_slot
        // ------------------------------------------------------------
        $display("Test 2: write_request_buffer_one_slot");
        @(negedge i_clk);
        drive_request(1'b1, 128'h2222_3333_4444_5555_6666_7777_8888_9999, 16'h00FF, 32'hCAFE_BABE);
        i_accepted <= 0;
        @(posedge i_clk);
        update_expected_state;
        check_outputs;

        if (expected_used != 2'b10) begin
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Test 2: Expected buffer used = 2, got %0d", expected_used);
        end
        if (expected_buf[1].wdata !== 128'h2222_3333_4444_5555_6666_7777_8888_9999) begin
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Test 2: Buffered wdata mismatch");
        end
        if (expected_buf[1].addr !== 32'hCAFE_BABE) begin
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Test 2: Buffered addr mismatch");
        end
        if (expected_buf[1].be !== 16'h00FF) begin
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Test 2: Buffered be mismatch");
        end
        if (expected_buf[1].write !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Test 2: Buffered write flag mismatch");
        end

        @(negedge i_clk);
        clear_request;
        @(posedge i_clk);
        update_expected_state;
        check_outputs;

        // ------------------------------------------------------------
        // Test 3: write_request_buffer_full
        // ------------------------------------------------------------
        $display("Test 3: write_request_buffer_full");
        @(negedge i_clk);
        drive_request(1'b1, 128'hAAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA, 16'hFFFF, 32'h1111_1111);
        i_accepted <= 1;
        @(posedge i_clk);
        update_expected_state;
        check_outputs;

        if (expected_used != 2'b10) begin
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Test 3: Expected buffer used = 2, got %0d", expected_used);
        end
        if (expected_ack_owed !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Test 3: Expected ack_owed = 1, got %0d", expected_ack_owed);
        end
        if (o_ack !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Test 3: Expected o_ack = 1 due to ack_owed");
        end

        @(negedge i_clk);
        clear_request;
        clear_accepted;
        @(posedge i_clk);
        update_expected_state;
        check_outputs;

        if (expected_ack_owed !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Test 3: Expected ack_owed = 0 after i_req deasserted");
        end

        // Test 3a: Pop one entry
        $display("Test 3a: Pop one entry from buffer");
        @(negedge i_clk);
        i_accepted <= 1;
        clear_request;
        @(posedge i_clk);
        update_expected_state;
        check_outputs;

        if (expected_used != 2'b01) begin
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Test 3a: Expected buffer used = 1 after pop, got %0d", expected_used);
        end

        @(negedge i_clk);
        clear_accepted;
        @(posedge i_clk);
        update_expected_state;
        check_outputs;

        // Test 3b: Buffer write after pop
        $display("Test 3b: Buffer write after pop");
        @(negedge i_clk);
        drive_request(1'b1, 128'hBBBB_BBBB_BBBB_BBBB_BBBB_BBBB_BBBB_BBBB, 16'h1234, 32'h2222_2222);
        i_accepted <= 0;
        @(posedge i_clk);
        update_expected_state;
        check_outputs;

        if (expected_used != 2'b10) begin
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Test 3b: Expected buffer used = 2, got %0d", expected_used);
        end
        if (expected_buf[0].wdata !== 128'hBBBB_BBBB_BBBB_BBBB_BBBB_BBBB_BBBB_BBBB) begin
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Test 3b: Buffered wdata mismatch at index 0");
        end

        @(negedge i_clk);
        clear_request;
        @(posedge i_clk);
        update_expected_state;
        check_outputs;

        // ------------------------------------------------------------
        // Test 4: buffered_read_request
        // ------------------------------------------------------------
        $display("Test 4: buffered_read_request");
        do_reset;

        @(negedge i_clk);
        drive_request(1'b0, 128'h0, 16'h0, 32'hREAD_ADDR);
        i_accepted <= 0;
        @(posedge i_clk);
        update_expected_state;
        check_outputs;

        if (expected_used != 2'b01) begin
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Test 4: Expected buffer used = 1 after read request, got %0d", expected_used);
        end
        if (expected_buf[0].write !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Test 4: Buffered read request write flag should be 0");
        end
        if (expected_buf[0].addr !== 32'hREAD_ADDR) begin
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Test 4: Buffered read addr mismatch");
        end
        if (expected_busy_reading !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Test 4: busy_reading should be 0 after buffering read");
        end

        @(negedge i_clk);
        clear_request;
        i_accepted <= 1;
        @(posedge i_clk);
        update_expected_state;
        check_outputs;

        if (expected_used != 2'b00) begin
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Test 4: Expected buffer empty after pop, got %0d", expected_used);
        end
        if (expected_busy_reading !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Test 4: busy_reading should be 1 after read accepted");
        end

        @(negedge i_clk);
        clear_accepted;
        apply_rdata_valid(128'hREAD_DATA_1234);
        @(posedge i_clk);
        update_expected_state;
        check_outputs;

        if (expected_busy_reading !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Test 4: busy_reading should be 0 after rdata_valid");
        end
        if (o_rdata !== 128'hREAD_DATA_1234) begin
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Test 4: o_rdata mismatch, expected %h, got %h", 128'hREAD_DATA_1234, o_rdata);
        end

        @(negedge i_clk);
        clear_rdata_valid;
        @(posedge i_clk);
        update_expected_state;
        check_outputs;

        // ------------------------------------------------------------
        // Test 5: buffered_write_request sequence
        // ------------------------------------------------------------
        $display("Test 5: buffered_write_request sequence");
        do_reset;

        @(negedge i_clk);
        drive_request(1'b1, 128'hW1, 16'h1, 32'hA1);
        i_accepted <= 0;
        @(posedge i_clk);
        update_expected_state;
        check_outputs;

        if (expected_used != 2'b01) begin
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Test 5: Expected used=1");
        end

        @(negedge i_clk);
        clear_request;
        @(posedge i_clk);
        update_expected_state;
        check_outputs;

        @(negedge i_clk);
        drive_request(1'b1, 128'hW2, 16'h2, 32'hA2);
        @(posedge i_clk);
        update_expected_state;
        check_outputs;

        if (expected_used != 2'b10) begin
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Test 5: Expected used=2");
        end

        @(negedge i_clk);
        clear_request;
        @(posedge i_clk);
        update_expected_state;
        check_outputs;

        @(negedge i_clk);
        i_accepted <= 1;
        @(posedge i_clk);
        update_expected_state;
        check_outputs;

        if (expected_used != 2'b01) begin
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Test 5: Expected used=1 after first pop");
        end
        if (expected_buf[expected_rp[0]].wdata !== 128'hW2) begin
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Test 5: Remaining entry should be W2");
        end

        @(negedge i_clk);
        clear_accepted;
        @(posedge i_clk);
        update_expected_state;
        check_outputs;

        @(negedge i_clk);
        i_accepted <= 1;
        @(posedge i_clk);
        update_expected_state;
        check_outputs;

        if (expected_used != 2'b00) begin
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Test 5: Expected used=0 after second pop");
        end

        @(negedge i_clk);
        clear_accepted;
        @(posedge i_clk);
        update_expected_state;
        check_outputs;

        // ------------------------------------------------------------
        // All tests passed
        // ------------------------------------------------------------
        $display("ALL TESTS PASSED");
        $display("PASS: [REQ_WRITE_REQUEST_BUFFERING]");
        $finish;
    end

endmodule
