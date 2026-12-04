module tb_REQ_03;
    // DUT interface signals
    logic clk;
    logic rst;
    wire [7:0] data;
    logic wr;
    logic rd;
    logic buffempty;
    logic [2:0] prescaller;
    logic sck;
    logic mosi;
    logic miso;
    logic ss;
    logic lsbfirst;
    logic [1:0] mode;
    logic senderr;
    logic res_senderr;
    logic charreceived;
    
    // Testbench control
    integer test_count = 0;
    logic [7:0] data_drive;
    logic data_enable;
    
    // Tri-state driver for bidirectional data port
    assign data = data_enable ? data_drive : 8'hzz;
    
    // DUT instantiation
    spi_master dut (
        .clk(clk),
        .rst(rst),
        .data(data),
        .wr(wr),
        .rd(rd),
        .buffempty(buffempty),
        .prescaller(prescaller),
        .sck(sck),
        .mosi(mosi),
        .miso(miso),
        .ss(ss),
        .lsbfirst(lsbfirst),
        .mode(mode),
        .senderr(senderr),
        .res_senderr(res_senderr),
        .charreceived(charreceived)
    );
    
    // Clock generation
    initial clk = 0;
    always #5 clk = ~clk;
    
    // Task to reset DUT
    task reset_dut;
        rst = 1;
        wr = 0;
        rd = 0;
        res_senderr = 0;
        data_enable = 0;
        data_drive = 8'h00;
        prescaller = 3'b000;
        lsbfirst = 0;
        mode = 2'b00;
        miso = 0;
        @(posedge clk);
        #1;
        rst = 0;
        @(posedge clk);
        #1;
    endtask
    
    // Task to write data - waits for buffer to be empty before writing
    task write_data(input [7:0] write_val);
        // Wait for buffer to be empty before attempting write
        wait(buffempty === 1);
        @(posedge clk);
        #1;
        data_enable = 1;
        data_drive = write_val;
        wr = 1;
        @(posedge clk);
        #1;
        wr = 0;
        data_enable = 0;
        data_drive = 8'h00;
        // Wait for DUT to process the write
        @(posedge clk);
        #1;
    endtask
    
    // Task to write data without waiting for buffer empty (for error testing)
    task write_data_no_wait(input [7:0] write_val);
        @(posedge clk);
        #1;
        data_enable = 1;
        data_drive = write_val;
        wr = 1;
        @(posedge clk);
        #1;
        wr = 0;
        data_enable = 0;
        data_drive = 8'h00;
        // Wait for DUT to process the write
        @(posedge clk);
        #1;
    endtask
    
    // Task to assert res_senderr
    task assert_res_senderr;
        @(posedge clk);
        #1;
        res_senderr = 1;
        @(posedge clk);
        #1;
        res_senderr = 0;
        @(posedge clk);
        #1;
    endtask
    
    // Task to check senderr value
    task check_senderr(input logic expected, input string check_name);
        @(posedge clk);
        #1;
        if (senderr !== expected) begin
            $fatal(1, "FAIL: [REQ_03] %s - senderr = %b, expected %b", check_name, senderr, expected);
        end
        test_count++;
    endtask
    
    // Task to check buffempty value
    task check_buffempty(input logic expected, input string check_name);
        @(posedge clk);
        #1;
        if (buffempty !== expected) begin
            $fatal(1, "FAIL: [REQ_03] %s - buffempty = %b, expected %b", check_name, buffempty, expected);
        end
        test_count++;
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        rst = 0;
        wr = 0;
        rd = 0;
        res_senderr = 0;
        data_enable = 0;
        data_drive = 8'h00;
        prescaller = 3'b000;
        lsbfirst = 0;
        mode = 2'b00;
        miso = 0;
        
        // Test 1: write_when_full
        begin
            reset_dut();
            
            // Check initial state
            check_senderr(0, "initial senderr after reset");
            check_buffempty(1, "initial buffempty after reset");
            
            // First write - should succeed
            write_data(8'hA5);
            check_buffempty(0, "buffempty after first write");
            check_senderr(0, "senderr after first write");
            
            // Wait for transmission to complete
            wait(buffempty === 1);
            #1;
            
            // Second write - should succeed
            write_data(8'h5A);
            check_buffempty(0, "buffempty after second write");
            check_senderr(0, "senderr after second write");
            
            // Wait for transmission to complete
            wait(buffempty === 1);
            #1;
            
            // Write while buffer is full (immediately after write)
            write_data_no_wait(8'hFF);
            check_buffempty(0, "buffempty after write when full");
            check_senderr(1, "senderr asserted when writing to full buffer");
        end
        
        // Test 2: clear_error
        begin
            // Continue from previous state where senderr is asserted
            // Assert res_senderr to clear the error
            assert_res_senderr();
            check_senderr(0, "senderr cleared by res_senderr");
            
            // Verify buffer still has data
            check_buffempty(0, "buffempty after clearing error");
            
            // Wait for transmission to complete
            wait(buffempty === 1);
            #1;
            
            // Verify we can write again after error cleared
            write_data(8'h33);
            check_senderr(0, "senderr not asserted after error cleared");
            check_buffempty(0, "buffempty after write post-error-clear");
        end
        
        // Test 3: reset_clear_error
        begin
            // Wait for transmission to complete
            wait(buffempty === 1);
            #1;
            
            // Write to make buffer full and assert error
            write_data(8'h11);
            check_senderr(0, "senderr before error");
            
            // Write again to cause error
            write_data_no_wait(8'h22);
            check_senderr(1, "senderr asserted before reset");
            
            // Reset the DUT
            reset_dut();
            
            // Check that error is cleared
            check_senderr(0, "senderr cleared by reset");
            check_buffempty(1, "buffempty after reset");
        end
        
        // Additional edge case: multiple writes while full
        begin
            // Write first data
            write_data(8'h44);
            check_senderr(0, "senderr after first write in edge case");
            
            // Write second data to cause error
            write_data_no_wait(8'h55);
            check_senderr(1, "senderr after second write in edge case");
            
            // Write third data while still full
            write_data_no_wait(8'h66);
            check_senderr(1, "senderr remains asserted after third write");
            
            // Clear error
            assert_res_senderr();
            check_senderr(0, "senderr cleared after multiple errors");
            
            // Wait for transmission to complete
            wait(buffempty === 1);
            #1;
        end
        
        // Test: error not asserted on read
        begin
            // Write data
            write_data(8'h77);
            check_senderr(0, "senderr not asserted on write");
            
            // Read data (should not affect senderr)
            @(posedge clk);
            #1;
            rd = 1;
            @(posedge clk);
            #1;
            rd = 0;
            check_senderr(0, "senderr not asserted on read");
            
            // Wait for transmission to complete
            wait(buffempty === 1);
            #1;
        end
        
        // Test: error not asserted on res_senderr when no error
        begin
            // Write data
            write_data(8'h88);
            check_senderr(0, "senderr not asserted before res_senderr");
            
            // Assert res_senderr when no error
            assert_res_senderr();
            check_senderr(0, "senderr remains 0 after res_senderr with no error");
            
            // Wait for transmission to complete
            wait(buffempty === 1);
            #1;
        end
        
        // Test: error persists until cleared
        begin
            // Write data
            write_data(8'h99);
            check_senderr(0, "senderr not asserted before error");
            
            // Write again to cause error
            write_data_no_wait(8'hAA);
            check_senderr(1, "senderr asserted");
            
            // Wait a few cycles without clearing
            repeat (3) @(posedge clk);
            #1;
            check_senderr(1, "senderr persists without clearing");
            
            // Clear error
            assert_res_senderr();
            check_senderr(0, "senderr cleared");
            
            // Wait for transmission to complete
            wait(buffempty === 1);
            #1;
        end
        
        // All tests passed
        $display("PASS: [REQ_03]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_03] Testbench timeout");
    end

endmodule
