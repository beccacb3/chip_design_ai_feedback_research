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

    // Test control
    initial begin
        // Initialize signals
        clk = 0;
        rst = 1;
        clr = 0;
        din = 0;
        we  = 0;
        re  = 0;

        // Wait for a few clock cycles to stabilize
        repeat(5) @(posedge clk);

        // Run the test scenarios
        test_reset_asserted();
        test_reset_asserted_with_we();
        test_reset_asserted_with_re();

        // All tests passed
        $display("PASS: [REQ_ASYNC_RESET]");
        $finish;
    end

    // Task to check FIFO is in default state
    task automatic check_default_state(string scenario);
        // Check empty flag
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_ASYNC_RESET] %s: empty flag is %b, expected 1", scenario, empty);
        end
        // Check full flag
        if (full !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_ASYNC_RESET] %s: full flag is %b, expected 0", scenario, full);
        end
    endtask

    // Task to perform a write operation
    // Drives we=1 before posedge clk so DUT samples it, then deasserts after
    task automatic do_write(input logic [DW:1] data);
        @(negedge clk);
        din = data;
        we  = 1;
        re  = 0;
        @(posedge clk);   // DUT samples we=1 here
        @(negedge clk);
        we  = 0;
    endtask

    // Task to perform a read operation
    // Drives re=1 before posedge clk so DUT samples it, then deasserts after
    task automatic do_read();
        @(negedge clk);
        re  = 1;
        we  = 0;
        @(posedge clk);   // DUT samples re=1 here
        @(negedge clk);
        re  = 0;
    endtask

    // Scenario 1: reset_asserted
    task automatic test_reset_asserted();
        string scenario = "reset_asserted";

        // First, write some data to make FIFO non-empty
        do_write(8'hAA);
        do_write(8'hBB);

        // Verify FIFO is not empty before reset
        if (empty !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_ASYNC_RESET] %s: FIFO should not be empty before reset", scenario);
        end

        // Assert reset (active low)
        @(negedge clk);
        rst = 0;
        @(posedge clk);
        // Check default state while reset is asserted
        check_default_state(scenario);

        // De-assert reset
        @(negedge clk);
        rst = 1;
        @(posedge clk);
        // Check default state after reset de-assertion
        check_default_state(scenario);

        // Verify we can write after reset
        do_write(8'h55);
        if (empty !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_ASYNC_RESET] %s: FIFO should not be empty after write following reset", scenario);
        end
    endtask

    // Scenario 2: reset_asserted_with_we
    task automatic test_reset_asserted_with_we();
        string scenario = "reset_asserted_with_we";

        // Write some data first
        do_write(8'h11);
        do_write(8'h22);

        // Assert reset while write enable is active
        @(negedge clk);
        we  = 1;
        din = 8'h33;
        rst = 0;
        @(posedge clk);
        // Check default state while reset is asserted with we active
        check_default_state(scenario);

        // De-assert reset
        @(negedge clk);
        rst = 1;
        we  = 0;
        @(posedge clk);
        // Check default state after reset
        check_default_state(scenario);

        // Verify FIFO is empty and can accept new data
        do_write(8'h44);
        if (empty !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_ASYNC_RESET] %s: FIFO should not be empty after write following reset with we", scenario);
        end
    endtask

    // Scenario 3: reset_asserted_with_re
    task automatic test_reset_asserted_with_re();
        string scenario = "reset_asserted_with_re";

        // Write some data first
        do_write(8'h77);
        do_write(8'h88);

        // Assert reset while read enable is active
        @(negedge clk);
        re  = 1;
        rst = 0;
        @(posedge clk);
        // Check default state while reset is asserted with re active
        check_default_state(scenario);

        // De-assert reset
        @(negedge clk);
        rst = 1;
        re  = 0;
        @(posedge clk);
        // Check default state after reset
        check_default_state(scenario);

        // Verify FIFO is empty and can accept new data
        do_write(8'h99);
        if (empty !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_ASYNC_RESET] %s: FIFO should not be empty after write following reset with re", scenario);
        end
    endtask

endmodule
