module tb_REQ_ASYNC_RESET;

    // Parameters
    parameter dw = 8;

    // DUT Signals
    logic clk;
    logic rst;
    logic clr;
    logic [dw-1:0] din;
    logic we;
    logic re;
    logic [dw-1:0] dout;
    logic full;
    logic empty;

    // Instantiate the DUT
    fifo4 #(.dw(dw)) dut (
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
    initial begin
        clk = 0;
        forever #5 clk = ~clk; // 10 time units period
    end

    // Task to check FIFO state
    task check_fifo_state(logic expected_full, logic expected_empty);
        if (full !== expected_full) begin
            $fatal(1, "FAIL: [REQ_ASYNC_RESET] Expected full = %b, got full = %b", expected_full, full);
        end
        if (empty !== expected_empty) begin
            $fatal(1, "FAIL: [REQ_ASYNC_RESET] Expected empty = %b, got empty = %b", expected_empty, empty);
        end
    endtask

    // Task to reset the FIFO
    task reset_fifo();
        rst = 0; // Assert reset
        #10; // Wait for a clock edge
        rst = 1; // Deassert reset
        #10; // Wait for a clock edge to allow DUT to process reset
    endtask

    // Test procedure
    initial begin
        // Initialize signals
        rst = 1;
        clr = 0;
        din = 0;
        we = 0;
        re = 0;

        // Test 1: Reset asserted
        reset_fifo();
        #10; // Wait for a clock edge after reset deassertion
        check_fifo_state(1'b0, 1'b1); // After reset, FIFO should be empty and not full

        // Test 2: Reset asserted with write enable
        reset_fifo();
        #10; // Wait for a clock edge after reset deassertion
        we = 1; // Attempt to write
        din = 8'hAA; // Sample data
        #10; // Wait for a clock edge
        check_fifo_state(1'b0, 1'b1); // FIFO should still be empty and not full

        // Test 3: Reset asserted with read enable
        reset_fifo();
        #10; // Wait for a clock edge after reset deassertion
        re = 1; // Attempt to read
        #10; // Wait for a clock edge
        check_fifo_state(1'b0, 1'b1); // FIFO should still be empty and not full

        // End of tests
        $display("PASS: [REQ_ASYNC_RESET]");
        $finish;
    end

endmodule
