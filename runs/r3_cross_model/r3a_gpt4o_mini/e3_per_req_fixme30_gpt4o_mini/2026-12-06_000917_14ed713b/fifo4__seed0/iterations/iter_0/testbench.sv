module tb_REQ_EMPTY_FLAG;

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

    // Task to reset the FIFO
    task reset_fifo;
        begin
            rst = 1;
            #10;
            rst = 0;
            #10; // Wait for reset to settle
        end
    endtask

    // Task to clear the FIFO
    task clear_fifo;
        begin
            clr = 1;
            #10;
            clr = 0;
            #10; // Wait for clear to settle
        end
    endtask

    // Task to write data to FIFO
    task write_fifo(input [dw-1:0] data);
        begin
            we = 1;
            din = data;
            #10; // Wait for write to settle
            we = 0;
            #10; // Wait for next operation
        end
    endtask

    // Task to read data from FIFO
    task read_fifo;
        begin
            re = 1;
            #10; // Wait for read to settle
            re = 0;
            #10; // Wait for next operation
        end
    endtask

    // Check empty flag
    task check_empty_flag;
        begin
            if (empty !== 1) begin
                $fatal(1, "FAIL: [REQ_EMPTY_FLAG] FIFO should be empty after reset.");
            end
        end
    endtask

    // Check empty flag after read attempt
    task check_empty_after_read_attempt;
        begin
            // Attempt to read when FIFO is empty
            read_fifo();
            if (empty !== 1) begin
                $fatal(1, "FAIL: [REQ_EMPTY_FLAG] FIFO should remain empty after read attempt.");
            end
        end
    endtask

    // Test sequence
    initial begin
        // Initialize signals
        rst = 0;
        clr = 0;
        we = 0;
        re = 0;
        din = 0;

        // Reset the FIFO
        reset_fifo();

        // Check if FIFO is empty
        check_empty_flag();

        // Attempt to read from empty FIFO
        check_empty_after_read_attempt();

        // If all checks pass
        $display("PASS: [REQ_EMPTY_FLAG]");
        $finish;
    end

endmodule
