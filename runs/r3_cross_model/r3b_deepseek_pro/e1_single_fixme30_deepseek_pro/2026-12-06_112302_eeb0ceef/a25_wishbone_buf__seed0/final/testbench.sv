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
        repeat (2) @(posedge clk);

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

    //----------------------------------------------------------------------
    // Helper: drive stimulus on posedge to avoid races with DUT sampling
    //----------------------------------------------------------------------
    task automatic drive_write(input [31:0] a, input [127:0] d, input [15:0] b);
        @(posedge clk);
        req   <= 1;
        write <= 1;
        addr  <= a;
        wdata <= d;
        be    <= b;
        @(posedge clk);
        req   <= 0;
        write <= 0;
        addr  <= 0;
        wdata <= 0;
        be    <= 0;
    endtask

    task automatic drive_read(input [31:0] a);
        @(posedge clk);
        req   <= 1;
        write <= 0;
        addr  <= a;
        @(posedge clk);
        req   <= 0;
        write <= 0;
        addr  <= 0;
    endtask

    task automatic respond_read(input [127:0] d);
        @(posedge clk);
        i_rdata       <= d;
        i_rdata_valid <= 1;
        @(posedge clk);
        i_rdata_valid <= 0;
    endtask

    //----------------------------------------------------------------------
    // Wait helpers: sample outputs on negedge after posedge updates settle
    //----------------------------------------------------------------------
    task automatic wait_valid();
        int timeout = 1000;
        while (timeout > 0 && o_valid !== 1'b1) begin
            @(negedge clk);
            timeout--;
        end
        if (o_valid !== 1'b1) begin
            $fatal(1, "FAIL: Timeout waiting for o_valid");
        end
    endtask

    task automatic wait_ack();
        int timeout = 1000;
        while (timeout > 0 && o_ack !== 1'b1) begin
            @(negedge clk);
            timeout--;
        end
        if (o_ack !== 1'b1) begin
            $fatal(1, "FAIL: Timeout waiting for o_ack");
        end
    endtask

    //----------------------------------------------------------------------
    // Complete transaction helpers
    //----------------------------------------------------------------------
    task automatic do_write(input [31:0] a, input [127:0] d, input [15:0] b);
        drive_write(a, d, b);
        // Wait for o_valid to be asserted, then assert i_accepted in the same cycle
        @(posedge clk);
        if (o_valid !== 1'b1) begin
            // o_valid may not be asserted immediately; wait for it
            while (o_valid !== 1'b1) begin
                @(posedge clk);
            end
        end
        // Now o_valid is high on this posedge; assert i_accepted combinatorially
        // so the DUT sees both in the same cycle
        i_accepted <= 1;
        if (o_write !== 1'b1) $fatal(1, "FAIL: o_write not high for write");
        if (o_addr !== a) $fatal(1, "FAIL: o_addr mismatch in write");
        if (o_wdata !== d) $fatal(1, "FAIL: o_wdata mismatch in write");
        if (o_be !== b) $fatal(1, "FAIL: o_be mismatch in write");
        @(posedge clk);
        i_accepted <= 0;
        wait_ack();
    endtask

    task automatic do_read(input [31:0] a, input [127:0] expected_data);
        drive_read(a);
        // Wait for o_valid to be asserted, then assert i_accepted in the same cycle
        @(posedge clk);
        if (o_valid !== 1'b1) begin
            while (o_valid !== 1'b1) begin
                @(posedge clk);
            end
        end
        i_accepted <= 1;
        if (o_write !== 1'b0) $fatal(1, "FAIL: o_write not low for read");
        if (o_addr !== a) $fatal(1, "FAIL: o_addr mismatch in read");
        @(posedge clk);
        i_accepted <= 0;
        respond_read(expected_data);
        wait_ack();
        if (o_rdata !== expected_data) $fatal(1, "FAIL: o_rdata mismatch in read");
    endtask

    //----------------------------------------------------------------------
    // Test 1: Single write request
    //----------------------------------------------------------------------
    task automatic test_write_single();
        $display("Running test_write_single...");
        do_write(32'hA000_0000, 128'hDEAD_BEEF_CAFE_BABE_1234_5678_9ABC_DEF0, 16'hFFFF);
        $display("PASS: test_write_single");
    endtask

    //----------------------------------------------------------------------
    // Test 2: Back-to-back write requests
    //----------------------------------------------------------------------
    task automatic test_write_back_to_back();
        $display("Running test_write_back_to_back...");
        do_write(32'h1000_0000, 128'hAAAA_BBBB_CCCC_DDDD_EEEE_FFFF_0000_1111, 16'h00FF);
        do_write(32'h2000_0000, 128'h2222_3333_4444_5555_6666_7777_8888_9999, 16'hFF00);
        $display("PASS: test_write_back_to_back");
    endtask

    //----------------------------------------------------------------------
    // Test 3: Write buffer full behavior
    //----------------------------------------------------------------------
    task automatic test_write_buffer_full();
        $display("Running test_write_buffer_full...");
        // Fill buffer with two writes without accepting
        drive_write(32'h3000_0000, 128'h1111_1111_1111_1111_1111_1111_1111_1111, 16'hFFFF);
        // Wait for o_valid and check outputs, but do NOT accept yet
        @(posedge clk);
        if (o_valid !== 1'b1) begin
            while (o_valid !== 1'b1) @(posedge clk);
        end
        if (o_write !== 1'b1) $fatal(1, "FAIL: o_write not high for write 1");
        if (o_addr !== 32'h3000_0000) $fatal(1, "FAIL: o_addr mismatch write 1");
        if (o_wdata !== 128'h1111_1111_1111_1111_1111_1111_1111_1111) $fatal(1, "FAIL: o_wdata mismatch write 1");
        if (o_be !== 16'hFFFF) $fatal(1, "FAIL: o_be mismatch write 1");
        // Do not accept yet - first write stays in buffer

        drive_write(32'h4000_0000, 128'h2222_2222_2222_2222_2222_2222_2222_2222, 16'hFFFF);
        // Buffer should now be full (2 entries)
        // Now accept first write
        @(posedge clk);
        i_accepted <= 1;
        @(posedge clk);
        i_accepted <= 0;
        wait_ack(); // ack for first write

        // Now accept second write
        @(posedge clk);
        i_accepted <= 1;
        @(posedge clk);
        i_accepted <= 0;
        wait_ack(); // ack for second write

        $display("PASS: test_write_buffer_full");
    endtask

    //----------------------------------------------------------------------
    // Test 4: Write ack owed when buffer full
    //----------------------------------------------------------------------
    task automatic test_write_ack_owed();
        $display("Running test_write_ack_owed...");
        // Fill buffer with two writes
        drive_write(32'h5000_0000, 128'hAAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA, 16'hFFFF);
        @(posedge clk);
        if (o_valid !== 1'b1) begin
            while (o_valid !== 1'b1) @(posedge clk);
        end
        if (o_write !== 1'b1) $fatal(1, "FAIL: o_write not high for write 1");
        // Do not accept

        drive_write(32'h6000_0000, 128'hBBBB_BBBB_BBBB_BBBB_BBBB_BBBB_BBBB_BBBB, 16'hFFFF);
        // Buffer full (2 entries)
        // Accept first, then second
        @(posedge clk);
        i_accepted <= 1;
        @(posedge clk);
        i_accepted <= 0;
        wait_ack();
        @(posedge clk);
        i_accepted <= 1;
        @(posedge clk);
        i_accepted <= 0;
        wait_ack();

        $display("PASS: test_write_ack_owed");
    endtask

    //----------------------------------------------------------------------
    // Test 5: Single read request
    //----------------------------------------------------------------------
    task automatic test_read_single();
        $display("Running test_read_single...");
        do_read(32'hB000_0000, 128'hDEAD_BEEF_CAFE_BABE_1234_5678_9ABC_DEF0);
        $display("PASS: test_read_single");
    endtask

    //----------------------------------------------------------------------
    // Test 6: Read and write interleaved
    //----------------------------------------------------------------------
    task automatic test_read_write_interleaved();
        $display("Running test_read_write_interleaved...");
        do_write(32'hC000_0000, 128'hCCCC_CCCC_CCCC_CCCC_CCCC_CCCC_CCCC_CCCC, 16'hFFFF);
        do_read(32'hD000_0000, 128'hDDDD_DDDD_DDDD_DDDD_DDDD_DDDD_DDDD_DDDD);
        do_write(32'hE000_0000, 128'hEEEE_EEEE_EEEE_EEEE_EEEE_EEEE_EEEE_EEEE, 16'hFFFF);
        $display("PASS: test_read_write_interleaved");
    endtask

    //----------------------------------------------------------------------
    // Test 7: Write then read
    //----------------------------------------------------------------------
    task automatic test_write_then_read();
        $display("Running test_write_then_read...");
        do_write(32'hF000_0000, 128'hFFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF, 16'hFFFF);
        do_read(32'h0000_1000, 128'h0000_0000_0000_0000_0000_0000_0000_0001);
        $display("PASS: test_write_then_read");
    endtask

    //----------------------------------------------------------------------
    // Test 8: Read then write
    //----------------------------------------------------------------------
    task automatic test_read_then_write();
        $display("Running test_read_then_write...");
        do_read(32'h0000_2000, 128'h1234_5678_9ABC_DEF0_0FED_CBA9_8765_4321);
        do_write(32'h0000_3000, 128'h0F0F_0F0F_0F0F_0F0F_0F0F_0F0F_0F0F_0F0F, 16'hAAAA);
        $display("PASS: test_read_then_write");
    endtask

    //----------------------------------------------------------------------
    // Test 9: Buffer overflow handling (write when buffer full)
    //----------------------------------------------------------------------
    task automatic test_buffer_overflow_handling();
        $display("Running test_buffer_overflow_handling...");
        // Fill buffer with two writes without accepting
        drive_write(32'h4000_0000, 128'h1111_1111_1111_1111_1111_1111_1111_1111, 16'hFFFF);
        @(posedge clk);
        if (o_valid !== 1'b1) begin
            while (o_valid !== 1'b1) @(posedge clk);
        end
        if (o_write !== 1'b1) $fatal(1, "FAIL: o_write not high for write 1");
        // Do not accept

        drive_write(32'h4000_0004, 128'h2222_2222_2222_2222_2222_2222_2222_2222, 16'hFFFF);
        // Buffer full (2 entries)
        // Accept first write
        @(posedge clk);
        i_accepted <= 1;
        @(posedge clk);
        i_accepted <= 0;
        wait_ack();
        // Accept second write
        @(posedge clk);
        i_accepted <= 1;
        @(posedge clk);
        i_accepted <= 0;
        wait_ack();

        $display("PASS: test_buffer_overflow_handling");
    endtask

    //----------------------------------------------------------------------
    // Test 10: Byte enable passthrough
    //----------------------------------------------------------------------
    task automatic test_byte_enable_passthrough();
        $display("Running test_byte_enable_passthrough...");
        do_write(32'h5000_0000, 128'h0, 16'h1234);
        $display("PASS: test_byte_enable_passthrough");
    endtask

    //----------------------------------------------------------------------
    // Test 11: Address passthrough
    //----------------------------------------------------------------------
    task automatic test_address_passthrough();
        $display("Running test_address_passthrough...");
        do_write(32'hABCD_EF01, 128'h0, 16'hFFFF);
        $display("PASS: test_address_passthrough");
    endtask

    //----------------------------------------------------------------------
    // Test 12: Data passthrough
    //----------------------------------------------------------------------
    task automatic test_data_passthrough();
        $display("Running test_data_passthrough...");
        do_write(32'h0, 128'h0123_4567_89AB_CDEF_FEDC_BA98_7654_3210, 16'hFFFF);
        $display("PASS: test_data_passthrough");
    endtask

    //----------------------------------------------------------------------
    // Test 13: Valid and ack timing
    //----------------------------------------------------------------------
    task automatic test_valid_and_ack_timing();
        $display("Running test_valid_and_ack_timing...");
        // Write
        drive_write(32'h6000_0000, 128'hAAAA_BBBB_CCCC_DDDD, 16'hFFFF);
        @(posedge clk);
        if (o_valid !== 1'b1) begin
            while (o_valid !== 1'b1) @(posedge clk);
        end
        if (o_valid !== 1'b1) $fatal(1, "FAIL: o_valid not high after write request");
        i_accepted <= 1;
        @(posedge clk);
        i_accepted <= 0;
        wait_ack();
        // After ack, check that o_valid eventually goes low when buffer empty
        @(negedge clk);
        if (o_valid !== 1'b0) begin
            $fatal(1, "FAIL: o_valid not low after single write completion");
        end

        // Read
        drive_read(32'h7000_0000);
        @(posedge clk);
        if (o_valid !== 1'b1) begin
            while (o_valid !== 1'b1) @(posedge clk);
        end
        if (o_valid !== 1'b1) $fatal(1, "FAIL: o_valid not high after read request");
        i_accepted <= 1;
        @(posedge clk);
        i_accepted <= 0;
        respond_read(128'hDEAD_BEEF);
        wait_ack();
        if (o_rdata !== 128'hDEAD_BEEF) $fatal(1, "FAIL: o_rdata mismatch timing test");

        $display("PASS: test_valid_and_ack_timing");
    endtask

endmodule
