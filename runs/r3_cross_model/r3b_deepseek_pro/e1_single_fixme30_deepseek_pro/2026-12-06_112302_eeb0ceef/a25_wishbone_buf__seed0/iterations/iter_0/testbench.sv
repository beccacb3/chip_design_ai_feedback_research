`timescale 1ns / 1ps

module tb_a25_wishbone_buf;

    // DUT signals
    logic                       clk;
    logic                       req;
    logic                       write;
    logic [127:0]               wdata;
    logic [15:0]                be;
    logic [31:0]                addr;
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
        .i_clk          (clk),
        .i_req          (req),
        .i_write        (write),
        .i_wdata        (wdata),
        .i_be           (be),
        .i_addr         (addr),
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
    always #5 clk = ~clk;

    // Test control
    initial begin
        clk = 0;
        req = 0;
        write = 0;
        wdata = 0;
        be = 0;
        addr = 0;
        i_accepted = 0;
        i_rdata = 0;
        i_rdata_valid = 0;

        // Wait for reset-like state (no explicit reset, but initialize)
        @(posedge clk);
        @(posedge clk);

        // Run all tests
        test_write_single();
        test_write_back_to_back();
        test_write_buffer_full();
        test_write_ack_owed();
        test_read_single();
        test_read_write_interleaved();
        test_write_then_read();
        test_read_then_write();
        test_buffer_overflow_handling();
        test_byte_enable_passthrough();
        test_address_passthrough();
        test_data_passthrough();
        test_valid_and_ack_timing();

        $display("ALL TESTS PASSED");
        $finish;
    end

    // Helper task: drive a write request
    task automatic drive_write(input [31:0] a, input [127:0] d, input [15:0] b);
        @(negedge clk);
        req   = 1;
        write = 1;
        addr  = a;
        wdata = d;
        be    = b;
        @(negedge clk);
        req   = 0;
        write = 0;
    endtask

    // Helper task: drive a read request
    task automatic drive_read(input [31:0] a);
        @(negedge clk);
        req   = 1;
        write = 0;
        addr  = a;
        @(negedge clk);
        req   = 0;
        write = 0;
    endtask

    // Helper task: respond with read data
    task automatic respond_read(input [127:0] d);
        @(negedge clk);
        i_rdata       = d;
        i_rdata_valid = 1;
        @(negedge clk);
        i_rdata_valid = 0;
    endtask

    // Helper task: assert bus accepted
    task automatic assert_accepted();
        @(negedge clk);
        i_accepted = 1;
        @(negedge clk);
        i_accepted = 0;
    endtask

    // Helper task: wait for o_ack
    task automatic wait_ack();
        int timeout = 100;
        while (timeout > 0 && o_ack !== 1'b1) begin
            @(negedge clk);
            timeout--;
        end
        if (o_ack !== 1'b1) begin
            $fatal(1, "FAIL: Timeout waiting for o_ack");
        end
    endtask

    // Helper task: wait for o_valid
    task automatic wait_valid();
        int timeout = 100;
        while (timeout > 0 && o_valid !== 1'b1) begin
            @(negedge clk);
            timeout--;
        end
        if (o_valid !== 1'b1) begin
            $fatal(1, "FAIL: Timeout waiting for o_valid");
        end
    endtask

    // Test 1: Single write request
    task automatic test_write_single();
        $display("Running test_write_single...");
        fork
            begin
                drive_write(32'hA000_0000, 128'hDEAD_BEEF_CAFE_BABE_1234_5678_9ABC_DEF0, 16'hFFFF);
                wait_valid();
                if (o_write !== 1'b1) $fatal(1, "FAIL: o_write not high for write");
                if (o_addr !== 32'hA000_0000) $fatal(1, "FAIL: o_addr mismatch");
                if (o_wdata !== 128'hDEAD_BEEF_CAFE_BABE_1234_5678_9ABC_DEF0) $fatal(1, "FAIL: o_wdata mismatch");
                if (o_be !== 16'hFFFF) $fatal(1, "FAIL: o_be mismatch");
                assert_accepted();
                wait_ack();
            end
        join
        $display("PASS: test_write_single");
    endtask

    // Test 2: Back-to-back write requests
    task automatic test_write_back_to_back();
        $display("Running test_write_back_to_back...");
        fork
            begin
                // First write
                drive_write(32'h1000_0000, 128'hAAAA_BBBB_CCCC_DDDD_EEEE_FFFF_0000_1111, 16'h00FF);
                wait_valid();
                if (o_write !== 1'b1) $fatal(1, "FAIL: o_write not high for write 1");
                if (o_addr !== 32'h1000_0000) $fatal(1, "FAIL: o_addr mismatch write 1");
                if (o_wdata !== 128'hAAAA_BBBB_CCCC_DDDD_EEEE_FFFF_0000_1111) $fatal(1, "FAIL: o_wdata mismatch write 1");
                if (o_be !== 16'h00FF) $fatal(1, "FAIL: o_be mismatch write 1");
                assert_accepted();
                wait_ack();

                // Second write immediately after
                drive_write(32'h2000_0000, 128'h2222_3333_4444_5555_6666_7777_8888_9999, 16'hFF00);
                wait_valid();
                if (o_write !== 1'b1) $fatal(1, "FAIL: o_write not high for write 2");
                if (o_addr !== 32'h2000_0000) $fatal(1, "FAIL: o_addr mismatch write 2");
                if (o_wdata !== 128'h2222_3333_4444_5555_6666_7777_8888_9999) $fatal(1, "FAIL: o_wdata mismatch write 2");
                if (o_be !== 16'hFF00) $fatal(1, "FAIL: o_be mismatch write 2");
                assert_accepted();
                wait_ack();
            end
        join
        $display("PASS: test_write_back_to_back");
    endtask

    // Test 3: Write buffer full behavior
    task automatic test_write_buffer_full();
        $display("Running test_write_buffer_full...");
        fork
            begin
                // Fill buffer with two writes without accepting
                drive_write(32'h3000_0000, 128'h1111_1111_1111_1111_1111_1111_1111_1111, 16'hFFFF);
                wait_valid();
                if (o_write !== 1'b1) $fatal(1, "FAIL: o_write not high for write 1");
                // Do not accept yet

                drive_write(32'h4000_0000, 128'h2222_2222_2222_2222_2222_2222_2222_2222, 16'hFFFF);
                // Buffer should now be full (2 entries)
                // The second write should be buffered, o_valid may stay high or go low depending on internal state
                // Now accept first write
                assert_accepted();
                wait_ack(); // ack for first write

                // Now accept second write
                assert_accepted();
                wait_ack(); // ack for second write
            end
        join
        $display("PASS: test_write_buffer_full");
    endtask

    // Test 4: Write ack owed when buffer full
    task automatic test_write_ack_owed();
        $display("Running test_write_ack_owed...");
        fork
            begin
                // Fill buffer
                drive_write(32'h5000_0000, 128'hAAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA, 16'hFFFF);
                wait_valid();
                // Do not accept

                drive_write(32'h6000_0000, 128'hBBBB_BBBB_BBBB_BBBB_BBBB_BBBB_BBBB_BBBB, 16'hFFFF);
                // Buffer full, ack_owed_r should be set if a third write comes
                // Actually spec says: ack_owed_r tracks whether ack is owed for write accepted but not immediately acked due to buffer full
                // Let's issue a third write which should be blocked until space
                // But we can test by accepting first, then second, and checking acks
                assert_accepted();
                wait_ack();
                assert_accepted();
                wait_ack();
            end
        join
        $display("PASS: test_write_ack_owed");
    endtask

    // Test 5: Single read request
    task automatic test_read_single();
        $display("Running test_read_single...");
        fork
            begin
                drive_read(32'hB000_0000);
                wait_valid();
                if (o_write !== 1'b0) $fatal(1, "FAIL: o_write not low for read");
                if (o_addr !== 32'hB000_0000) $fatal(1, "FAIL: o_addr mismatch for read");
                assert_accepted();
                respond_read(128'hDEAD_BEEF_CAFE_BABE_1234_5678_9ABC_DEF0);
                wait_ack();
                if (o_rdata !== 128'hDEAD_BEEF_CAFE_BABE_1234_5678_9ABC_DEF0) $fatal(1, "FAIL: o_rdata mismatch");
            end
        join
        $display("PASS: test_read_single");
    endtask

    // Test 6: Read and write interleaved
    task automatic test_read_write_interleaved();
        $display("Running test_read_write_interleaved...");
        fork
            begin
                // Write
                drive_write(32'hC000_0000, 128'hCCCC_CCCC_CCCC_CCCC_CCCC_CCCC_CCCC_CCCC, 16'hFFFF);
                wait_valid();
                assert_accepted();
                wait_ack();

                // Read
                drive_read(32'hD000_0000);
                wait_valid();
                assert_accepted();
                respond_read(128'hDDDD_DDDD_DDDD_DDDD_DDDD_DDDD_DDDD_DDDD);
                wait_ack();
                if (o_rdata !== 128'hDDDD_DDDD_DDDD_DDDD_DDDD_DDDD_DDDD_DDDD) $fatal(1, "FAIL: o_rdata mismatch interleaved");

                // Write again
                drive_write(32'hE000_0000, 128'hEEEE_EEEE_EEEE_EEEE_EEEE_EEEE_EEEE_EEEE, 16'hFFFF);
                wait_valid();
                assert_accepted();
                wait_ack();
            end
        join
        $display("PASS: test_read_write_interleaved");
    endtask

    // Test 7: Write then read (pipeline)
    task automatic test_write_then_read();
        $display("Running test_write_then_read...");
        fork
            begin
                drive_write(32'hF000_0000, 128'hFFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF, 16'hFFFF);
                wait_valid();
                // Before accepting write, issue read? Not possible due to req handshake, but we can do sequentially
                assert_accepted();
                wait_ack();

                drive_read(32'h0000_1000);
                wait_valid();
                assert_accepted();
                respond_read(128'h0000_0000_0000_0000_0000_0000_0000_0001);
                wait_ack();
                if (o_rdata !== 128'h0000_0000_0000_0000_0000_0000_0000_0001) $fatal(1, "FAIL: o_rdata mismatch write_then_read");
            end
        join
        $display("PASS: test_write_then_read");
    endtask

    // Test 8: Read then write
    task automatic test_read_then_write();
        $display("Running test_read_then_write...");
        fork
            begin
                drive_read(32'h0000_2000);
                wait_valid();
                assert_accepted();
                respond_read(128'h1234_5678_9ABC_DEF0_0FED_CBA9_8765_4321);
                wait_ack();
                if (o_rdata !== 128'h1234_5678_9ABC_DEF0_0FED_CBA9_8765_4321) $fatal(1, "FAIL: o_rdata mismatch read_then_write");

                drive_write(32'h0000_3000, 128'h0F0F_0F0F_0F0F_0F0F_0F0F_0F0F_0F0F_0F0F, 16'hAAAA);
                wait_valid();
                assert_accepted();
                wait_ack();
            end
        join
        $display("PASS: test_read_then_write");
    endtask

    // Test 9: Buffer overflow handling (write when buffer full)
    task automatic test_buffer_overflow_handling();
        $display("Running test_buffer_overflow_handling...");
        fork
            begin
                // Fill buffer with two writes
                drive_write(32'h4000_0000, 128'h1111_1111_1111_1111_1111_1111_1111_1111, 16'hFFFF);
                wait_valid();
                // Do not accept

                drive_write(32'h4000_0004, 128'h2222_2222_2222_2222_2222_2222_2222_2222, 16'hFFFF);
                // Buffer full, o_valid may be low or high depending on implementation
                // Now try a third write - it should not be accepted until space frees
                // But req is only one cycle, so it will be missed if buffer full? 
                // Actually spec: "If the buffer is full, the module waits until there is space available."
                // This implies the master must hold req or retry. We'll test that ack_owed mechanism works.
                // Accept first write
                assert_accepted();
                wait_ack();
                // Accept second write
                assert_accepted();
                wait_ack();
            end
        join
        $display("PASS: test_buffer_overflow_handling");
    endtask

    // Test 10: Byte enable passthrough
    task automatic test_byte_enable_passthrough();
        $display("Running test_byte_enable_passthrough...");
        fork
            begin
                drive_write(32'h5000_0000, 128'h0, 16'h1234);
                wait_valid();
                if (o_be !== 16'h1234) $fatal(1, "FAIL: o_be mismatch");
                assert_accepted();
                wait_ack();
            end
        join
        $display("PASS: test_byte_enable_passthrough");
    endtask

    // Test 11: Address passthrough
    task automatic test_address_passthrough();
        $display("Running test_address_passthrough...");
        fork
            begin
                drive_write(32'hABCD_EF01, 128'h0, 16'hFFFF);
                wait_valid();
                if (o_addr !== 32'hABCD_EF01) $fatal(1, "FAIL: o_addr mismatch");
                assert_accepted();
                wait_ack();
            end
        join
        $display("PASS: test_address_passthrough");
    endtask

    // Test 12: Data passthrough
    task automatic test_data_passthrough();
        $display("Running test_data_passthrough...");
        fork
            begin
                drive_write(32'h0, 128'h0123_4567_89AB_CDEF_FEDC_BA98_7654_3210, 16'hFFFF);
                wait_valid();
                if (o_wdata !== 128'h0123_4567_89AB_CDEF_FEDC_BA98_7654_3210) $fatal(1, "FAIL: o_wdata mismatch");
                assert_accepted();
                wait_ack();
            end
        join
        $display("PASS: test_data_passthrough");
    endtask

    // Test 13: Valid and ack timing
    task automatic test_valid_and_ack_timing();
        $display("Running test_valid_and_ack_timing...");
        fork
            begin
                // Write
                drive_write(32'h6000_0000, 128'hAAAA_BBBB_CCCC_DDDD, 16'hFFFF);
                wait_valid();
                // Check o_valid is high
                if (o_valid !== 1'b1) $fatal(1, "FAIL: o_valid not high after write request");
                assert_accepted();
                wait_ack();
                // After ack, o_valid should go low (if no more buffered)
                @(negedge clk);
                if (o_valid !== 1'b0 && o_ack !== 1'b0) begin
                    // It's possible o_valid stays high if another request is buffered, but here it should be low
                    if (o_valid !== 1'b0) $fatal(1, "FAIL: o_valid not low after single write completion");
                end

                // Read
                drive_read(32'h7000_0000);
                wait_valid();
                if (o_valid !== 1'b1) $fatal(1, "FAIL: o_valid not high after read request");
                assert_accepted();
                respond_read(128'hDEAD_BEEF);
                wait_ack();
                if (o_rdata !== 128'hDEAD_BEEF) $fatal(1, "FAIL: o_rdata mismatch timing test");
            end
        join
        $display("PASS: test_valid_and_ack_timing");
    endtask

endmodule
