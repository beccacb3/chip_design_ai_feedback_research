`timescale 1ns/1ps

module tb_REQ_12;
    // DUT interface signals
    logic clk;
    logic rst;
    logic [7:0] data;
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
        rst = 1;
        wr = 0;
        rd = 0;
        data = 8'h00;
        prescaller = 3'b000;
        lsbfirst = 0;
        mode = 2'b00;
        miso = 0;
        res_senderr = 0;
        @(negedge clk);
        rst = 0;
        @(negedge clk);
    endtask
    
    // Task to write data to DUT
    task write_data(input [7:0] write_val);
        @(negedge clk);
        data = write_val;
        wr = 1;
        @(negedge clk);
        wr = 0;
        data = 8'h00;
    endtask
    
    // Task to wait for transmission completion
    task wait_for_idle();
        // Wait for ss to go high (transaction complete)
        wait(ss == 1);
        // Wait a few more clocks for stability
        repeat(4) @(negedge clk);
    endtask
    
    // Task to check MOSI when SS is high
    task check_mosi_ss_high(input [7:0] test_data, input string test_name);
        logic expected_mosi;
        
        // Reset DUT
        reset_dut();
        
        // Configure for MSB first, mode 0
        lsbfirst = 0;
        mode = 2'b00;
        prescaller = 3'b001;
        
        // Write data to start transmission
        write_data(test_data);
        
        // Wait for ss to go low (transmission starts)
        wait(ss == 0);
        
        // Check MOSI is high when SS is low (should reflect internal mosi)
        // During transmission, MOSI should be driven by shift register
        // We'll check that MOSI is not always high during active transmission
        @(negedge clk);
        if (mosi !== 1'b0 && mosi !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_12] %s - MOSI should be driven during active transmission", test_name);
        end
        
        // Wait for transmission to complete
        wait_for_idle();
        
        // Now SS is high, MOSI should be high
        if (mosi !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_12] %s - MOSI should be high when SS is deasserted, got %b", test_name, mosi);
        end
        
        test_count++;
        $display("INFO: [REQ_12] %s - SS high check passed", test_name);
    endtask
    
    // Task to check MOSI during active transmission (SS low)
    task check_mosi_ss_low(input [7:0] test_data, input string test_name);
        logic [7:0] expected_data;
        logic expected_bit;
        integer bit_idx;
        
        // Reset DUT
        reset_dut();
        
        // Configure for MSB first, mode 0
        lsbfirst = 0;
        mode = 2'b00;
        prescaller = 3'b001;
        
        // Write data to start transmission
        write_data(test_data);
        
        // Wait for ss to go low (transmission starts)
        wait(ss == 0);
        
        // Check that MOSI reflects internal signal during transmission
        // For MSB first, first bit should be MSB of test_data
        expected_data = test_data;
        
        // Sample MOSI during transmission
        // We'll check a few bits to verify it's not stuck high
        for (bit_idx = 0; bit_idx < 8; bit_idx++) begin
            // Wait for clock edge to sample
            @(negedge clk);
            
            // Calculate expected bit (MSB first)
            expected_bit = expected_data[7];
            
            // Check MOSI matches expected bit
            if (mosi !== expected_bit) begin
                $fatal(1, "FAIL: [REQ_12] %s - MOSI mismatch at bit %0d: expected %b, got %b", 
                       test_name, bit_idx, expected_bit, mosi);
            end
            
            // Shift for next bit
            expected_data = expected_data << 1;
        end
        
        // Wait for transmission to complete
        wait_for_idle();
        
        // After transmission, SS high, MOSI should be high
        if (mosi !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_12] %s - MOSI should be high after transmission when SS is deasserted", test_name);
        end
        
        test_count++;
        $display("INFO: [REQ_12] %s - SS low check passed", test_name);
    end
    
    // Task to check MOSI with LSB first
    task check_mosi_lsb_first(input [7:0] test_data, input string test_name);
        logic [7:0] expected_data;
        logic expected_bit;
        integer bit_idx;
        
        // Reset DUT
        reset_dut();
        
        // Configure for LSB first, mode 0
        lsbfirst = 1;
        mode = 2'b00;
        prescaller = 3'b001;
        
        // Write data to start transmission
        write_data(test_data);
        
        // Wait for ss to go low (transmission starts)
        wait(ss == 0);
        
        // Check that MOSI reflects internal signal during transmission
        // For LSB first, first bit should be LSB of test_data
        expected_data = test_data;
        
        // Sample MOSI during transmission
        for (bit_idx = 0; bit_idx < 8; bit_idx++) begin
            // Wait for clock edge to sample
            @(negedge clk);
            
            // Calculate expected bit (LSB first)
            expected_bit = expected_data[0];
            
            // Check MOSI matches expected bit
            if (mosi !== expected_bit) begin
                $fatal(1, "FAIL: [REQ_12] %s - MOSI mismatch at bit %0d: expected %b, got %b", 
                       test_name, bit_idx, expected_bit, mosi);
            end
            
            // Shift for next bit
            expected_data = expected_data >> 1;
        end
        
        // Wait for transmission to complete
        wait_for_idle();
        
        // After transmission, SS high, MOSI should be high
        if (mosi !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_12] %s - MOSI should be high after transmission when SS is deasserted", test_name);
        end
        
        test_count++;
        $display("INFO: [REQ_12] %s - LSB first check passed", test_name);
    end
    
    // Task to check MOSI with different SPI modes
    task check_mosi_modes(input [1:0] test_mode, input [7:0] test_data, input string test_name);
        logic [7:0] expected_data;
        logic expected_bit;
        integer bit_idx;
        
        // Reset DUT
        reset_dut();
        
        // Configure for MSB first, specified mode
        lsbfirst = 0;
        mode = test_mode;
        prescaller = 3'b001;
        
        // Write data to start transmission
        write_data(test_data);
        
        // Wait for ss to go low (transmission starts)
        wait(ss == 0);
        
        // Check that MOSI reflects internal signal during transmission
        expected_data = test_data;
        
        // Sample MOSI during transmission
        for (bit_idx = 0; bit_idx < 8; bit_idx++) begin
            // Wait for clock edge to sample
            @(negedge clk);
            
            // Calculate expected bit (MSB first)
            expected_bit = expected_data[7];
            
            // Check MOSI matches expected bit
            if (mosi !== expected_bit) begin
                $fatal(1, "FAIL: [REQ_12] %s - MOSI mismatch at bit %0d: expected %b, got %b", 
                       test_name, bit_idx, expected_bit, mosi);
            end
            
            // Shift for next bit
            expected_data = expected_data << 1;
        end
        
        // Wait for transmission to complete
        wait_for_idle();
        
        // After transmission, SS high, MOSI should be high
        if (mosi !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_12] %s - MOSI should be high after transmission when SS is deasserted", test_name);
        end
        
        test_count++;
        $display("INFO: [REQ_12] %s - Mode %02b check passed", test_name, test_mode);
    end
    
    // Task to check MOSI with different prescaler values
    task check_mosi_prescaler(input [2:0] test_prescaler, input [7:0] test_data, input string test_name);
        logic [7:0] expected_data;
        logic expected_bit;
        integer bit_idx;
        
        // Reset DUT
        reset_dut();
        
        // Configure for MSB first, mode 0, specified prescaler
        lsbfirst = 0;
        mode = 2'b00;
        prescaller = test_prescaler;
        
        // Write data to start transmission
        write_data(test_data);
        
        // Wait for ss to go low (transmission starts)
        wait(ss == 0);
        
        // Check that MOSI reflects internal signal during transmission
        expected_data = test_data;
        
        // Sample MOSI during transmission
        for (bit_idx = 0; bit_idx < 8; bit_idx++) begin
            // Wait for clock edge to sample
            @(negedge clk);
            
            // Calculate expected bit (MSB first)
            expected_bit = expected_data[7];
            
            // Check MOSI matches expected bit
            if (mosi !== expected_bit) begin
                $fatal(1, "FAIL: [REQ_12] %s - MOSI mismatch at bit %0d: expected %b, got %b", 
                       test_name, bit_idx, expected_bit, mosi);
            end
            
            // Shift for next bit
            expected_data = expected_data << 1;
        end
        
        // Wait for transmission to complete
        wait_for_idle();
        
        // After transmission, SS high, MOSI should be high
        if (mosi !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_12] %s - MOSI should be high after transmission when SS is deasserted", test_name);
        end
        
        test_count++;
        $display("INFO: [REQ_12] %s - Prescaler %03b check passed", test_name, test_prescaler);
    end
    
    // Main test sequence
    initial begin
        // Initialize signals
        rst = 0;
        wr = 0;
        rd = 0;
        data = 8'h00;
        prescaller = 3'b000;
        lsbfirst = 0;
        mode = 2'b00;
        miso = 0;
        res_senderr = 0;
        
        // Wait for initial reset
        @(negedge clk);
        
        // Test 1: SS high - MOSI should be high after reset
        reset_dut();
        if (mosi !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_12] MOSI should be high after reset when SS is deasserted");
        end
        test_count++;
        $display("INFO: [REQ_12] Reset state - MOSI high check passed");
        
        // Test 2: SS high - MOSI should be high when idle
        // Write data and complete transmission, then check MOSI
        check_mosi_ss_high(8'hA5, "SS high after transmission");
        
        // Test 3: SS low - MOSI should reflect internal signal during transmission
        check_mosi_ss_low(8'hA5, "SS low MSB first");
        
        // Test 4: SS low with different data pattern
        check_mosi_ss_low(8'h5A, "SS low MSB first alternate data");
        
        // Test 5: SS low with all zeros
        check_mosi_ss_low(8'h00, "SS low all zeros");
        
        // Test 6: SS low with all ones
        check_mosi_ss_low(8'hFF, "SS low all ones");
        
        // Test 7: LSB first mode
        check_mosi_lsb_first(8'hA5, "LSB first");
        
        // Test 8: Different SPI modes
        check_mosi_modes(2'b01, 8'hA5, "Mode 1");
        check_mosi_modes(2'b10, 8'hA5, "Mode 2");
        check_mosi_modes(2'b11, 8'hA5, "Mode 3");
        
        // Test 9: Different prescaler values
        check_mosi_prescaler(3'b000, 8'hA5, "Prescaler 0");
        check_mosi_prescaler(3'b010, 8'hA5, "Prescaler 2");
        check_mosi_prescaler(3'b100, 8'hA5, "Prescaler 4");
        check_mosi_prescaler(3'b111, 8'hA5, "Prescaler 7");
        
        // Test 10: Verify MOSI stays high after multiple transactions
        reset_dut();
        write_data(8'hA5);
        wait_for_idle();
        write_data(8'h5A);
        wait_for_idle();
        
        // Check MOSI is high after multiple transactions
        if (mosi !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_12] MOSI should be high after multiple transactions when SS is deasserted");
        end
        test_count++;
        $display("INFO: [REQ_12] Multiple transactions - MOSI high check passed");
        
        // Test 11: Verify MOSI behavior with immediate back-to-back writes
        reset_dut();
        write_data(8'hA5);
        wait_for_idle();
        
        // Immediately write again
        write_data(8'h3C);
        wait_for_idle();
        
        if (mosi !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_12] MOSI should be high after back-to-back transactions");
        end
        test_count++;
        $display("INFO: [REQ_12] Back-to-back transactions - MOSI high check passed");
        
        // Test 12: Verify MOSI during idle with no data
        reset_dut();
        repeat(10) @(negedge clk);
        
        if (mosi !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_12] MOSI should be high when idle with no data");
        end
        test_count++;
        $display("INFO: [REQ_12] Idle state - MOSI high check passed");
        
        // All tests passed
        $display("PASS: [REQ_12]");
        $finish;
    end
    
    // Monitor for unexpected failures
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_12] Testbench timeout - simulation did not complete");
    end

endmodule
