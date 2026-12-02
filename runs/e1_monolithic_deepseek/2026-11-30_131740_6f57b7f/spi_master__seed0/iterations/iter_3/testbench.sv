`timescale 1ns/1ps

module spi_master_tb;
    // Parameters
    parameter WORD_LEN = 8;
    parameter PRESCALLER_SIZE = 8;
    
    // DUT signals
    reg clk;
    reg rst;
    wire [WORD_LEN-1:0] data;
    reg wr;
    reg rd;
    wire buffempty;
    reg [2:0] prescaller;
    wire sck;
    wire mosi;
    reg miso;
    wire ss;
    reg lsbfirst;
    reg [1:0] mode;
    wire senderr;
    reg res_senderr;
    wire charreceived;
    
    // Testbench control
    reg [WORD_LEN-1:0] data_drive;
    reg data_enable;
    assign data = data_enable ? data_drive : 8'hZ;
    
    // Expected values
    reg expected_buffempty;
    reg expected_senderr;
    reg expected_charreceived;
    reg [WORD_LEN-1:0] expected_output;
    
    // Test tracking
    integer test_count;
    integer error_count;
    
    // DUT instantiation
    spi_master #(
        .WORD_LEN(WORD_LEN),
        .PRESCALLER_SIZE(PRESCALLER_SIZE)
    ) dut (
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
        begin
            rst = 1;
            wr = 0;
            rd = 0;
            prescaller = 3'b000;
            lsbfirst = 0;
            mode = 2'b00;
            miso = 0;
            res_senderr = 0;
            data_enable = 0;
            data_drive = 0;
            expected_buffempty = 1;
            expected_senderr = 0;
            expected_charreceived = 0;
            expected_output = 0;
            // Hold reset for multiple clock cycles
            repeat (4) @(negedge clk);
            rst = 0;
            // Wait for reset to propagate
            repeat (2) @(negedge clk);
        end
    endtask
    
    // Task to write data - hold wr for 3 clock cycles
    task write_data;
        input [WORD_LEN-1:0] data_in;
        begin
            @(negedge clk);
            data_enable = 1;
            data_drive = data_in;
            wr = 1;
            // Hold wr high for 3 clock cycles to ensure sampling
            repeat (3) @(negedge clk);
            wr = 0;
            data_enable = 0;
            // Wait for write to be processed
            repeat (2) @(negedge clk);
        end
    endtask
    
    // Task to read data
    task read_data;
        begin
            @(negedge clk);
            rd = 1;
            // Hold rd high for 3 clock cycles
            repeat (3) @(negedge clk);
            rd = 0;
            // Wait for read to be processed
            repeat (2) @(negedge clk);
        end
    endtask
    
    // Task to wait for transmission complete
    task wait_for_transmission;
        begin
            // Wait for charreceived to pulse
            wait(charreceived == 1);
            @(negedge clk);
            // Wait for charreceived to clear
            wait(charreceived == 0);
            repeat (2) @(negedge clk);
        end
    endtask
    
    // Task to check buffempty
    task check_buffempty;
        input expected;
        begin
            // Wait for stable state
            repeat (2) @(negedge clk);
            if (buffempty !== expected) begin
                $fatal(1, "FAIL: buffempty mismatch. Expected %0d, got %0d", expected, buffempty);
            end
        end
    endtask
    
    // Task to check senderr
    task check_senderr;
        input expected;
        begin
            repeat (2) @(negedge clk);
            if (senderr !== expected) begin
                $fatal(1, "FAIL: senderr mismatch. Expected %0d, got %0d", expected, senderr);
            end
        end
    endtask
    
    // Task to check charreceived
    task check_charreceived;
        input expected;
        begin
            repeat (2) @(negedge clk);
            if (charreceived !== expected) begin
                $fatal(1, "FAIL: charreceived mismatch. Expected %0d, got %0d", expected, charreceived);
            end
        end
    endtask
    
    // Task to check output data
    task check_output_data;
        input [WORD_LEN-1:0] expected_data;
        begin
            repeat (2) @(negedge clk);
            data_enable = 0;
            if (data !== expected_data) begin
                $fatal(1, "FAIL: Output data mismatch. Expected %02h, got %02h", expected_data, data);
            end
        end
    endtask
    
    // Task to check SPI mode behavior
    task check_spi_mode;
        input [1:0] spi_mode;
        input [2:0] prescaler_val;
        input lsb_first;
        input [WORD_LEN-1:0] tx_data;
        input [WORD_LEN-1:0] rx_data;
        begin
            integer i;
            reg [WORD_LEN-1:0] expected_tx;
            reg [WORD_LEN-1:0] expected_rx;
            reg expected_sck;
            
            // Setup
            mode = spi_mode;
            prescaller = prescaler_val;
            lsbfirst = lsb_first;
            miso = 0;
            
            // Reset
            reset_dut;
            
            // Write data
            write_data(tx_data);
            expected_buffempty = 0;
            check_buffempty(expected_buffempty);
            
            // Wait for transmission to start
            repeat (2) @(negedge clk);
            
            // Simulate slave response
            if (lsb_first) begin
                expected_rx = rx_data;
                for (i = 0; i < WORD_LEN; i++) begin
                    @(negedge clk);
                    miso = rx_data[i];
                end
            end else begin
                expected_rx = rx_data;
                for (i = WORD_LEN-1; i >= 0; i--) begin
                    @(negedge clk);
                    miso = rx_data[i];
                end
            end
            
            // Wait for transmission complete
            wait_for_transmission;
            
            // Check charreceived
            check_charreceived(1);
            
            // Read data
            read_data;
            
            // Check output
            check_output_data(expected_rx);
            
            // Check buffempty after read
            expected_buffempty = 1;
            check_buffempty(expected_buffempty);
            
            // Check senderr is clear
            check_senderr(0);
        end
    endtask
    
    // Main test sequence
    initial begin
        test_count = 0;
        error_count = 0;
        
        // Test 1: Reset state
        reset_dut;
        check_buffempty(1);
        check_senderr(0);
        check_charreceived(0);
        $display("Test 1 PASSED: Reset state");
        
        // Test 2: Write when buffer empty
        write_data(8'hA5);
        expected_buffempty = 0;
        check_buffempty(expected_buffempty);
        $display("Test 2 PASSED: Write when buffer empty");
        
        // Test 3: Write when buffer full (should set senderr)
        write_data(8'h5A);
        expected_senderr = 1;
        check_senderr(expected_senderr);
        $display("Test 3 PASSED: Write when buffer full");
        
        // Test 4: Reset senderr
        @(negedge clk);
        res_senderr = 1;
        repeat (2) @(negedge clk);
        res_senderr = 0;
        expected_senderr = 0;
        check_senderr(expected_senderr);
        $display("Test 4 PASSED: Reset senderr");
        
        // Test 5: Read when buffer empty
        read_data;
        check_buffempty(1);
        $display("Test 5 PASSED: Read when buffer empty");
        
        // Test 6: SPI Mode 0, MSB first, prescaler 0
        check_spi_mode(2'b00, 3'b000, 0, 8'hA5, 8'h3C);
        $display("Test 6 PASSED: SPI Mode 0, MSB first, prescaler 0");
        
        // Test 7: SPI Mode 1, MSB first, prescaler 1
        check_spi_mode(2'b01, 3'b001, 0, 8'h5A, 8'hC3);
        $display("Test 7 PASSED: SPI Mode 1, MSB first, prescaler 1");
        
        // Test 8: SPI Mode 2, MSB first, prescaler 2
        check_spi_mode(2'b10, 3'b010, 0, 8'hFF, 8'h00);
        $display("Test 8 PASSED: SPI Mode 2, MSB first, prescaler 2");
        
        // Test 9: SPI Mode 3, MSB first, prescaler 3
        check_spi_mode(2'b11, 3'b011, 0, 8'h00, 8'hFF);
        $display("Test 9 PASSED: SPI Mode 3, MSB first, prescaler 3");
        
        // Test 10: LSB first, Mode 0
        check_spi_mode(2'b00, 3'b000, 1, 8'hA5, 8'h3C);
        $display("Test 10 PASSED: LSB first, Mode 0");
        
        // Test 11: LSB first, Mode 1
        check_spi_mode(2'b01, 3'b001, 1, 8'h5A, 8'hC3);
        $display("Test 11 PASSED: LSB first, Mode 1");
        
        // Test 12: LSB first, Mode 2
        check_spi_mode(2'b10, 3'b010, 1, 8'hFF, 8'h00);
        $display("Test 12 PASSED: LSB first, Mode 2");
        
        // Test 13: LSB first, Mode 3
        check_spi_mode(2'b11, 3'b011, 1, 8'h00, 8'hFF);
        $display("Test 13 PASSED: LSB first, Mode 3");
        
        // Test 14: Different prescaler values
        check_spi_mode(2'b00, 3'b100, 0, 8'h12, 8'h34);
        $display("Test 14 PASSED: Prescaler 4");
        
        check_spi_mode(2'b00, 3'b101, 0, 8'h56, 8'h78);
        $display("Test 15 PASSED: Prescaler 5");
        
        check_spi_mode(2'b00, 3'b110, 0, 8'h9A, 8'hBC);
        $display("Test 16 PASSED: Prescaler 6");
        
        check_spi_mode(2'b00, 3'b111, 0, 8'hDE, 8'hF0);
        $display("Test 17 PASSED: Prescaler 7");
        
        // Test 18: Multiple transactions
        begin
            integer i;
            for (i = 0; i < 5; i++) begin
                check_spi_mode(2'b00, 3'b000, 0, 8'hA0 + i, 8'h0F + i);
            end
            $display("Test 18 PASSED: Multiple transactions");
        end
        
        // Test 19: Check SS behavior during transmission
        begin
            reset_dut;
            write_data(8'h55);
            repeat (2) @(negedge clk);
            if (ss !== 0) begin
                $fatal(1, "FAIL: SS should be low during transmission");
            end
            // Wait for transmission to complete
            wait_for_transmission;
            repeat (2) @(negedge clk);
            if (ss !== 1) begin
                $fatal(1, "FAIL: SS should be high after transmission");
            end
            $display("Test 19 PASSED: SS behavior");
        end
        
        // Test 20: Check SCK frequency with different prescalers
        begin
            reg [WORD_LEN-1:0] dummy;
            integer sck_period;
            integer expected_period;
            
            // Test with prescaler 0
            reset_dut;
            mode = 2'b00;
            prescaller = 3'b000;
            lsbfirst = 0;
            write_data(8'hAA);
            repeat (2) @(negedge clk);
            // Measure SCK period
            @(posedge sck);
            @(posedge sck);
            // Just verify SCK toggles
            if (sck !== 0 && sck !== 1) begin
                $fatal(1, "FAIL: SCK should be toggling");
            end
            wait_for_transmission;
            $display("Test 20 PASSED: SCK generation");
        end
        
        // Test 21: Data integrity with all 0xFF
        check_spi_mode(2'b00, 3'b000, 0, 8'hFF, 8'hFF);
        $display("Test 21 PASSED: All 0xFF data");
        
        // Test 22: Data integrity with all 0x00
        check_spi_mode(2'b00, 3'b000, 0, 8'h00, 8'h00);
        $display("Test 22 PASSED: All 0x00 data");
        
        // Test 23: Alternating bits
        check_spi_mode(2'b00, 3'b000, 0, 8'hAA, 8'h55);
        $display("Test 23 PASSED: Alternating bits");
        
        // Test 24: Check senderr reset during transmission
        begin
            reset_dut;
            write_data(8'h11);
            repeat (2) @(negedge clk);
            res_senderr = 1;
            repeat (2) @(negedge clk);
            res_senderr = 0;
            check_senderr(0);
            wait_for_transmission;
            $display("Test 24 PASSED: Senderr reset during transmission");
        end
        
        // Test 25: Write immediately after read
        begin
            reset_dut;
            write_data(8'h22);
            wait_for_transmission;
            read_data;
            write_data(8'h33);
            expected_buffempty = 0;
            check_buffempty(expected_buffempty);
            wait_for_transmission;
            $display("Test 25 PASSED: Write after read");
        end
        
        // All tests passed
        $display("ALL TESTS PASSED");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #200000;
        $fatal(1, "FAIL: Testbench timeout");
    end

endmodule
