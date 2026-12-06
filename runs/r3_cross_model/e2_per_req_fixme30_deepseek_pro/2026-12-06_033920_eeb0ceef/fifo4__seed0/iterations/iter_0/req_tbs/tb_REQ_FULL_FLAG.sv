module tb_REQ_FULL_FLAG;

    // DUT parameters
    localparam DW = 8;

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

    // Instantiate DUT
    fifo4 #(.dw(DW)) dut (
        .clk(clk),
        .rst(rst),
        .clr(clr),
        .din(din),
        .we(we),
        .dout(dout),
        .re(re),
        .full(full),
        .empty(empty)
    );

    // Clock generation
    always #5 clk = ~clk;

    // Test variables
    integer test_num;
    integer i;
    logic [DW:1] expected_data [0:3];
    integer write_count;
    integer read_count;
    logic [1:0] expected_wp;
    logic [1:0] expected_rp;
    logic expected_gb;

    // Task to initialize DUT via reset
    task automatic reset_dut();
        rst = 1'b0;
        clr = 1'b0;
        we = 1'b0;
        re = 1'b0;
        din = {DW{1'b0}};
        @(posedge clk);
        rst = 1'b1;
        @(posedge clk);
        rst = 1'b0;
        @(posedge clk);
    endtask

    // Task to clear DUT via clr
    task automatic clear_dut();
        clr = 1'b1;
        @(posedge clk);
        clr = 1'b0;
        @(posedge clk);
    endtask

    // Task to write one word to FIFO
    task automatic write_fifo(input logic [DW:1] data);
        @(negedge clk);
        din = data;
        we = 1'b1;
        re = 1'b0;
        @(posedge clk);
        we = 1'b0;
        @(negedge clk);
    endtask

    // Task to read one word from FIFO
    task automatic read_fifo();
        @(negedge clk);
        we = 1'b0;
        re = 1'b1;
        @(posedge clk);
        re = 1'b0;
        @(negedge clk);
    endtask

    // Task to check full flag
    task automatic check_full(input logic expected, input string reason);
        if (full !== expected) begin
            $fatal(1, "FAIL: Test %0d - Full flag mismatch. Expected %b, got %b. Reason: %s",
                   test_num, expected, full, reason);
        end
    endtask

    // Task to check empty flag
    task automatic check_empty(input logic expected, input string reason);
        if (empty !== expected) begin
            $fatal(1, "FAIL: Test %0d - Empty flag mismatch. Expected %b, got %b. Reason: %s",
                   test_num, expected, empty, reason);
        end
    endtask

    // Task to check dout
    task automatic check_dout(input logic [DW:1] expected, input string reason);
        if (dout !== expected) begin
            $fatal(1, "FAIL: Test %0d - Dout mismatch. Expected %h, got %h. Reason: %s",
                   test_num, expected, dout, reason);
        end
    endtask

    // Main test sequence
    initial begin
        clk = 1'b0;
        test_num = 0;
        write_count = 0;
        read_count = 0;
        expected_wp = 2'b00;
        expected_rp = 2'b00;
        expected_gb = 1'b0;

        // Initialize expected data array
        for (i = 0; i < 4; i++) begin
            expected_data[i] = {DW{1'b0}};
        end

        // Test 1: Reset state - FIFO should be empty, not full
        test_num = 1;
        reset_dut();
        check_full(1'b0, "After reset, FIFO should not be full");
        check_empty(1'b1, "After reset, FIFO should be empty");

        // Test 2: Write one word - FIFO should not be full
        test_num = 2;
        write_fifo(8'hAA);
        expected_data[0] = 8'hAA;
        write_count = 1;
        expected_wp = 2'b01;
        check_full(1'b0, "After 1 write, FIFO should not be full");
        check_empty(1'b0, "After 1 write, FIFO should not be empty");

        // Test 3: Write second word - FIFO should not be full
        test_num = 3;
        write_fifo(8'hBB);
        expected_data[1] = 8'hBB;
        write_count = 2;
        expected_wp = 2'b10;
        check_full(1'b0, "After 2 writes, FIFO should not be full");
        check_empty(1'b0, "After 2 writes, FIFO should not be empty");

        // Test 4: Write third word - FIFO should not be full
        test_num = 4;
        write_fifo(8'hCC);
        expected_data[2] = 8'hCC;
        write_count = 3;
        expected_wp = 2'b11;
        check_full(1'b0, "After 3 writes, FIFO should not be full");
        check_empty(1'b0, "After 3 writes, FIFO should not be empty");

        // Test 5: Write fourth word - FIFO should become full
        // This is the key test: fifo_is_full
        test_num = 5;
        write_fifo(8'hDD);
        expected_data[3] = 8'hDD;
        write_count = 4;
        expected_wp = 2'b00; // wraps around
        expected_gb = 1'b1;  // gray bit set when wp == rp after write
        check_full(1'b1, "After 4 writes, FIFO should be full (wp==rp, gb=1)");
        check_empty(1'b0, "After 4 writes, FIFO should not be empty");

        // Test 6: Verify full flag stays asserted while FIFO is full
        test_num = 6;
        check_full(1'b1, "Full flag should remain asserted while FIFO is full");
        check_empty(1'b0, "Empty flag should remain deasserted while FIFO is full");

        // Test 7: Attempt write when full - fifo_full_with_write_attempt
        // According to spec, write should be ignored when full
        test_num = 7;
        @(negedge clk);
        din = 8'hEE;
        we = 1'b1;
        re = 1'b0;
        @(posedge clk);
        we = 1'b0;
        @(negedge clk);
        // Full flag should remain asserted
        check_full(1'b1, "Full flag should remain asserted after write attempt when full");
        // Data should not be corrupted - read back to verify
        // First read should return first written data
        read_fifo();
        check_dout(8'hAA, "First read after full should return first written data");
        check_full(1'b0, "After read from full, FIFO should not be full");
        check_empty(1'b0, "After read from full, FIFO should not be empty");
        read_count = 1;
        expected_rp = 2'b01;
        expected_gb = 1'b0; // gray bit cleared on read

        // Test 8: Read remaining data and verify no corruption from write attempt
        test_num = 8;
        read_fifo();
        check_dout(8'hBB, "Second read should return second written data");
        read_count = 2;
        expected_rp = 2'b10;

        read_fifo();
        check_dout(8'hCC, "Third read should return third written data");
        read_count = 3;
        expected_rp = 2'b11;

        read_fifo();
        check_dout(8'hDD, "Fourth read should return fourth written data");
        read_count = 4;
        expected_rp = 2'b00;
        check_empty(1'b1, "After reading all data, FIFO should be empty");
        check_full(1'b0, "After reading all data, FIFO should not be full");

        // Test 9: Fill FIFO again and verify full flag behavior
        test_num = 9;
        clear_dut();
        write_count = 0;
        read_count = 0;
        expected_wp = 2'b00;
        expected_rp = 2'b00;
        expected_gb = 1'b0;
        check_full(1'b0, "After clear, FIFO should not be full");
        check_empty(1'b1, "After clear, FIFO should be empty");

        // Write 4 words
        write_fifo(8'h11);
        expected_data[0] = 8'h11;
        write_count = 1;
        expected_wp = 2'b01;
        check_full(1'b0, "After 1 write post-clear, FIFO should not be full");

        write_fifo(8'h22);
        expected_data[1] = 8'h22;
        write_count = 2;
        expected_wp = 2'b10;
        check_full(1'b0, "After 2 writes post-clear, FIFO should not be full");

        write_fifo(8'h33);
        expected_data[2] = 8'h33;
        write_count = 3;
        expected_wp = 2'b11;
        check_full(1'b0, "After 3 writes post-clear, FIFO should not be full");

        write_fifo(8'h44);
        expected_data[3] = 8'h44;
        write_count = 4;
        expected_wp = 2'b00;
        expected_gb = 1'b1;
        check_full(1'b1, "After 4 writes post-clear, FIFO should be full");

        // Test 10: Read one, write one - verify full flag toggles correctly
        test_num = 10;
        read_fifo();
        check_dout(8'h11, "Read should return 0x11");
        read_count = 1;
        expected_rp = 2'b01;
        expected_gb = 1'b0;
        check_full(1'b0, "After read from full, full should deassert");
        check_empty(1'b0, "After read from full, empty should remain deasserted");

        // Write one more - should become full again
        write_fifo(8'h55);
        expected_data[0] = 8'h55; // overwrites position 0
        write_count = 5;
        expected_wp = 2'b01;
        expected_gb = 1'b1; // wp (01) != rp (01)? Wait, let's recalculate.
        // After read: rp=01, wp=00, gb=0. Write: wp becomes 01. wp==rp, gb set.
        // Actually, after read: rp=01, wp=00, gb=0. Write to wp=00, wp becomes 01.
        // Now wp=01, rp=01, gb should be set to 1.
        expected_wp = 2'b01;
        expected_gb = 1'b1;
        check_full(1'b1, "After write when wp catches rp, FIFO should be full again");

        // Test 11: Multiple write attempts when full
        test_num = 11;
        for (i = 0; i < 3; i++) begin
            @(negedge clk);
            din = 8'hFF;
            we = 1'b1;
            re = 1'b0;
            @(posedge clk);
            we = 1'b0;
            @(negedge clk);
            check_full(1'b1, "Full flag should remain asserted during repeated write attempts");
        end

        // Verify data integrity after write attempts
        read_fifo();
        check_dout(8'h22, "After write attempts, first read should still be 0x22");
        read_fifo();
        check_dout(8'h33, "Second read should be 0x33");
        read_fifo();
        check_dout(8'h44, "Third read should be 0x44");
        read_fifo();
        check_dout(8'h55, "Fourth read should be 0x55");
        check_empty(1'b1, "After reading all, FIFO should be empty");

        // Test 12: Reset during full state
        test_num = 12;
        // Fill FIFO
        clear_dut();
        write_fifo(8'hA1);
        write_fifo(8'hA2);
        write_fifo(8'hA3);
        write_fifo(8'hA4);
        check_full(1'b1, "FIFO should be full before reset test");

        // Apply reset
        reset_dut();
        check_full(1'b0, "After reset, full should be deasserted");
        check_empty(1'b1, "After reset, empty should be asserted");

        // Test 13: Clear during full state
        test_num = 13;
        // Fill FIFO again
        write_fifo(8'hB1);
        write_fifo(8'hB2);
        write_fifo(8'hB3);
        write_fifo(8'hB4);
        check_full(1'b1, "FIFO should be full before clear test");

        // Apply clear
        clear_dut();
        check_full(1'b0, "After clear, full should be deasserted");
        check_empty(1'b1, "After clear, empty should be asserted");

        // Test 14: Verify full flag with interleaved reads and writes
        test_num = 14;
        clear_dut();
        write_fifo(8'hC1);
        write_fifo(8'hC2);
        read_fifo();
        check_dout(8'hC1, "Read should return 0xC1");
        write_fifo(8'hC3);
        write_fifo(8'hC4);
        // Now: wp=11, rp=01, gb=0. Write one more: wp=00, rp=01, gb=0. Not full.
        // Actually: after clear: wp=00, rp=00, gb=0.
        // write C1: wp=01, rp=00, gb=0
        // write C2: wp=10, rp=00, gb=0
        // read: rp=01, gb=0
        // write C3: wp=11, rp=01, gb=0
        // write C4: wp=00, rp=01, gb=0
        // Not full yet. Write one more: wp=01, rp=01, gb=1 -> full
        write_fifo(8'hC5);
        check_full(1'b1, "After interleaved operations, FIFO should be full when wp catches rp");

        // Read all and verify
        read_fifo();
        check_dout(8'hC2, "Read should return 0xC2");
        read_fifo();
        check_dout(8'hC3, "Read should return 0xC3");
        read_fifo();
        check_dout(8'hC4, "Read should return 0xC4");
        read_fifo();
        check_dout(8'hC5, "Read should return 0xC5");
        check_empty(1'b1, "FIFO should be empty after reading all");

        // Test 15: Edge case - write and read same cycle
        // According to spec, write and read can happen simultaneously
        // but we need to verify full flag behavior
        test_num = 15;
        clear_dut();
        // Fill FIFO to almost full
        write_fifo(8'hD1);
        write_fifo(8'hD2);
        write_fifo(8'hD3);
        // Now: wp=11, rp=00, gb=0
        // Simultaneous read and write: read from rp=00, write to wp=11
        @(negedge clk);
        din = 8'hD4;
        we = 1'b1;
        re = 1'b1;
        @(posedge clk);
        we = 1'b0;
        re = 1'b0;
        @(negedge clk);
        // After this: wp=00, rp=01, gb=0 (since read clears gb, write doesn't set it because wp!=rp)
        // Actually: write to wp=11, then wp becomes 00. read from rp=00, then rp becomes 01.
        // wp=00, rp=01, gb=0. Not full.
        check_full(1'b0, "After simultaneous read/write from almost full, should not be full");
        check_dout(8'hD1, "Read should return 0xD1");

        // Now write two more to fill
        write_fifo(8'hD5);
        // wp=01, rp=01, gb=0 -> not full
        write_fifo(8'hD6);
        // wp=10, rp=01, gb=0 -> not full
        write_fifo(8'hD7);
        // wp=11, rp=01, gb=0 -> not full
        write_fifo(8'hD8);
        // wp=00, rp=01, gb=0 -> not full
        // Actually, let's trace carefully:
        // After simultaneous op: wp=00, rp=01, gb=0
        // write D5 to wp=00: wp=01, rp=01, gb=1 (wp==rp after write) -> FULL
        check_full(1'b1, "After write that makes wp==rp, FIFO should be full");

        // Test 16: Verify full flag after reset and immediate fill
        test_num = 16;
        reset_dut();
        check_full(1'b0, "After reset, full should be 0");
        write_fifo(8'hE1);
        write_fifo(8'hE2);
        write_fifo(8'hE3);
        write_fifo(8'hE4);
        check_full(1'b1, "After filling post-reset, full should be 1");

        // All tests passed
        $display("ALL TESTS PASSED");
        $finish;
    end

endmodule
