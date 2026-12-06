module tb_REQ_BUFFER_POP_FORWARDING;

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

    // Test state
    typedef struct {
        logic [127:0] wdata;
        logic [15:0]  be;
        logic [31:0]  addr;
        logic         write;
    } wb_request_t;

    // Expected buffer model
    wb_request_t expected_buf [0:1];
    logic [1:0]  expected_used;
    logic        expected_rp;
    logic        expected_wp;

    // Task to reset DUT and testbench state
    task automatic reset_all();
        i_clk   = 0;
        i_req   = 0;
        i_write = 0;
        i_wdata = 128'h0;
        i_be    = 16'h0;
        i_addr  = 32'h0;
        i_accepted = 0;
        i_rdata = 128'h0;
        i_rdata_valid = 0;

        expected_used = 2'b00;
        expected_rp   = 1'b0;
        expected_wp   = 1'b0;
        expected_buf[0] = '{wdata: 128'h0, be: 16'h0, addr: 32'h0, write: 1'b0};
        expected_buf[1] = '{wdata: 128'h0, be: 16'h0, addr: 32'h0, write: 1'b0};

        // Apply reset sequence: drive inputs low for a few cycles
        repeat(5) @(posedge i_clk);
    endtask

    // Task to drive a write request and update expected buffer
    task automatic drive_write_request(
        input [127:0] wdata,
        input [15:0]  be,
        input [31:0]  addr
    );
        i_req   <= 1;
        i_write <= 1;
        i_wdata <= wdata;
        i_be    <= be;
        i_addr  <= addr;
        i_accepted <= 0;
        i_rdata_valid <= 0;

        // Wait for request to be accepted (o_ack)
        do begin
            @(posedge i_clk);
        end while (!o_ack);

        // Update expected buffer model
        expected_buf[expected_wp].wdata = wdata;
        expected_buf[expected_wp].be    = be;
        expected_buf[expected_wp].addr  = addr;
        expected_buf[expected_wp].write = 1'b1;
        expected_wp   = ~expected_wp;
        expected_used = expected_used + 2'b01;

        // Deassert request
        i_req   <= 0;
        i_write <= 0;
        @(posedge i_clk);
    endtask

    // Task to check DUT outputs against expected buffer state
    task automatic check_outputs();
        if (expected_used == 2'b00) begin
            // Buffer empty: o_valid should be 0
            if (o_valid !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] Buffer empty but o_valid is %b, expected 0", o_valid);
            end
        end else begin
            // Buffer non-empty: o_valid should be 1
            if (o_valid !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] Buffer non-empty but o_valid is %b, expected 1", o_valid);
            end
            // Check output data matches expected buffer entry at read pointer
            if (o_wdata !== expected_buf[expected_rp].wdata) begin
                $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] o_wdata mismatch: got %h, expected %h",
                       o_wdata, expected_buf[expected_rp].wdata);
            end
            if (o_be !== expected_buf[expected_rp].be) begin
                $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] o_be mismatch: got %h, expected %h",
                       o_be, expected_buf[expected_rp].be);
            end
            if (o_addr !== expected_buf[expected_rp].addr) begin
                $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] o_addr mismatch: got %h, expected %h",
                       o_addr, expected_buf[expected_rp].addr);
            end
            if (o_write !== expected_buf[expected_rp].write) begin
                $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] o_write mismatch: got %b, expected %b",
                       o_write, expected_buf[expected_rp].write);
            end
        end
    endtask

    // Task to pop a buffered request by asserting i_accepted
    task automatic pop_buffered_request();
        // Pre-condition: buffer non-empty, o_valid high
        if (expected_used == 2'b00) begin
            $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] Attempted pop on empty buffer");
        end

        // Assert i_accepted
        i_accepted <= 1;
        @(posedge i_clk);

        // Check that o_ack is not asserted during pop (pop does not generate o_ack)
        // Actually, pop is just forwarding; o_ack is for new requests.
        // The spec says: pop when output is valid and accepted by bus.
        // We just need to verify buffer state updates.

        // Update expected state: pop the entry
        expected_rp   = ~expected_rp;
        expected_used = expected_used - 2'b01;

        // Deassert i_accepted
        i_accepted <= 0;
        @(posedge i_clk);

        // Verify outputs after pop
        check_outputs();
    endtask

    // Test: pop_buffered_request
    task automatic test_pop_buffered_request();
        $display("Running test_pop_buffered_request...");

        // Buffer one write request
        drive_write_request(128'hAAAA_BBBB_CCCC_DDDD_1111_2222_3333_4444,
                            16'hFF,
                            32'h1000_0000);

        // Verify buffer state: used=1, valid output
        if (expected_used !== 2'b01) begin
            $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] After first write, expected_used=%b", expected_used);
        end
        check_outputs();

        // Pop the buffered request
        pop_buffered_request();

        // Verify buffer is now empty
        if (expected_used !== 2'b00) begin
            $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] After pop, expected_used=%b, expected 0", expected_used);
        end
        if (o_valid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] After pop, o_valid should be 0");
        end

        $display("test_pop_buffered_request PASSED");
    endtask

    // Test: pop_with_multiple_buffered
    task automatic test_pop_with_multiple_buffered();
        $display("Running test_pop_with_multiple_buffered...");

        // Buffer two write requests
        drive_write_request(128'hDEAD_BEEF_CAFE_BABE_0000_0000_0000_0001,
                            16'hAA,
                            32'h2000_0000);

        drive_write_request(128'hFEED_FACE_DEAD_C0DE_0000_0000_0000_0002,
                            16'h55,
                            32'h3000_0000);

        // Verify buffer full: used=2
        if (expected_used !== 2'b10) begin
            $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] After two writes, expected_used=%b, expected 2", expected_used);
        end
        check_outputs();

        // Pop first request
        pop_buffered_request();

        // Verify used=1, output now shows second request
        if (expected_used !== 2'b01) begin
            $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] After first pop, expected_used=%b, expected 1", expected_used);
        end
        check_outputs();

        // Pop second request
        pop_buffered_request();

        // Verify buffer empty
        if (expected_used !== 2'b00) begin
            $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] After second pop, expected_used=%b, expected 0", expected_used);
        end
        if (o_valid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] After second pop, o_valid should be 0");
        end

        $display("test_pop_with_multiple_buffered PASSED");
    endtask

    // Main test sequence
    initial begin
        reset_all();

        test_pop_buffered_request();
        test_pop_with_multiple_buffered();

        $display("PASS: [REQ_BUFFER_POP_FORWARDING]");
        $finish;
    end

endmodule
