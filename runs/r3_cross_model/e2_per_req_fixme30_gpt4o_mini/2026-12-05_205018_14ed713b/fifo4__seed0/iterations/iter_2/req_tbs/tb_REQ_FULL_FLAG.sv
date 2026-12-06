module tb_REQ_FULL_FLAG;

    // Parameters
    parameter dw = 8; // Data width
    parameter FIFO_DEPTH = 4; // FIFO depth

    // DUT signals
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
        forever #5 clk = ~clk; // 10 time units period
    end

    // Task to reset the FIFO
    task reset_fifo();
        begin
            rst = 1;
            #10;
            rst = 0;
            #10;
        end
    endtask

    // Task to clear the FIFO
    task clear_fifo();
        begin
            clr = 1;
            #10;
            clr = 0;
            #10;
        end
    endtask

    // Task to write data to the FIFO
    task write_fifo(input [dw-1:0] data);
        begin
            din = data;
            we = 1;
            #10; // Wait for a clock edge
            we = 0;
            #10; // Wait for a clock edge
        end
    endtask

    // Task to read data from the FIFO
    task read_fifo();
        begin
            re = 1;
            #10; // Wait for a clock edge
            re = 0;
            #10; // Wait for a clock edge
        end
    endtask

    // Check the full flag
    task check_full_flag();
        if (full !== 1) begin
            $fatal(1, "FAIL: [REQ_FULL_FLAG] FIFO should be full but it is not.");
        end
    endtask

    // Check the empty flag
    task check_empty_flag();
        if (empty !== 0) begin
            $fatal(1, "FAIL: [REQ_FULL_FLAG] FIFO should not be empty but it is.");
        end
    endtask

    // Test procedure
    initial begin
        // Initialize signals
        rst = 0;
        clr = 0;
        din = 0;
        we = 0;
        re = 0;

        // Reset the FIFO
        reset_fifo();

        // Write data to fill the FIFO
        write_fifo(8'hAA); // Write 0
        write_fifo(8'hBB); // Write 1
        write_fifo(8'hCC); // Write 2
        write_fifo(8'hDD); // Write 3

        // Check if FIFO is full
        #10; // Allow time for DUT to process
        check_full_flag();

        // Attempt to write when FIFO is full
        write_fifo(8'hEE); // This should not change the FIFO state
        #10; // Wait for a clock edge to allow DUT to process
        check_full_flag(); // Check if FIFO is still full

        // Read one item from the FIFO
        read_fifo();

        // Check if FIFO is not full after one read
        #10; // Allow time for DUT to process
        if (full !== 0) begin
            $fatal(1, "FAIL: [REQ_FULL_FLAG] FIFO should not be full after one read.");
        end

        // Clear the FIFO
        clear_fifo();
        #10; // Wait for a clock edge to allow DUT to process

        // Check if FIFO is empty after clear
        #10; // Allow time for DUT to process
        if (empty !== 1) begin
            $fatal(1, "FAIL: [REQ_FULL_FLAG] FIFO should be empty after clear.");
        end

        // If all checks pass
        $display("PASS: [REQ_FULL_FLAG]");
        $finish;
    end

endmodule
