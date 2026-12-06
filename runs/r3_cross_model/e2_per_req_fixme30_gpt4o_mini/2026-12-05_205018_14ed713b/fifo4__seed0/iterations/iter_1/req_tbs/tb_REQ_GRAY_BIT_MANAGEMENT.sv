module tb_REQ_GRAY_BIT_MANAGEMENT;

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
        forever #5 clk = ~clk; // 10 time units period
    end

    // Task to reset the DUT
    task reset_dut;
        begin
            rst = 1;
            #10;
            rst = 0;
            #10; // Wait for reset to settle
        end
    endtask

    // Task to clear the DUT
    task clear_dut;
        begin
            clr = 1;
            #10;
            clr = 0;
            #10; // Wait for clear to settle
        end
    endtask

    // Task to write data to the FIFO
    task write_fifo(input [dw-1:0] data);
        begin
            din = data;
            we = 1;
            #10; // Wait for write to settle
            we = 0;
            #10; // Wait for next operation
        end
    endtask

    // Task to read data from the FIFO
    task read_fifo;
        begin
            re = 1;
            #10; // Wait for read to settle
            re = 0;
            #10; // Wait for next operation
        end
    endtask

    // Test procedure
    initial begin
        // Initialize signals
        rst = 0;
        clr = 0;
        we = 0;
        re = 0;
        din = 0;

        // Test gray bit cleared on read
        reset_dut();
        write_fifo(8'hAA);
        write_fifo(8'hBB);
        read_fifo();
        #10; // Wait for FIFO state to settle
        if (empty !== 1 || full !== 0) begin
            $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] gray_bit_cleared_on_read: FIFO not empty after read.");
        end

        // Check gray bit cleared on reset
        reset_dut();
        #10; // Wait for FIFO state to settle
        if (empty !== 1 || full !== 0) begin
            $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] gray_bit_cleared_on_reset: FIFO not empty after reset.");
        end

        // Check gray bit cleared on clear
        write_fifo(8'hCC);
        write_fifo(8'hDD);
        clear_dut();
        #10; // Wait for FIFO state to settle
        if (empty !== 1 || full !== 0) begin
            $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] gray_bit_cleared_on_clear: FIFO not empty after clear.");
        end

        // If all checks pass
        $display("PASS: [REQ_GRAY_BIT_MANAGEMENT]");
        $finish;
    end

endmodule
