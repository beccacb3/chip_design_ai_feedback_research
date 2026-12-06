module tb_REQ_READ_OPERATION;
    // DUT parameters and local constants
    localparam DW = 8;
    localparam FIFO_DEPTH = 4;

    // DUT interface signals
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

    // Expected state tracking
    logic [DW:1] expected_mem [0:FIFO_DEPTH-1];
    logic [1:0] expected_rp;
    logic [1:0] expected_wp;
    logic expected_gb;

    // Clock generation
    always #5 clk = ~clk;

    // Task to initialize DUT and expected state
    task automatic init_dut();
        clk = 0;
        rst = 1;
        clr = 0;
        din = '0;
        we = 0;
        re = 0;
        // Apply reset
        @(negedge clk);
        rst = 0;
        @(negedge clk);
        rst = 1;
        @(negedge clk);
        // Initialize expected state
        expected_rp = 2'b00;
        expected_wp = 2'b00;
        expected_gb = 1'b0;
        for (int i = 0; i < FIFO_DEPTH; i++) begin
            expected_mem[i] = '0;
        end
    endtask

    // Task to perform a write operation and update expected state
    task automatic write_fifo(input logic [DW:1] data);
        // Wait for a non-full condition if needed
        if (full) begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] Attempted write while FIFO full");
        end
        @(negedge clk);
        din = data;
        we = 1;
        re = 0;
        @(negedge clk);
        we = 0;
        // Wait one full posedge to ensure write is sampled and memory updated
        @(posedge clk);
        @(negedge clk);
        // Update expected state after write completes
        expected_mem[expected_wp] = data;
        expected_wp = expected_wp + 2'b01;
        // Update gray bit: if wp catches up to rp, set gb
        if (expected_wp == expected_rp) begin
            expected_gb = 1'b1;
        end
    endtask

    // Task to perform a read operation and check results
    task automatic read_and_check(input logic [DW:1] expected_data);
        if (empty) begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] Attempted read while FIFO empty");
        end
        // Drive re at negedge so DUT samples it at next posedge
        @(negedge clk);
        re = 1;
        we = 0;
        // Wait for posedge where DUT samples re=1 and updates dout
        @(posedge clk);
        // Allow combinational dout to settle, then sample at next negedge
        @(negedge clk);
        if (dout !== expected_data) begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] Read data mismatch. Expected: %h, Got: %h",
                   expected_data, dout);
        end
        re = 0;
        // Wait one more posedge for read pointer update to settle
        @(posedge clk);
        @(negedge clk);
        // Update expected state after read
        expected_rp = expected_rp + 2'b01;
        // If we read and gb was set, clear it (was full, now not full)
        if (expected_gb == 1'b1) begin
            expected_gb = 1'b0;
        end
    endtask

    // Task to check empty/full flags
    task automatic check_flags();
        logic expected_empty;
        logic expected_full;
        expected_empty = (expected_wp == expected_rp) && (expected_gb == 1'b0);
        expected_full  = (expected_wp == expected_rp) && (expected_gb == 1'b1);
        if (empty !== expected_empty) begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] Empty flag mismatch. Expected: %b, Got: %b",
                   expected_empty, empty);
        end
        if (full !== expected_full) begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] Full flag mismatch. Expected: %b, Got: %b",
                   expected_full, full);
        end
    endtask

    // Task to fill FIFO completely
    task automatic fill_fifo();
        for (int i = 0; i < FIFO_DEPTH; i++) begin
            write_fifo(i + 1); // Write distinct values 1,2,3,4
        end
    endtask

    // Main test sequence
    initial begin
        init_dut();

        // Verify initial empty state
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] FIFO not empty after reset");
        end
        if (full !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] FIFO full after reset");
        end

        // ------------------------------------------------------------
        // Scenario: read_when_not_empty
        // Write one value, read it back, verify pointer increment
        // ------------------------------------------------------------
        $display("Test: read_when_not_empty");
        write_fifo(8'hAA);
        check_flags();
        if (empty) begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] FIFO empty after write");
        end
        // Read back
        read_and_check(8'hAA);
        check_flags();
        if (!empty) begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] FIFO not empty after reading last element");
        end
        // Verify rp incremented
        if (expected_rp != 2'b01) begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] Read pointer not incremented after read. Expected: 1, Got: %d",
                   expected_rp);
        end

        // ------------------------------------------------------------
        // Scenario: read_from_first_slot
        // Fill FIFO, read first element (slot 0), verify data and pointer
        // ------------------------------------------------------------
        $display("Test: read_from_first_slot");
        init_dut();
        fill_fifo(); // Writes 1,2,3,4 to slots 0,1,2,3
        check_flags();
        if (!full) begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] FIFO not full after 4 writes");
        end
        // Read first element (slot 0, value 1)
        read_and_check(8'h01);
        check_flags();
        if (full) begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] FIFO still full after read from full state");
        end
        if (expected_rp != 2'b01) begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] Read pointer not 1 after reading first slot");
        end

        // ------------------------------------------------------------
        // Scenario: read_from_last_slot
        // Read remaining elements until last slot (slot 3), verify wrap-around
        // ------------------------------------------------------------
        $display("Test: read_from_last_slot");
        // Read second element (slot 1, value 2)
        read_and_check(8'h02);
        // Read third element (slot 2, value 3)
        read_and_check(8'h03);
        // Now read last element (slot 3, value 4)
        read_and_check(8'h04);
        check_flags();
        if (!empty) begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] FIFO not empty after reading all elements");
        end
        // Verify rp wrapped around to 0
        if (expected_rp != 2'b00) begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] Read pointer did not wrap to 0 after reading last slot. Got: %d",
                   expected_rp);
        end

        // ------------------------------------------------------------
        // Scenario: read_when_full
        // Fill FIFO, read while full, verify data and state transitions
        // ------------------------------------------------------------
        $display("Test: read_when_full");
        init_dut();
        fill_fifo(); // Writes 1,2,3,4
        check_flags();
        if (!full) begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] FIFO not full before read_when_full test");
        end
        // Read while full
        read_and_check(8'h01);
        check_flags();
        if (full) begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] FIFO still full after read from full state");
        end
        if (empty) begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] FIFO empty after single read from full state");
        end
        // Verify we can write again (not full)
        write_fifo(8'h55);
        check_flags();
        if (!full) begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] FIFO not full after write following read from full");
        end
        // Read all to verify data integrity
        read_and_check(8'h02);
        read_and_check(8'h03);
        read_and_check(8'h04);
        read_and_check(8'h55);
        check_flags();
        if (!empty) begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] FIFO not empty after reading all elements in read_when_full test");
        end

        // ------------------------------------------------------------
        // Additional corner case: read pointer wrap-around verification
        // Fill, read 4, write 1, read 1 to verify wrap-around
        // ------------------------------------------------------------
        $display("Test: read_pointer_wraparound");
        init_dut();
        // Write 4 values
        for (int i = 0; i < 4; i++) begin
            write_fifo(i + 10);
        end
        // Read 4 values (rp wraps to 0)
        for (int i = 0; i < 4; i++) begin
            read_and_check(i + 10);
        end
        // Write one more (should go to slot 0)
        write_fifo(8'hFF);
        // Read it back
        read_and_check(8'hFF);
        check_flags();
        if (!empty) begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] FIFO not empty after wrap-around test");
        end

        // ------------------------------------------------------------
        // Verify clear operation resets pointers
        // ------------------------------------------------------------
        $display("Test: clear_operation");
        init_dut();
        write_fifo(8'h11);
        write_fifo(8'h22);
        // Assert clear
        @(negedge clk);
        clr = 1;
        @(negedge clk);
        clr = 0;
        // Wait for clear to take effect
        @(posedge clk);
        @(negedge clk);
        // Update expected state after clear
        expected_rp = 2'b00;
        expected_wp = 2'b00;
        expected_gb = 1'b0;
        check_flags();
        if (!empty) begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] FIFO not empty after clear");
        end
        // Write and read to verify functionality after clear
        write_fifo(8'h33);
        read_and_check(8'h33);
        check_flags();
        if (!empty) begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] FIFO not empty after clear and single read");
        end

        $display("PASS: [REQ_READ_OPERATION]");
        $finish;
    end

endmodule
