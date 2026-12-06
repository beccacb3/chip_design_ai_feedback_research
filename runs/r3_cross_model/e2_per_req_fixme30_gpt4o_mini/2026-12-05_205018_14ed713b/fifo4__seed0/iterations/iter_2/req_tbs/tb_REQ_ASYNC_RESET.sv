module tb_REQ_ASYNC_RESET;

    // Parameters
    parameter dw = 8;

    // DUT Signals
    reg clk;
    reg rst;
    reg clr;
    reg [dw-1:0] din;
    reg we;
    reg re;
    wire [dw-1:0] dout;
    wire full;
    wire empty;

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
        forever #5 clk = ~clk; // 10 time units clock period
    end

    // Task to check FIFO state
    task check_fifo_state(input logic expected_full, input logic expected_empty);
        if (full !== expected_full) begin
            $fatal(1, "FAIL: [REQ_ASYNC_RESET] Expected full = %0b, got full = %0b", expected_full, full);
        end
        if (empty !== expected_empty) begin
            $fatal(1, "FAIL: [REQ_ASYNC_RESET] Expected empty = %0b, got empty = %0b", expected_empty, empty);
        end
    endtask

    // Test procedure
    initial begin
        // Initialize signals
        rst = 1;
        clr = 0;
        din = 0;
        we = 0;
        re = 0;

        // Wait for a clock edge
        @(posedge clk);
        
        // Test reset behavior
        rst = 0; // Assert reset
        @(posedge clk);
        check_fifo_state(1'b0, 1'b1); // After reset, FIFO should be empty and not full

        // Deassert reset
        rst = 1; 
        @(posedge clk);
        // Allow time for the FIFO to settle
        @(posedge clk);
        
        // Test reset while writing
        we = 1; din = 8'hAA; // Write data
        @(posedge clk);
        we = 0; // Stop writing
        check_fifo_state(1'b0, 1'b0); // FIFO should not be full or empty

        // Assert reset again
        rst = 0; // Assert reset
        @(posedge clk);
        check_fifo_state(1'b0, 1'b1); // After reset, FIFO should be empty and not full

        // Deassert reset
        rst = 1; 
        @(posedge clk);
        // Allow time for the FIFO to settle
        @(posedge clk);

        // Test reset while reading
        we = 1; din = 8'hBB; // Write data
        @(posedge clk);
        we = 0; // Stop writing
        re = 1; // Start reading
        @(posedge clk);
        re = 0; // Stop reading
        check_fifo_state(1'b0, 1'b0); // FIFO should not be full or empty

        // Assert reset again
        rst = 0; // Assert reset
        @(posedge clk);
        check_fifo_state(1'b0, 1'b1); // After reset, FIFO should be empty and not full

        // End of tests
        $display("PASS: [REQ_ASYNC_RESET]");
        $finish;
    end

endmodule
