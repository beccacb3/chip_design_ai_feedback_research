module tb_REQ_EMPTY_FLAG;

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

    // Testbench expected state
    logic [DW:1] expected_data [0:3];
    logic [1:0]  expected_wp;
    logic [1:0]  expected_rp;
    logic        expected_gb;
    logic        expected_empty;
    logic        expected_full;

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

    // Clock generation
    always #5 clk = ~clk;

    // Task to apply reset with proper timing
    task automatic apply_reset();
        // Drive reset low (active) for multiple cycles
        rst = 1'b0;
        clr = 1'b0;
        we  = 1'b0;
        re  = 1'b0;
        din = '0;
        repeat(3) @(posedge clk);
        // Deassert reset away from clock edge
        @(negedge clk);
        rst = 1'b1;
        @(posedge clk);
        // Initialize expected state after reset
        expected_wp    = 2'b00;
        expected_rp    = 2'b00;
        expected_gb    = 1'b0;
        expected_empty = 1'b1;
        expected_full  = 1'b0;
    endtask

    // Task to apply clear
    task automatic apply_clear();
        @(negedge clk);
        clr = 1'b1;
        @(posedge clk);
        @(negedge clk);
        clr = 1'b0;
        @(posedge clk);
        // Initialize expected state after clear
        expected_wp    = 2'b00;
        expected_rp    = 2'b00;
        expected_gb    = 1'b0;
        expected_empty = 1'b1;
        expected_full  = 1'b0;
    endtask

    // Task to perform a write operation (only when not full)
    task automatic do_write(input logic [DW:1] data);
        // Drive write enable on negedge to avoid races
        @(negedge clk);
        din = data;
        we  = 1'b1;
        re  = 1'b0;
        @(posedge clk);  // DUT samples we=1 here
        // Deassert we on negedge
        @(negedge clk);
        we  = 1'b0;
        // Update expected state after the clock edge where DUT updated
        // DUT updates wp and gb on the posedge where we=1 and not full
        if (expected_full == 1'b0) begin
            expected_data[expected_wp] = data;
            expected_wp = expected_wp + 2'b01;
            // Update gray bit: set when wp catches up to rp
            if (expected_wp == expected_rp) begin
                expected_gb = 1'b1;
            end
            expected_empty = 1'b0;
            if ((expected_wp == expected_rp) && (expected_gb == 1'b1)) begin
                expected_full = 1'b1;
            end else begin
                expected_full = 1'b0;
            end
        end
        @(posedge clk);
    endtask

    // Task to perform a read operation (only when not empty)
    task automatic do_read();
        // Drive read enable on negedge to avoid races
        @(negedge clk);
        re  = 1'b1;
        we  = 1'b0;
        @(posedge clk);  // DUT samples re=1 here
        // Deassert re on negedge
        @(negedge clk);
        re  = 1'b0;
        // Update expected state after the clock edge where DUT updated
        // DUT updates rp and gb on the posedge where re=1 and not empty
        if (expected_empty == 1'b0) begin
            expected_rp = expected_rp + 2'b01;
            // Update gray bit: clear when rp catches up to wp
            if (expected_wp == expected_rp) begin
                expected_gb = 1'b0;
            end
            if ((expected_wp == expected_rp) && (expected_gb == 1'b0)) begin
                expected_empty = 1'b1;
            end else begin
                expected_empty = 1'b0;
            end
            expected_full = 1'b0;
        end
        @(posedge clk);
    endtask

    // Task to check empty flag
    task automatic check_empty();
        #1; // Allow combinational outputs to settle
        if (empty !== expected_empty) begin
            $fatal(1, "FAIL: [REQ_EMPTY_FLAG] Empty flag mismatch. Expected %b, got %b at time %t",
                   expected_empty, empty, $time);
        end
    endtask

    // Task to check full flag
    task automatic check_full();
        #1;
        if (full !== expected_full) begin
            $fatal(1, "FAIL: [REQ_EMPTY_FLAG] Full flag mismatch. Expected %b, got %b at time %t",
                   expected_full, full, $time);
        end
    endtask

    // Task to check data output
    task automatic check_data();
        #1;
        if (!expected_empty) begin
            if (dout !== expected_data[expected_rp]) begin
                $fatal(1, "FAIL: [REQ_EMPTY_FLAG] Data output mismatch. Expected %h, got %h at time %t",
                       expected_data[expected_rp], dout, $time);
            end
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize all signals at time 0
        clk = 1'b0;
        rst = 1'b0;
        clr = 1'b0;
        we  = 1'b0;
        re  = 1'b0;
        din = '0;

        // Apply reset
        apply_reset();

        // ============================================
        // Scenario: fifo_is_empty
        // Verify empty flag after reset
        // ============================================
        $display("Test: fifo_is_empty - Check empty after reset");
        check_empty();

        // Write one element, then read it back to become empty
        $display("Test: fifo_is_empty - Write then read to empty");
        do_write(8'hAA);
        check_empty(); // Should not be empty
        do_read();
        check_empty(); // Should be empty now

        // Fill FIFO completely, then read all to empty
        $display("Test: fifo_is_empty - Fill then drain to empty");
        do_write(8'h11);
        do_write(8'h22);
        do_write(8'h33);
        do_write(8'h44);
        check_empty(); // Should not be empty (full)
        do_read();
        do_read();
        do_read();
        do_read();
        check_empty(); // Should be empty

        // ============================================
        // Scenario: fifo_empty_with_read_attempt
        // Verify behavior when reading from empty FIFO
        // ============================================
        $display("Test: fifo_empty_with_read_attempt - Read from empty FIFO");
        apply_reset();
        check_empty();

        // Attempt read while empty
        @(negedge clk);
        re = 1'b1;
        we = 1'b0;
        @(posedge clk);
        @(negedge clk);
        re = 1'b0;
        @(posedge clk);
        // After read attempt on empty FIFO, state should remain unchanged
        // DUT ignores re when empty, so pointers and flags stay the same
        expected_wp    = 2'b00;
        expected_rp    = 2'b00;
        expected_gb    = 1'b0;
        expected_empty = 1'b1;
        expected_full  = 1'b0;
        check_empty();

        // Write one element, read it, then attempt extra read
        $display("Test: fifo_empty_with_read_attempt - Extra read after draining");
        do_write(8'h55);
        do_read();
        check_empty();
        // Attempt extra read on empty FIFO
        @(negedge clk);
        re = 1'b1;
        we = 1'b0;
        @(posedge clk);
        @(negedge clk);
        re = 1'b0;
        @(posedge clk);
        // Should remain empty - DUT ignores re when empty
        expected_wp    = 2'b01;
        expected_rp    = 2'b01;
        expected_gb    = 1'b0;
        expected_empty = 1'b1;
        expected_full  = 1'b0;
        check_empty();

        // ============================================
        // Additional corner case: clear operation
        // ============================================
        $display("Test: Clear operation and empty flag");
        apply_reset();
        do_write(8'hAA);
        do_write(8'hBB);
        check_empty(); // Not empty
        apply_clear();
        check_empty(); // Empty after clear

        // ============================================
        // Additional corner case: wrap-around empty
        // ============================================
        $display("Test: Wrap-around empty condition");
        apply_reset();
        // Write 4, read 2, write 2, read 4 to test wrap-around
        do_write(8'h01);
        do_write(8'h02);
        do_write(8'h03);
        do_write(8'h04);
        do_read();
        do_read();
        // After 4 writes: wp=0, rp=0, gb=1, full=1, empty=0
        // After 1st read: wp=0, rp=1, gb=0, full=0, empty=0
        // After 2nd read: wp=0, rp=2, gb=0, full=0, empty=0
        check_empty(); // Not empty
        do_write(8'h05);
        do_write(8'h06);
        // Now wp=2, rp=2, gb=1, full=1, empty=0
        check_empty(); // Not empty (full)
        do_read();
        do_read();
        do_read();
        do_read();
        // After 4 reads: wp=2, rp=2, gb=0, full=0, empty=1
        check_empty(); // Empty

        // ============================================
        // All tests passed
        // ============================================
        $display("PASS: [REQ_EMPTY_FLAG]");
        $finish;
    end

endmodule
