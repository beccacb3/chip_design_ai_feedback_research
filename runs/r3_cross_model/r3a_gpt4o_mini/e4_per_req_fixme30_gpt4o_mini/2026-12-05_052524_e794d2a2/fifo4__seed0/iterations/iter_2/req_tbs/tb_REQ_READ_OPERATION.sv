module tb_REQ_READ_OPERATION;

    // Parameters
    parameter dw = 8;
    parameter FIFO_DEPTH = 4;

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
            #10;
        end
    endtask

    // Task to clear the FIFO
    task clear_fifo;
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
            #10;
            we = 0;
            #10;
        end
    endtask

    // Task to read data from the FIFO
    task read_fifo;
        begin
            re = 1;
            #10; // Allow time for the read operation to settle
            re = 0;
            #10; // Additional delay to ensure output is stable
        end
    endtask

    // Check the output against expected value
    task check_output(input [dw-1:0] expected_value);
        begin
            if (dout !== expected_value) begin
                $fatal(1, "FAIL: [REQ_READ_OPERATION] Expected dout = %0h, got dout = %0h", expected_value, dout);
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

        // Test scenario: Read when not empty
        write_fifo(8'hAA); // Write first element
        write_fifo(8'hBB); // Write second element
        
        // Read first element
        if (!empty) begin
            read_fifo(); // Read first element
            check_output(8'hAA); // Check output
        end else begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] FIFO should not be empty before reading.");
        end

        // Read second element
        if (!empty) begin
            read_fifo(); // Read second element
            check_output(8'hBB); // Check output
        end else begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] FIFO should not be empty before reading.");
        end

        // Test scenario: Read from last slot
        write_fifo(8'hCC); // Write third element
        write_fifo(8'hDD); // Write fourth element
        
        // Read third element
        if (!empty) begin
            read_fifo(); // Read third element
            check_output(8'hCC); // Check output
        end else begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] FIFO should not be empty before reading.");
        end
        
        // Read fourth element
        if (!empty) begin
            read_fifo(); // Read fourth element
            check_output(8'hDD); // Check output
        end else begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] FIFO should not be empty before reading.");
        end

        // Test scenario: Read when full
        write_fifo(8'hEE); // Write first element
        write_fifo(8'hFF); // Write second element
        write_fifo(8'h11); // Write third element
        write_fifo(8'h22); // Write fourth element
        
        // Read first element
        if (!empty) begin
            read_fifo(); // Read first element
            check_output(8'hEE); // Check output
        end else begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] FIFO should not be empty before reading.");
        end
        
        // Read second element
        if (!empty) begin
            read_fifo(); // Read second element
            check_output(8'hFF); // Check output
        end else begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] FIFO should not be empty before reading.");
        end
        
        // Read third element
        if (!empty) begin
            read_fifo(); // Read third element
            check_output(8'h11); // Check output
        end else begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] FIFO should not be empty before reading.");
        end
        
        // Read fourth element
        if (!empty) begin
            read_fifo(); // Read fourth element
            check_output(8'h22); // Check output
        end else begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] FIFO should not be empty before reading.");
        end

        // Final check for empty state
        if (!empty) begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] FIFO should be empty after all reads.");
        end

        // If all checks pass
        $display("PASS: [REQ_READ_OPERATION]");
        $finish;
    end

endmodule
