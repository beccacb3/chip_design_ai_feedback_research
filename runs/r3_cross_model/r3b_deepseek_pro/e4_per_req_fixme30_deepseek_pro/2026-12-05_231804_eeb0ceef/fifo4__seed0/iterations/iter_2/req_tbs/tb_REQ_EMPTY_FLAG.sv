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
    int          fifo_count; // number of valid entries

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
        @(posedge clk);
        rst = 1'b1;
        @(posedge clk);
        // Initialize expected state after reset
        expected_wp    = 2'b00;
        expected_rp    = 2'b00;
        expected_gb    = 1'b0;
        expected_empty = 1'b1;
        expected_full  = 1'b0;
        fifo_count     = 0;
    endtask

    // Task to apply clear
    task automatic apply_clear();
        @(posedge clk);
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
        fifo_count     = 0;
    endtask

    // Task to perform a write operation
    // Returns after the write has been sampled by the DUT and outputs are stable
    task automatic do_write(input logic [DW:1] data);
        @(posedge clk);
        we  = 1'b1;
        re  = 1'b0;
        din = data;
        @(posedge clk);
        we  = 1'b0;
        // Update expected state immediately (models what DUT will do on this edge)
        expected_data[expected_wp] = data;
        expected_wp = expected_wp + 2'b01;
        if (expected_wp == expected_rp)
            expected_gb = 1'b1;
        fifo_count = fifo_count + 1;
        expected_empty = 1'b0;
        expected_full  = (fifo_count == 4) ? 1'b1 : 1'b0;
        // Wait one more cycle for DUT outputs to settle after the write edge
        @(posedge clk);
    endtask

    // Task to perform a read operation
    // Returns after the read has been sampled by the DUT and outputs are stable
    task automatic do_read();
        @(posedge clk);
        re  = 1'b1;
        we  = 1'b0;
        @(posedge clk);
        re  = 1'b0;
        // Update expected state immediately (models what DUT will do on this edge)
        expected_rp = expected_rp + 2'b01;
        if (expected_gb == 1'b1)
            expected_gb = 1'b0;
        fifo_count = fifo_count - 1;
        expected_full  = 1'b0;
        expected_empty = (fifo_count == 0) ? 1'b1 : 1'b0;
        // Wait one more cycle for DUT outputs to settle after the read edge
        @(posedge clk);
    endtask

    // Task to check empty flag
    task automatic check_empty();
        if (empty !== expected_empty) begin
            $fatal(1, "FAIL: [REQ_EMPTY_FLAG] Empty flag mismatch. Expected %b, got %b at time %t",
                   expected_empty, empty, $time);
        end
    endtask

    // Task to check full flag
    task automatic check_full();
        if (full !== expected_full) begin
            $fatal(1, "FAIL: [REQ_EMPTY_FLAG] Full flag mismatch. Expected %b, got %b at time %t",
                   expected_full, full, $time);
        end
    endtask

    // Task to check dout after read
    task automatic check_dout(input logic [DW:1] expected_val);
        if (dout !== expected_val) begin
            $fatal(1, "FAIL: [REQ_EMPTY_FLAG] Data output mismatch. Expected %h, got %h at time %t",
                   expected_val, dout, $time);
        end
    endtask

    // Main test sequence
    initial begin
        clk = 1'b0;
        // Apply reset first
        apply_reset();
        check_empty();

        // ------------------------------------------------------------
        // Scenario 1: fifo_is_empty
        // Verify that after reset, the FIFO is empty.
        // Also verify that after writing and reading back all entries,
        // the FIFO becomes empty again.
        // ------------------------------------------------------------
        $display("Running scenario: fifo_is_empty");

        // Check empty after reset (already done)
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_EMPTY_FLAG] FIFO not empty after reset.");
        end

        // Write one entry, then read it back. FIFO should become empty.
        do_write(8'hA5);
        check_empty(); // should be 0 (not empty)
        do_read();
        check_dout(8'hA5);
        check_empty(); // should be 1 (empty)
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_EMPTY_FLAG] FIFO not empty after writing and reading one entry.");
        end

        // Write four entries, then read all four. FIFO should become empty.
        for (int i = 0; i < 4; i++) begin
            do_write(8'h10 + i);
        end
        check_empty(); // should be 0 (not empty)
        for (int i = 0; i < 4; i++) begin
            do_read();
            check_dout(8'h10 + i);
        end
        check_empty(); // should be 1 (empty)
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_EMPTY_FLAG] FIFO not empty after writing and reading four entries.");
        end

        // Verify that after clear, FIFO is empty
        do_write(8'hFF);
        apply_clear();
        check_empty();
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_EMPTY_FLAG] FIFO not empty after clear.");
        end

        // ------------------------------------------------------------
        // Scenario 2: fifo_empty_with_read_attempt
        // Verify that reading from an empty FIFO does not corrupt the
        // empty flag or the internal state, and that the empty flag
        // remains asserted.
        // ------------------------------------------------------------
        $display("Running scenario: fifo_empty_with_read_attempt");

        // Ensure FIFO is empty
        apply_reset();
        check_empty();

        // Attempt a read while empty
        @(posedge clk);
        re = 1'b1;
        we = 1'b0;
        @(posedge clk);
        re = 1'b0;
        @(posedge clk);
        // According to spec, read when empty should be ignored.
        // Expected state should remain unchanged (empty).
        check_empty();
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_EMPTY_FLAG] Empty flag deasserted after read attempt on empty FIFO.");
        end

        // Write one entry, read it, then attempt another read.
        do_write(8'h3C);
        do_read();
        check_dout(8'h3C);
        check_empty(); // should be 1

        // Attempt read on empty FIFO again
        @(posedge clk);
        re = 1'b1;
        we = 1'b0;
        @(posedge clk);
        re = 1'b0;
        @(posedge clk);
        check_empty();
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_EMPTY_FLAG] Empty flag deasserted after second read attempt on empty FIFO.");
        end

        // Verify that after the invalid read, a subsequent write/read cycle works correctly
        do_write(8'h5A);
        check_empty(); // should be 0
        do_read();
        check_dout(8'h5A);
        check_empty(); // should be 1
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_EMPTY_FLAG] FIFO not empty after recovery from invalid read.");
        end

        // ------------------------------------------------------------
        // Additional corner: Verify empty flag behavior when gray bit is cleared on read
        // Write until full, then read until empty, checking empty at each step.
        // ------------------------------------------------------------
        $display("Running additional corner: full to empty transition");

        apply_reset();
        // Write 4 entries
        for (int i = 0; i < 4; i++) begin
            do_write(8'hA0 + i);
        end
        check_full();
        check_empty(); // should be 0

        // Read 4 entries, checking empty flag after each read
        for (int i = 0; i < 4; i++) begin
            do_read();
            check_dout(8'hA0 + i);
            if (i < 3) begin
                if (empty !== 1'b0) begin
                    $fatal(1, "FAIL: [REQ_EMPTY_FLAG] Empty flag asserted prematurely during readout.");
                end
            end else begin
                if (empty !== 1'b1) begin
                    $fatal(1, "FAIL: [REQ_EMPTY_FLAG] Empty flag not asserted after reading last entry.");
                end
            end
        end

        // All checks passed
        $display("PASS: [REQ_EMPTY_FLAG]");
        $finish;
    end

endmodule
