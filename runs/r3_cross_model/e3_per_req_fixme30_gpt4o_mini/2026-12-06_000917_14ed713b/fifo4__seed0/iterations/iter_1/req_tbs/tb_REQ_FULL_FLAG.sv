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
        forever #5 clk = ~clk; // 10 time units clock period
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
            #10; // Wait for a clock edge
            we = 0;
            #10; // Wait for next clock edge
        end
    endtask

    // Task to read data from the FIFO
    task read_fifo;
        begin
            re = 1;
            #10; // Wait for a clock edge
            re = 0;
            #10; // Wait for next clock edge
        end
    endtask

    // Check the full flag
    task check_full_flag;
        input expected_full;
        begin
            if (full !== expected_full) begin
                $fatal(1, "FAIL: [REQ_FULL_FLAG] Expected full flag: %b, got: %b", expected_full, full);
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

        // Scenario 1: Fill the FIFO to full
        write_fifo(8'hAA); // Write 1
        check_full_flag(1'b0); // Should not be full
        write_fifo(8'hBB); // Write 2
        check_full_flag(1'b0); // Should not be full
        write_fifo(8'hCC); // Write 3
        check_full_flag(1'b0); // Should not be full
        write_fifo(8'hDD); // Write 4
        #10; // Wait for the next clock edge to allow full flag to settle
        check_full_flag(1'b1); // Should be full

        // Scenario 2: Attempt to write when full
        write_fifo(8'hEE); // Attempt to write when full
        #10; // Wait for the next clock edge to allow full flag to settle
        check_full_flag(1'b1); // Should still be full

        // Read one item
        read_fifo();
        #10; // Wait for the next clock edge to allow full flag to settle
        check_full_flag(1'b0); // Should not be full after one read

        // Clear the FIFO
        clear_fifo();
        #10; // Wait for the next clock edge to allow full flag to settle
        check_full_flag(1'b0); // Should not be full after clear

        // End of tests
        $display("PASS: [REQ_FULL_FLAG]");
        $finish;
    end

endmodule
