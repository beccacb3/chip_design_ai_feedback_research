module tb_REQ_READ_OPERATION;

    // DUT parameters and local constants
    localparam DW = 8;
    localparam FIFO_DEPTH = 4;

    // DUT signals
    logic clk;
    logic rst;
    logic clr;
    logic [DW:1] din;
    logic we;
    logic [DW:1] dout;
    logic re;
    logic full;
    logic empty;

    // Testbench state
    logic [DW:1] expected_mem [0:FIFO_DEPTH-1];
    logic [1:0]  expected_rp;
    logic [1:0]  expected_wp;
    logic        expected_gb;
    logic [DW:1] expected_dout;
    int          write_count;
    int          read_count;

    // DUT instantiation
    fifo4 #(.dw(DW)) dut (
        .clk   (clk),
        .rst   (rst),
        .clr   (clr),
        .din   (din),
        .we    (we),
        .dout  (dout),
        .re    (re),
        .full  (full),
        .empty (empty)
    );

    // Clock generation
    always #5 clk = ~clk;

    // Task: Initialize DUT and testbench state
    task automatic init();
        clk   = 0;
        rst   = 1;
        clr   = 0;
        din   = '0;
        we    = 0;
        re    = 0;
        expected_rp   = 0;
        expected_wp   = 0;
        expected_gb   = 0;
        write_count   = 0;
        read_count    = 0;
        expected_dout = '0;
        foreach (expected_mem[i]) expected_mem[i] = '0;

        // Apply reset
        @(negedge clk);
        rst = 0;
        @(negedge clk);
        rst = 1;
        @(negedge clk);

        // Verify reset state
        check_empty_flag(1);
        check_full_flag(0);
    endtask

    // Task: Write one word to FIFO
    task automatic write_word(input logic [DW:1] data);
        @(negedge clk);
        din = data;
        we  = 1;
        re  = 0;
        @(negedge clk);
        we  = 0;

        // Update expected state
        expected_mem[expected_wp] = data;
        expected_wp = expected_wp + 1;
        if (expected_wp == expected_rp)
            expected_gb = 1;
        write_count++;
    endtask

    // Task: Read one word from FIFO
    task automatic read_word();
        @(negedge clk);
        re  = 1;
        we  = 0;
        @(negedge clk);
        re  = 0;

        // Update expected state
        expected_dout = expected_mem[expected_rp];
        expected_rp = expected_rp + 1;
        if (expected_gb)
            expected_gb = 0;
        read_count++;
    endtask

    // Task: Check empty flag
    task automatic check_empty_flag(input logic expected);
        if (empty !== expected) begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] empty flag mismatch. Expected %b, got %b",
                   expected, empty);
        end
    endtask

    // Task: Check full flag
    task automatic check_full_flag(input logic expected);
        if (full !== expected) begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] full flag mismatch. Expected %b, got %b",
                   expected, full);
        end
    endtask

    // Task: Check dout value
    task automatic check_dout(input logic [DW:1] expected);
        if (dout !== expected) begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] dout mismatch. Expected %h, got %h",
                   expected, dout);
        end
    endtask

    // Task: Fill FIFO completely
    task automatic fill_fifo();
        for (int i = 0; i < FIFO_DEPTH; i++) begin
            write_word(DW'(i + 1));
        end
        check_full_flag(1);
        check_empty_flag(0);
    endtask

    // Task: Empty FIFO completely
    task automatic empty_fifo();
        for (int i = 0; i < FIFO_DEPTH; i++) begin
            read_word();
            check_dout(expected_dout);
        end
        check_empty_flag(1);
        check_full_flag(0);
    endtask

    // Test: read_when_not_empty
    task automatic test_read_when_not_empty();
        $display("Running test_read_when_not_empty...");
        init();

        // Write two words
        write_word(8'hAA);
        write_word(8'hBB);

        // Read first word
        read_word();
        check_dout(8'hAA);
        check_empty_flag(0);

        // Read second word
        read_word();
        check_dout(8'hBB);
        check_empty_flag(1);

        $display("test_read_when_not_empty PASSED");
    endtask

    // Test: read_from_first_slot
    task automatic test_read_from_first_slot();
        $display("Running test_read_from_first_slot...");
        init();

        // Write one word to slot 0
        write_word(8'h11);

        // Read from slot 0
        read_word();
        check_dout(8'h11);
        check_empty_flag(1);

        $display("test_read_from_first_slot PASSED");
    endtask

    // Test: read_from_last_slot
    task automatic test_read_from_last_slot();
        $display("Running test_read_from_last_slot...");
        init();

        // Fill FIFO (slots 0,1,2,3)
        fill_fifo();

        // Read all except last
        for (int i = 0; i < FIFO_DEPTH-1; i++) begin
            read_word();
            check_dout(expected_dout);
        end

        // Now read from last slot (slot 3)
        read_word();
        check_dout(8'h04);  // Last written value was 4
        check_empty_flag(1);

        $display("test_read_from_last_slot PASSED");
    endtask

    // Test: read_when_full
    task automatic test_read_when_full();
        $display("Running test_read_when_full...");
        init();

        // Fill FIFO
        fill_fifo();

        // Read while full - first read should succeed and deassert full
        read_word();
        check_dout(8'h01);
        check_full_flag(0);
        check_empty_flag(0);

        // Read remaining
        for (int i = 1; i < FIFO_DEPTH; i++) begin
            read_word();
            check_dout(expected_dout);
        end
        check_empty_flag(1);

        $display("test_read_when_full PASSED");
    endtask

    // Test: read pointer wrap-around
    task automatic test_read_pointer_wraparound();
        $display("Running test_read_pointer_wraparound...");
        init();

        // Fill FIFO
        fill_fifo();

        // Read all 4 entries
        empty_fifo();

        // Write two more entries (should wrap to slots 0,1)
        write_word(8'h55);
        write_word(8'h66);

        // Read them back
        read_word();
        check_dout(8'h55);
        read_word();
        check_dout(8'h66);
        check_empty_flag(1);

        $display("test_read_pointer_wraparound PASSED");
    endtask

    // Test: read after clear
    task automatic test_read_after_clear();
        $display("Running test_read_after_clear...");
        init();

        // Write two words
        write_word(8'hAA);
        write_word(8'hBB);

        // Assert clear
        @(negedge clk);
        clr = 1;
        @(negedge clk);
        clr = 0;

        // Reset expected state
        expected_rp = 0;
        expected_wp = 0;
        expected_gb = 0;
        write_count = 0;
        read_count  = 0;

        check_empty_flag(1);
        check_full_flag(0);

        // Write and read to verify normal operation
        write_word(8'hCC);
        read_word();
        check_dout(8'hCC);
        check_empty_flag(1);

        $display("test_read_after_clear PASSED");
    endtask

    // Test: consecutive reads without writes
    task automatic test_consecutive_reads();
        $display("Running test_consecutive_reads...");
        init();

        // Write three words
        write_word(8'h10);
        write_word(8'h20);
        write_word(8'h30);

        // Read all three consecutively
        read_word();
        check_dout(8'h10);
        read_word();
        check_dout(8'h20);
        read_word();
        check_dout(8'h30);
        check_empty_flag(1);

        $display("test_consecutive_reads PASSED");
    endtask

    // Test: read with re held high for multiple cycles
    task automatic test_read_multiple_cycles();
        $display("Running test_read_multiple_cycles...");
        init();

        // Write two words
        write_word(8'h77);
        write_word(8'h88);

        // Assert re for two cycles - should read two words
        @(negedge clk);
        re = 1;
        @(negedge clk);  // First read
        check_dout(8'h77);
        @(negedge clk);  // Second read
        check_dout(8'h88);
        re = 0;

        check_empty_flag(1);

        $display("test_read_multiple_cycles PASSED");
    endtask

    // Main test sequence
    initial begin
        $display("Starting tb_REQ_READ_OPERATION...");

        test_read_when_not_empty();
        test_read_from_first_slot();
        test_read_from_last_slot();
        test_read_when_full();
        test_read_pointer_wraparound();
        test_read_after_clear();
        test_consecutive_reads();
        test_read_multiple_cycles();

        $display("PASS: [REQ_READ_OPERATION]");
        $finish;
    end

endmodule
