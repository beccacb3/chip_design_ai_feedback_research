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

    // Test data
    logic [DW:1] test_data [0:7];
    integer i;

    // Initialize test data
    initial begin
        test_data[0] = 8'hA1;
        test_data[1] = 8'hB2;
        test_data[2] = 8'hC3;
        test_data[3] = 8'hD4;
        test_data[4] = 8'hE5;
        test_data[5] = 8'hF6;
        test_data[6] = 8'h07;
        test_data[7] = 8'h18;
    end

    // Task to apply reset
    task automatic apply_reset();
        @(negedge clk);
        rst = 0;
        @(negedge clk);
        rst = 1;
        @(posedge clk);
    endtask

    // Task to apply clear
    task automatic apply_clear();
        @(negedge clk);
        clr = 1;
        @(negedge clk);
        clr = 0;
        @(posedge clk);
    endtask

    // Task to write one element
    task automatic write_fifo(input logic [DW:1] data);
        @(negedge clk);
        din = data;
        we = 1;
        re = 0;
        @(negedge clk);
        we = 0;
        @(posedge clk);
    endtask

    // Task to read one element
    task automatic read_fifo();
        @(negedge clk);
        re = 1;
        we = 0;
        @(negedge clk);
        re = 0;
        @(posedge clk);
    endtask

    // Task to perform simultaneous read and write
    task automatic read_write_fifo(input logic [DW:1] data);
        @(negedge clk);
        din = data;
        we = 1;
        re = 1;
        @(negedge clk);
        we = 0;
        re = 0;
        @(posedge clk);
    endtask

    // Main test sequence
    initial begin
        // Initialize all inputs
        clk = 0;
        rst = 1;
        clr = 0;
        din = 0;
        we = 0;
        re = 0;

        // Apply reset and wait for first posedge
        @(negedge clk);
        rst = 0;
        @(negedge clk);
        rst = 1;
        @(posedge clk);

        // Verify initial state: FIFO should be empty, not full
        if (full !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_FULL_FLAG] After reset, full flag should be 0, got %b", full);
        end
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_FULL_FLAG] After reset, empty flag should be 1, got %b", empty);
        end

        // Test scenario: fifo_is_full
        // Fill the FIFO with 4 writes and verify full flag asserts
        $display("Test: fifo_is_full - Fill FIFO and verify full flag");
        for (i = 0; i < 4; i++) begin
            write_fifo(test_data[i]);
            // After each write, check flags
            if (i < 3) begin
                // Not yet full
                if (full !== 1'b0) begin
                    $fatal(1, "FAIL: [REQ_FULL_FLAG] After %0d writes, full should be 0, got %b", i+1, full);
                end
                if (empty !== 1'b0) begin
                    $fatal(1, "FAIL: [REQ_FULL_FLAG] After %0d writes, empty should be 0, got %b", i+1, empty);
                end
            end else begin
                // After 4th write, FIFO should be full
                if (full !== 1'b1) begin
                    $fatal(1, "FAIL: [REQ_FULL_FLAG] After 4 writes, full should be 1, got %b", full);
                end
                if (empty !== 1'b0) begin
                    $fatal(1, "FAIL: [REQ_FULL_FLAG] After 4 writes, empty should be 0, got %b", empty);
                end
            end
        end

        // Verify full stays asserted while FIFO is full
        @(posedge clk);
        if (full !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_FULL_FLAG] Full flag should remain 1 when FIFO is full, got %b", full);
        end

        // Test scenario: fifo_full_with_write_attempt
        // Attempt to write when FIFO is full, verify full remains asserted
        // and data is not corrupted
        $display("Test: fifo_full_with_write_attempt - Write to full FIFO");
        @(negedge clk);
        din = test_data[4];
        we = 1;
        re = 0;
        @(negedge clk);
        we = 0;
        @(posedge clk);

        // Full should still be asserted after the write attempt
        if (full !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_FULL_FLAG] After write attempt to full FIFO, full should remain 1, got %b", full);
        end

        // Read one element to make space, then verify data integrity
        read_fifo();

        // Check that the first written data is read correctly
        if (dout !== test_data[0]) begin
            $fatal(1, "FAIL: [REQ_FULL_FLAG] First read data mismatch: expected %h, got %h", test_data[0], dout);
        end

        // After one read, FIFO should not be full
        if (full !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_FULL_FLAG] After reading from full FIFO, full should be 0, got %b", full);
        end

        // Read remaining elements to verify no data corruption from the write attempt
        for (i = 1; i < 4; i++) begin
            read_fifo();
            if (dout !== test_data[i]) begin
                $fatal(1, "FAIL: [REQ_FULL_FLAG] Data corruption after full write attempt: expected %h, got %h at index %0d", test_data[i], dout, i);
            end
        end

        // FIFO should now be empty
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_FULL_FLAG] After reading all elements, empty should be 1, got %b", empty);
        end

        // Additional corner case: Fill, read one, write one, verify full again
        $display("Test: Fill, read one, write one, verify full again");
        // Fill FIFO
        for (i = 0; i < 4; i++) begin
            write_fifo(test_data[i]);
        end
        if (full !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_FULL_FLAG] After refill, full should be 1, got %b", full);
        end

        // Read one
        read_fifo();
        if (full !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_FULL_FLAG] After one read from full, full should be 0, got %b", full);
        end

        // Write one, should become full again
        write_fifo(test_data[4]);
        if (full !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_FULL_FLAG] After write to almost-full FIFO, full should be 1, got %b", full);
        end

        // Test clear operation effect on full flag
        $display("Test: Clear full FIFO and verify full flag deasserts");
        apply_clear();
        if (full !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_FULL_FLAG] After clear, full should be 0, got %b", full);
        end
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_FULL_FLAG] After clear, empty should be 1, got %b", empty);
        end

        // Test reset operation effect on full flag
        $display("Test: Fill then reset, verify full flag deasserts");
        // Fill FIFO again
        for (i = 0; i < 4; i++) begin
            write_fifo(test_data[i]);
        end
        if (full !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_FULL_FLAG] After fill before reset, full should be 1, got %b", full);
        end

        // Apply reset
        apply_reset();
        if (full !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_FULL_FLAG] After reset of full FIFO, full should be 0, got %b", full);
        end
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_FULL_FLAG] After reset of full FIFO, empty should be 1, got %b", empty);
        end

        // Test simultaneous read and write on full FIFO
        $display("Test: Simultaneous read and write on full FIFO");
        // Fill FIFO
        for (i = 0; i < 4; i++) begin
            write_fifo(test_data[i]);
        end
        if (full !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_FULL_FLAG] Before simultaneous op, full should be 1, got %b", full);
        end

        // Simultaneous read and write
        read_write_fifo(test_data[5]);

        // After simultaneous read/write on full FIFO, it should remain full
        if (full !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_FULL_FLAG] After simultaneous read/write on full FIFO, full should remain 1, got %b", full);
        end
        if (empty !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_FULL_FLAG] After simultaneous read/write on full FIFO, empty should be 0, got %b", empty);
        end

        // Verify data integrity after simultaneous operation
        // Read all 4 elements
        for (i = 0; i < 4; i++) begin
            read_fifo();
            // Expected: test_data[1], test_data[2], test_data[3], test_data[5]
            if (i < 3) begin
                if (dout !== test_data[i+1]) begin
                    $fatal(1, "FAIL: [REQ_FULL_FLAG] Data mismatch after simultaneous op: expected %h, got %h at read %0d", test_data[i+1], dout, i);
                end
            end else begin
                if (dout !== test_data[5]) begin
                    $fatal(1, "FAIL: [REQ_FULL_FLAG] Data mismatch after simultaneous op: expected %h, got %h at read %0d", test_data[5], dout, i);
                end
            end
        end

        // All tests passed
        $display("PASS: [REQ_FULL_FLAG]");
        $finish;
    end

endmodule
