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
            din = data;
            we = 1;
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

    // Check FIFO full condition
    task check_fifo_full;
        begin
            if (full !== 1) begin
                $fatal(1, "FAIL: [REQ_FULL_FLAG] FIFO should be full.");
            end
        end
    endtask

    // Check FIFO empty condition
    task check_fifo_empty;
        begin
            if (empty !== 1) begin
                $fatal(1, "FAIL: [REQ_FULL_FLAG] FIFO should be empty.");
            end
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
        write_fifo(8'hAA); // Write 1st element
        write_fifo(8'hBB); // Write 2nd element
        write_fifo(8'hCC); // Write 3rd element
        write_fifo(8'hDD); // Write 4th element

        // Wait for the next clock edge to ensure full flag is updated
        #10; 

        // Check if FIFO is full
        check_fifo_full();

        // Attempt to write when FIFO is full
        write_fifo(8'hEE); // This should not change the FIFO state

        // Wait for the next clock edge to ensure full flag is still updated
        #10; 

        // Check if FIFO is still full
        check_fifo_full();

        // Read all elements from FIFO
        read_fifo(); // Read 1st element
        read_fifo(); // Read 2nd element
        read_fifo(); // Read 3rd element
        read_fifo(); // Read 4th element

        // Check if FIFO is empty
        check_fifo_empty();

        // End of tests
        $display("PASS: [REQ_FULL_FLAG]");
        $finish;
    end

endmodule
