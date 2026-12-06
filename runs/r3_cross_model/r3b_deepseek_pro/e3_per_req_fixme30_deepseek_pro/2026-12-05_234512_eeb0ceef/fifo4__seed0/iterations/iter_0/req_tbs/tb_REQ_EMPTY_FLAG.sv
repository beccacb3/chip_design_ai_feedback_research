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

    // Testbench control
    logic [DW:1] expected_data [0:3];
    logic [1:0]  expected_wp;
    logic [1:0]  expected_rp;
    logic        expected_gb;
    logic        expected_empty;
    logic        expected_full;
    int          write_count;
    int          read_count;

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
        // Initialize expected state after reset
        expected_wp    = 2'b00;
        expected_rp    = 2'b00;
        expected_gb    = 1'b0;
        expected_empty = 1'b1;
        expected_full  = 1'b0;
        write_count    = 0;
        read_count     = 0;
    endtask

    // Task to apply clear
    task automatic apply_clear();
        clr = 1'b1;
        @(posedge clk);
        clr = 1'b0;
        @(posedge clk);
        // Initialize expected state after clear
        expected_wp    = 2'b00;
        expected_rp    = 2'b00;
        expected_gb    = 1'b0;
        expected_empty = 1'b1;
        expected_full  = 1'b0;
        write_count    = 0;
        read_count     = 0;
    endtask

    // Task to perform a write operation
    task automatic do_write(input logic [DW:1] data);
        // Wait for clock edge, then apply write
        @(posedge clk);
        din = data;
        we  = 1'b1;
        re  = 1'b0;
        @(posedge clk);
        we  = 1'b0;
        // Update expected state
        expected_data[expected_wp] = data;
        expected_wp = expected_wp + 2'b01;
        write_count = write_count + 1;
        // Update gray bit and flags
        if (expected_wp == expected_rp) begin
            expected_gb = 1'b1;
        end
        expected_empty = 1'b0;
        if ((expected_wp == expected_rp) && (expected_gb == 1'b1)) begin
            expected_full = 1'b1;
        end else begin
            expected_full = 1'b0;
        end
    endtask

    // Task to perform a read operation
    task automatic do_read();
        // Wait for clock edge, then apply read
        @(posedge clk);
        re  = 1'b1;
        we  = 1'b0;
        @(posedge clk);
        re  = 1'b0;
        // Update expected state
        expected_rp = expected_rp + 2'b01;
        read_count  = read_count + 1;
        // Update gray bit and flags
        if (expected_wp == expected_rp) begin
            expected_gb = 1'b0;
        end
        if ((expected_wp == expected_rp) && (expected_gb == 1'b0)) begin
            expected_empty = 1'b1;
        end else begin
            expected_empty = 1'b0;
        end
        expected_full = 1'b0;
    endtask

    // Task to check empty flag
    task automatic check_empty();
        @(posedge clk);
        #1; // Small delay to allow outputs to settle
        if (empty !== expected_empty) begin
            $fatal(1, "FAIL: [REQ_EMPTY_FLAG] Empty flag mismatch. Expected %b, got %b at time %t",
                   expected_empty, empty, $time);
        end
    endtask

    // Task to check full flag
    task automatic check_full();
        @(posedge clk);
        #1;
        if (full !== expected_full) begin
            $fatal(1, "FAIL: [REQ_EMPTY_FLAG] Full flag mismatch. Expected %b, got %b at time %t",
                   expected_full, full, $time);
        end
    endtask

    // Task to check data output
    task automatic check_data();
        @(posedge clk);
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
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_EMPTY_FLAG] FIFO should be empty after reset");
        end

        // Write one element, then read it back to become empty
        $display("Test: fifo_is_empty - Write then read to empty");
        do_write(8'hAA);
        check_empty(); // Should not be empty
        if (empty !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_EMPTY_FLAG] FIFO should not be empty after write");
        end
        do_read();
        check_empty(); // Should be empty now
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_EMPTY_FLAG] FIFO should be empty after reading last element");
        end

        // Fill FIFO completely, then read all to empty
        $display("Test: fifo_is_empty - Fill then drain to empty");
        do_write(8'h11);
        do_write(8'h22);
        do_write(8'h33);
        do_write(8'h44);
        check_empty(); // Should not be empty
        if (empty !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_EMPTY_FLAG] FIFO should not be empty when full");
        end
        do_read();
        do_read();
        do_read();
        do_read();
        check_empty(); // Should be empty
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_EMPTY_FLAG] FIFO should be empty after draining all elements");
        end

        // ============================================
        // Scenario: fifo_empty_with_read_attempt
        // Verify behavior when reading from empty FIFO
        // ============================================
        $display("Test: fifo_empty_with_read_attempt - Read from empty FIFO");
        apply_reset();
        check_empty();
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_EMPTY_FLAG] FIFO should be empty after reset for read attempt test");
        end

        // Attempt read while empty
        @(posedge clk);
        re = 1'b1;
        we = 1'b0;
        @(posedge clk);
        re = 1'b0;
        // After read attempt, FIFO should still be empty
        // Expected state: wp=0, rp=0, gb=0 (unchanged because read should be ignored when empty)
        // According to spec, read is enabled only when not empty.
        // If read is attempted while empty, pointers should not change.
        expected_wp    = 2'b00;
        expected_rp    = 2'b00;
        expected_gb    = 1'b0;
        expected_empty = 1'b1;
        expected_full  = 1'b0;
        check_empty();
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_EMPTY_FLAG] FIFO should remain empty after read attempt on empty FIFO");
        end

        // Write one element, read it, then attempt extra read
        $display("Test: fifo_empty_with_read_attempt - Extra read after draining");
        do_write(8'h55);
        do_read();
        check_empty();
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_EMPTY_FLAG] FIFO should be empty after reading last element");
        end
        // Attempt extra read
        @(posedge clk);
        re = 1'b1;
        we = 1'b0;
        @(posedge clk);
        re = 1'b0;
        // Should remain empty
        expected_wp    = 2'b01;
        expected_rp    = 2'b01;
        expected_gb    = 1'b0;
        expected_empty = 1'b1;
        expected_full  = 1'b0;
        check_empty();
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_EMPTY_FLAG] FIFO should remain empty after extra read attempt");
        end

        // ============================================
        // Additional corner case: clear operation
        // ============================================
        $display("Test: Clear operation and empty flag");
        apply_reset();
        do_write(8'hAA);
        do_write(8'hBB);
        check_empty();
        if (empty !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_EMPTY_FLAG] FIFO should not be empty after writes");
        end
        apply_clear();
        check_empty();
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_EMPTY_FLAG] FIFO should be empty after clear");
        end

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
        // Now wp=0, rp=2, gb=1 (full was true, but after reads gb should be 0? Let's trace)
        // After 4 writes: wp=0, rp=0, gb=1, full=1, empty=0
        // After 1st read: wp=0, rp=1, gb=0, full=0, empty=0
        // After 2nd read: wp=0, rp=2, gb=0, full=0, empty=0
        check_empty();
        if (empty !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_EMPTY_FLAG] FIFO should not be empty after partial drain");
        end
        do_write(8'h05);
        do_write(8'h06);
        // Now wp=2, rp=2, gb=1, full=1, empty=0
        check_empty();
        if (empty !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_EMPTY_FLAG] FIFO should not be empty when full after wrap");
        end
        do_read();
        do_read();
        do_read();
        do_read();
        // After 4 reads: wp=2, rp=2, gb=0, full=0, empty=1
        check_empty();
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_EMPTY_FLAG] FIFO should be empty after draining wrapped data");
        end

        // ============================================
        // All tests passed
        // ============================================
        $display("PASS: [REQ_EMPTY_FLAG]");
        $finish;
    end

endmodule
