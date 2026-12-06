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

    // DUT instantiation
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

    // Clock generation: 10 time units period
    always #5 clk = ~clk;

    // Task to apply reset (active-low)
    // Holds rst low for 2 full clock cycles, then deasserts away from posedge
    task automatic apply_reset();
        rst = 1'b0;
        clr = 1'b0;
        we  = 1'b0;
        re  = 1'b0;
        din = '0;
        repeat (2) @(posedge clk);
        // Deassert reset on negedge to avoid race with DUT sampling
        @(negedge clk);
        rst = 1'b1;
        @(posedge clk);
    endtask

    // Task to apply clear
    task automatic apply_clear();
        @(negedge clk);
        clr = 1'b1;
        @(posedge clk);
        @(negedge clk);
        clr = 1'b0;
        @(posedge clk);
    endtask

    // Task to write a single data word
    task automatic write_word(input logic [DW:1] data);
        @(negedge clk);
        we  = 1'b1;
        re  = 1'b0;
        din = data;
        @(posedge clk);
        @(negedge clk);
        we  = 1'b0;
        din = '0;
        @(posedge clk);
    endtask

    // Task to read a single data word
    task automatic read_word();
        @(negedge clk);
        we  = 1'b0;
        re  = 1'b1;
        @(posedge clk);
        @(negedge clk);
        re  = 1'b0;
        @(posedge clk);
    endtask

    // Task to perform a simultaneous write and read
    task automatic write_and_read(input logic [DW:1] data);
        @(negedge clk);
        we  = 1'b1;
        re  = 1'b1;
        din = data;
        @(posedge clk);
        @(negedge clk);
        we  = 1'b0;
        re  = 1'b0;
        din = '0;
        @(posedge clk);
    endtask

    // Helper function to check full/empty flags
    function automatic void check_flags(input logic exp_full, input logic exp_empty);
        if (full !== exp_full) begin
            $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] full flag mismatch. Expected %b, got %b", exp_full, full);
        end
        if (empty !== exp_empty) begin
            $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] empty flag mismatch. Expected %b, got %b", exp_empty, empty);
        end
    endfunction

    // Main test sequence
    initial begin
        // Initialize all inputs: start with reset asserted (active-low)
        clk = 1'b0;
        rst = 1'b0;  // Assert reset immediately
        clr = 1'b0;
        we  = 1'b0;
        re  = 1'b0;
        din = '0;

        // Hold reset asserted for a few cycles, then release
        repeat (3) @(posedge clk);
        @(negedge clk);
        rst = 1'b1;
        @(posedge clk);

        // After reset, FIFO should be empty
        check_flags(1'b0, 1'b1);

        // ============================================================
        // Scenario: gray_bit_cleared_on_reset
        // ============================================================
        // Fill FIFO completely to set gray bit (full condition)
        write_word(8'hA1);
        write_word(8'hA2);
        write_word(8'hA3);
        write_word(8'hA4);
        // Now FIFO should be full
        check_flags(1'b1, 1'b0);

        // Apply reset
        apply_reset();
        // After reset, FIFO should be empty (gray bit cleared)
        check_flags(1'b0, 1'b1);

        // ============================================================
        // Scenario: gray_bit_cleared_on_clear
        // ============================================================
        // Fill FIFO completely again
        write_word(8'hB1);
        write_word(8'hB2);
        write_word(8'hB3);
        write_word(8'hB4);
        // Now FIFO should be full
        check_flags(1'b1, 1'b0);

        // Apply clear
        apply_clear();
        // After clear, FIFO should be empty (gray bit cleared)
        check_flags(1'b0, 1'b1);

        // ============================================================
        // Scenario: gray_bit_cleared_on_read
        // ============================================================
        // Fill FIFO completely to set gray bit
        write_word(8'hC1);
        write_word(8'hC2);
        write_word(8'hC3);
        write_word(8'hC4);
        // Now FIFO should be full
        check_flags(1'b1, 1'b0);

        // Read one word: this should clear the gray bit
        // (wp != rp after read, so not full, not empty)
        read_word();
        check_flags(1'b0, 1'b0);

        // Read remaining three words to empty the FIFO
        read_word();
        read_word();
        read_word();
        // Now FIFO should be empty (gray bit should be 0)
        check_flags(1'b0, 1'b1);

        // ============================================================
        // Additional check: gray bit behavior during wrap-around
        // ============================================================
        // Write 4 words, read 2, write 2 more to test wrap-around
        // and verify gray bit is set correctly on full condition
        write_word(8'hD1);
        write_word(8'hD2);
        write_word(8'hD3);
        write_word(8'hD4);
        check_flags(1'b1, 1'b0); // full

        read_word();
        read_word();
        check_flags(1'b0, 1'b0); // not full, not empty

        write_word(8'hD5);
        write_word(8'hD6);
        // Should be full again (gray bit set)
        check_flags(1'b1, 1'b0);

        // Read all to empty
        read_word();
        read_word();
        read_word();
        read_word();
        check_flags(1'b0, 1'b1); // empty

        // ============================================================
        // Additional check: simultaneous write/read when full
        // ============================================================
        // Fill FIFO
        write_word(8'hE1);
        write_word(8'hE2);
        write_word(8'hE3);
        write_word(8'hE4);
        check_flags(1'b1, 1'b0); // full

        // Simultaneous write and read when full:
        // After this operation, FIFO should still be full
        // (one out, one in, pointers advance but stay equal, gray bit remains set)
        write_and_read(8'hE5);
        check_flags(1'b1, 1'b0); // still full

        // Read all to empty
        read_word();
        read_word();
        read_word();
        read_word();
        check_flags(1'b0, 1'b1); // empty

        // ============================================================
        // Additional check: simultaneous write/read when empty
        // ============================================================
        // FIFO is empty now
        // Simultaneous write and read when empty:
        // After this operation, FIFO should still be empty
        // (one in, one out, pointers advance but stay equal, gray bit remains 0)
        write_and_read(8'hF1);
        check_flags(1'b0, 1'b1); // still empty

        // All checks passed
        $display("PASS: [REQ_GRAY_BIT_MANAGEMENT]");
        $finish;
    end

endmodule
