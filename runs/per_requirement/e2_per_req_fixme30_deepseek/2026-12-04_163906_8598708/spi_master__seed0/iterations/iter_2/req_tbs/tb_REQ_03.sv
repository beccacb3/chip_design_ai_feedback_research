`timescale 1ns/1ps

module tb_REQ_03;
    // DUT interface signals
    logic clk;
    logic rst;
    wire [7:0] data;
    logic wr;
    logic rd;
    wire buffempty;
    logic [2:0] prescaller;
    wire sck;
    wire mosi;
    logic miso;
    wire ss;
    logic lsbfirst;
    logic [1:0] mode;
    wire senderr;
    logic res_senderr;
    wire charreceived;
    
    // Testbench control signals
    logic [7:0] data_drive;
    logic data_enable;
    
    // Bidirectional data handling
    assign data = data_enable ? data_drive : 8'hZ;
    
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
    task reset_dut();
        begin
            rst = 1;
            wr = 0;
            rd = 0;
            res_senderr = 0;
            prescaller = 3'b001;
            lsbfirst = 0;
            mode = 2'b00;
            miso = 0;
            data_enable = 0;
            data_drive = 8'h00;
            @(posedge clk);
            #1;
            rst = 0;
            @(posedge clk);
            #1;
        end
    endtask
    
    // Task to write data to DUT
    task write_data(input [7:0] write_val);
        begin
            @(negedge clk);
            data_enable = 1;
            data_drive = write_val;
            wr = 1;
            @(posedge clk);
            #1;
            wr = 0;
            data_enable = 0;
        end
    endtask
    
    // Task to check senderr value
    task check_senderr(input expected, input string check_name);
        begin
            @(negedge clk);
            #1;
            if (senderr !== expected) begin
                $fatal(1, "FAIL: [REQ_03] %s - senderr = %b, expected %b", check_name, senderr, expected);
            end
        end
    endtask
    
    // Task to wait for buffer to be full (buffempty low)
    task wait_for_buffer_full();
        begin
            // Wait for buffempty to go low, indicating buffer is full
            wait (buffempty === 1'b0);
            @(negedge clk);
            #1;
        end
    endtask
    
    // Task to wait for transmission to complete
    task wait_for_idle();
        begin
            // Wait for buffempty to be high and senderr to be stable
            wait (buffempty === 1'b1);
            @(negedge clk);
            #1;
        end
    endtask
    
    // Task to clear send error
    task clear_send_error();
        begin
            @(negedge clk);
            res_senderr = 1;
            @(posedge clk);
            #1;
            res_senderr = 0;
        end
    endtask
    
    // Test scenario: write_when_full
    task test_write_when_full();
        begin
            $display("Starting test: write_when_full");
            
            // Reset DUT
            reset_dut();
            
            // Verify senderr is 0 after reset
            check_senderr(0, "after reset");
            
            // Write first data to fill buffer
            write_data(8'hA5);
            
            // Wait for buffer to be full (buffempty low)
            wait_for_buffer_full();
            
            // Attempt to write while buffer is full
            write_data(8'h5A);
            
            // Check that senderr is asserted
            check_senderr(1, "write when full");
            
            // Clear the error to allow transmission to complete
            clear_send_error();
            
            // Check senderr is cleared
            check_senderr(0, "after clearing error");
            
            // Wait for transmission to complete
            wait_for_idle();
            
            // Check senderr remains 0
            check_senderr(0, "senderr remains 0 after transmission");
        end
    endtask
    
    // Test scenario: clear_error
    task test_clear_error();
        begin
            $display("Starting test: clear_error");
            
            // Reset DUT
            reset_dut();
            
            // Write first data to fill buffer
            write_data(8'hA5);
            
            // Wait for buffer to be full
            wait_for_buffer_full();
            
            // Attempt to write while buffer is full
            write_data(8'h5A);
            
            // Check that senderr is asserted
            check_senderr(1, "write when full");
            
            // Assert res_senderr to clear error
            clear_send_error();
            
            // Check that senderr is cleared
            check_senderr(0, "after res_senderr");
            
            // Wait for transmission to complete
            wait_for_idle();
            
            // Verify senderr remains 0
            check_senderr(0, "after transmission with cleared error");
        end
    endtask
    
    // Test scenario: reset_clear_error
    task test_reset_clear_error();
        begin
            $display("Starting test: reset_clear_error");
            
            // Reset DUT
            reset_dut();
            
            // Write first data to fill buffer
            write_data(8'hA5);
            
            // Wait for buffer to be full
            wait_for_buffer_full();
            
            // Attempt to write while buffer is full
            write_data(8'h5A);
            
            // Check that senderr is asserted
            check_senderr(1, "write when full");
            
            // Assert reset to clear error
            @(negedge clk);
            rst = 1;
            @(posedge clk);
            #1;
            rst = 0;
            
            // Check that senderr is cleared by reset
            check_senderr(0, "after reset");
            
            // Wait for any ongoing transmission to complete
            wait_for_idle();
            
            // Verify senderr remains 0
            check_senderr(0, "after transmission with reset error");
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        rst = 1;
        wr = 0;
        rd = 0;
        res_senderr = 0;
        prescaller = 3'b001;
        lsbfirst = 0;
        mode = 2'b00;
        miso = 0;
        data_enable = 0;
        data_drive = 8'h00;
        
        // Wait for initial reset
        #20;
        
        // Run all test scenarios
        test_write_when_full();
        test_clear_error();
        test_reset_clear_error();
        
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
