module tb_REQ_GRAY_BIT_MANAGEMENT;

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

    // Task to apply reset
    task automatic apply_reset();
        rst = 1'b0;
        clr = 1'b0;
        we  = 1'b0;
        re  = 1'b0;
        din = '0;
        @(posedge clk);
        rst = 1'b1;
        @(posedge clk);
    endtask

    // Task to apply clear
    task automatic apply_clear();
        clr = 1'b1;
        @(posedge clk);
        clr = 1'b0;
        @(posedge clk);
    endtask

    // Task to write a single data word
    task automatic write_word(input [DW:1] data);
        we  = 1'b1;
        din = data;
        @(posedge clk);
        we  = 1'b0;
        din = '0;
    endtask

    // Task to read a single data word
    task automatic read_word();
        re = 1'b1;
        @(posedge clk);
        re = 1'b0;
    endtask

    // Task to check full and empty flags
    task automatic check_flags(input logic exp_full, input logic exp_empty, input string context);
        if (full !== exp_full) begin
            $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] %s: full flag mismatch. Expected %b, got %b", context, exp_full, full);
        end
        if (empty !== exp_empty) begin
            $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] %s: empty flag mismatch. Expected %b, got %b", context, exp_empty, empty);
        end
    endtask

    // Task to check that gray bit is cleared (FIFO empty, not full)
    // We cannot directly observe gb, but we can infer it from full/empty when wp==rp.
    // When wp==rp and gb==0 -> empty=1, full=0.
    // When wp==rp and gb==1 -> empty=0, full=1.
    // So checking empty=1 and full=0 after operations that should clear gb is sufficient.
    task automatic check_gray_bit_cleared(input string context);
        // After operations that clear gb, FIFO should be empty (wp==rp, gb==0)
        check_flags(1'b0, 1'b1, context);
    endtask

    // Main test sequence
    initial begin
        // Initialize
        clk = 1'b0;
        rst = 1'b0;
        clr = 1'b0;
        we  = 1'b0;
        re  = 1'b0;
        din = '0;

        // Apply reset first
        apply_reset();

        // ============================================
        // Test 1: gray_bit_cleared_on_reset
        // ============================================
        $display("Test 1: gray_bit_cleared_on_reset");

        // After reset, FIFO should be empty (wp==rp, gb==0)
        check_gray_bit_cleared("After reset");

        // Write one word, then read it back to make FIFO empty again
        write_word(8'hA5);
        read_word();
        // Now FIFO should be empty again, gb should be 0
        check_gray_bit_cleared("After write+read to empty");

        // Write until full, then reset
        write_word(8'h01);
        write_word(8'h02);
        write_word(8'h03);
        write_word(8'h04);
        // FIFO should be full now (wp==rp, gb==1)
        check_flags(1'b1, 1'b0, "After filling FIFO");

        // Apply reset
        apply_reset();
        // After reset, gb should be cleared -> empty
        check_gray_bit_cleared("After reset from full state");

        $display("Test 1 PASSED");

        // ============================================
        // Test 2: gray_bit_cleared_on_clear
        // ============================================
        $display("Test 2: gray_bit_cleared_on_clear");

        // Start from reset state
        apply_reset();
        check_gray_bit_cleared("After reset before clear test");

        // Write until full
        write_word(8'h11);
        write_word(8'h22);
        write_word(8'h33);
        write_word(8'h44);
        check_flags(1'b1, 1'b0, "After filling FIFO for clear test");

        // Apply clear
        apply_clear();
        // After clear, gb should be cleared -> empty
        check_gray_bit_cleared("After clear from full state");

        // Write one word, then clear
        write_word(8'h55);
        // FIFO not empty, not full
        check_flags(1'b0, 1'b0, "After one write before clear");
        apply_clear();
        check_gray_bit_cleared("After clear from partially filled state");

        // Write until full, read one, then clear
        write_word(8'hAA);
        write_word(8'hBB);
        write_word(8'hCC);
        write_word(8'hDD);
        check_flags(1'b1, 1'b0, "After filling FIFO again");
        read_word();
        // Now not full, not empty
        check_flags(1'b0, 1'b0, "After one read from full");
        apply_clear();
        check_gray_bit_cleared("After clear from partially full (after read)");

        $display("Test 2 PASSED");

        // ============================================
        // Test 3: gray_bit_cleared_on_read
        // ============================================
        $display("Test 3: gray_bit_cleared_on_read");

        // Scenario: Write one word, read it -> FIFO becomes empty, gb should be 0
        apply_reset();
        check_gray_bit_cleared("After reset for read test");

        write_word(8'h5A);
        // FIFO not empty, not full
        check_flags(1'b0, 1'b0, "After one write");
        read_word();
        // FIFO should be empty, gb cleared
        check_gray_bit_cleared("After reading the only word");

        // Scenario: Write 4 words (full), then read all 4 -> empty, gb should be 0
        write_word(8'h01);
        write_word(8'h02);
        write_word(8'h03);
        write_word(8'h04);
        check_flags(1'b1, 1'b0, "After filling FIFO for read-all test");

        read_word();
        read_word();
        read_word();
        read_word();
        // After reading all, FIFO should be empty, gb cleared
        check_gray_bit_cleared("After reading all 4 words from full");

        // Scenario: Write 4 words (full), read 2, write 2 (full again), read 4 -> empty
        write_word(8'h11);
        write_word(8'h22);
        write_word(8'h33);
        write_word(8'h44);
        check_flags(1'b1, 1'b0, "After filling FIFO for wrap test");

        read_word(); // read 11
        read_word(); // read 22
        // Now 2 slots free
        check_flags(1'b0, 1'b0, "After reading 2 from full");

        write_word(8'h55); // write 55
        write_word(8'h66); // write 66
        // Now full again (wp==rp, gb==1)
        check_flags(1'b1, 1'b0, "After writing 2 to fill again");

        // Read all 4
        read_word(); // read 33
        read_word(); // read 44
        read_word(); // read 55
        read_word(); // read 66
        // Should be empty, gb cleared
        check_gray_bit_cleared("After reading all 4 after wrap-around fill");

        // Scenario: Write 3, read 3 -> empty, gb cleared
        write_word(8'hA1);
        write_word(8'hA2);
        write_word(8'hA3);
        check_flags(1'b0, 1'b0, "After writing 3");
        read_word();
        read_word();
        read_word();
        check_gray_bit_cleared("After reading 3 to empty");

        // Scenario: Write 4 (full), read 1, write 1 (full again), read 1 -> not empty, not full
        // This tests that gb is set/cleared correctly during wrap-around
        write_word(8'hB1);
        write_word(8'hB2);
        write_word(8'hB3);
        write_word(8'hB4);
        check_flags(1'b1, 1'b0, "Full after writing B1-B4");

        read_word(); // read B1
        check_flags(1'b0, 1'b0, "Not full after reading 1 from full");

        write_word(8'hB5); // write B5, should be full again
        check_flags(1'b1, 1'b0, "Full after writing B5");

        read_word(); // read B2
        check_flags(1'b0, 1'b0, "Not full after reading 1 from full again");

        // Read remaining 3 to empty
        read_word(); // B3
        read_word(); // B4
        read_word(); // B5
        check_gray_bit_cleared("Empty after reading all remaining");

        $display("Test 3 PASSED");

        // ============================================
        // All tests passed
        // ============================================
        $display("ALL TESTS PASSED");
        $display("PASS: [REQ_GRAY_BIT_MANAGEMENT]");
        $finish;
    end

endmodule
