module tb_REQ_ASYNC_RESET;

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

    // Clock generation
    always #5 clk = ~clk;

    // Task to apply reset
    task apply_reset();
        rst = 1'b0;
        #10;
        rst = 1'b1;
        #10;
    endtask

    // Task to check basic reset state (empty, full, and functional write/read)
    task check_reset_state();
        // After reset, FIFO should be empty
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_ASYNC_RESET] After reset, empty flag should be 1, got %b", empty);
        end
        if (full !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_ASYNC_RESET] After reset, full flag should be 0, got %b", full);
        end
        // Verify internal state by performing a read and checking empty remains
        // (since FIFO is empty, read should not change state)
        re = 1'b1;
        @(posedge clk);
        re = 1'b0;
        @(posedge clk);
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_ASYNC_RESET] After reset and read attempt, empty flag should remain 1, got %b", empty);
        end
        // Verify write works after reset
        din = 8'hAA;
        we = 1'b1;
        @(posedge clk);
        we = 1'b0;
        @(posedge clk);
        if (empty !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_ASYNC_RESET] After reset and write, empty flag should be 0, got %b", empty);
        end
        // Read back the written data (sample dout while re is asserted)
        re = 1'b1;
        @(posedge clk);
        // dout is valid on this cycle
        if (dout !== 8'hAA) begin
            $fatal(1, "FAIL: [REQ_ASYNC_RESET] After reset, write, and read, dout should be 8'hAA, got %h", dout);
        end
        re = 1'b0;
        @(posedge clk);
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_ASYNC_RESET] After reset, write, and read, empty flag should be 1, got %b", empty);
        end
    endtask

    // Task to check reset with we asserted
    task check_reset_with_we();
        // Write some data first
        din = 8'h55;
        we = 1'b1;
        @(posedge clk);
        we = 1'b0;
        @(posedge clk);
        // Now assert reset while we is high
        we = 1'b1;
        din = 8'hFF;
        rst = 1'b0;
        #10;
        rst = 1'b1;
        #10;
        we = 1'b0;
        // Check reset state
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_ASYNC_RESET] After reset with we asserted, empty flag should be 1, got %b", empty);
        end
        if (full !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_ASYNC_RESET] After reset with we asserted, full flag should be 0, got %b", full);
        end
        // Verify FIFO is truly empty by writing and reading
        din = 8'h33;
        we = 1'b1;
        @(posedge clk);
        we = 1'b0;
        @(posedge clk);
        re = 1'b1;
        @(posedge clk);
        // Sample dout while re is asserted
        if (dout !== 8'h33) begin
            $fatal(1, "FAIL: [REQ_ASYNC_RESET] After reset with we, write/read data mismatch, expected 8'h33, got %h", dout);
        end
        re = 1'b0;
        @(posedge clk);
    endtask

    // Task to check reset with re asserted
    task check_reset_with_re();
        // Write some data first
        din = 8'h77;
        we = 1'b1;
        @(posedge clk);
        we = 1'b0;
        @(posedge clk);
        // Now assert reset while re is high
        re = 1'b1;
        rst = 1'b0;
        #10;
        rst = 1'b1;
        #10;
        re = 1'b0;
        // Check reset state
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_ASYNC_RESET] After reset with re asserted, empty flag should be 1, got %b", empty);
        end
        if (full !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_ASYNC_RESET] After reset with re asserted, full flag should be 0, got %b", full);
        end
        // Verify FIFO is truly empty by writing and reading
        din = 8'h11;
        we = 1'b1;
        @(posedge clk);
        we = 1'b0;
        @(posedge clk);
        re = 1'b1;
        @(posedge clk);
        // Sample dout while re is asserted
        if (dout !== 8'h11) begin
            $fatal(1, "FAIL: [REQ_ASYNC_RESET] After reset with re, write/read data mismatch, expected 8'h11, got %h", dout);
        end
        re = 1'b0;
        @(posedge clk);
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        clk = 1'b0;
        rst = 1'b1;
        clr = 1'b0;
        din = 8'h00;
        we = 1'b0;
        re = 1'b0;

        // Wait for initial stabilization
        #20;

        // Test 1: Basic reset assertion
        $display("Running test: reset_asserted");
        apply_reset();
        check_reset_state();

        // Test 2: Reset with write enable asserted
        $display("Running test: reset_asserted_with_we");
        apply_reset(); // Start from clean state
        check_reset_with_we();

        // Test 3: Reset with read enable asserted
        $display("Running test: reset_asserted_with_re");
        apply_reset(); // Start from clean state
        check_reset_with_re();

        // All tests passed
        $display("ALL TESTS PASSED");
        $finish;
    end

endmodule
