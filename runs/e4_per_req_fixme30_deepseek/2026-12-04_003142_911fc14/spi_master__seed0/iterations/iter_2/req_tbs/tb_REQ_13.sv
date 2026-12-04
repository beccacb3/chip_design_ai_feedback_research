`timescale 1ns/1ps

module tb_REQ_13;
    // DUT interface signals
    logic clk;
    logic rst;
    wire [7:0] data;
    logic [7:0] data_drive;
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
    
    // Bidirectional data bus
    assign data = data_drive;
    
    // Testbench control
    integer test_count = 0;
    
    // DUT instantiation
    spi_master #(
        .WORD_LEN(8),
        .PRESCALLER_SIZE(8)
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
    
    // Clock generation - 100MHz
    initial clk = 0;
    always #5 clk = ~clk;
    
    // Task to initialize DUT
    task initialize_dut();
        rst = 1;
        wr = 0;
        rd = 0;
        data_drive = 8'h00;
        prescaller = 3'b000;
        lsbfirst = 0;
        mode = 2'b00;
        miso = 0;
        res_senderr = 0;
        #20;
        rst = 0;
        #20;
    endtask
    
    // Task to write data to DUT
    task write_data(input [7:0] write_val);
        @(negedge clk);
        data_drive = write_val;
        wr = 1;
        @(negedge clk);
        wr = 0;
        data_drive = 8'h00;
        #10;
    endtask
    
    // Task to wait for transmission completion
    task wait_for_transmission();
        // Wait for ss to go high and then wait for buffempty to be set
        wait(ss == 1'b1);
        // Wait for the DUT to fully return to idle state
        wait(buffempty == 1'b1);
        #20;
    endtask
    
    // Task to check charreceived behavior
    task check_charreceived(input string scenario, input logic expected_value);
        if (charreceived !== expected_value) begin
            $fatal(1, "FAIL: [REQ_13] %s - charreceived = %b, expected %b", 
                   scenario, charreceived, expected_value);
        end
        test_count = test_count + 1;
    endtask
    
    // Task to read data and clear charreceived
    task read_data();
        @(negedge clk);
        rd = 1;
        @(negedge clk);
        rd = 0;
        #10;
    endtask
    
    // Task to clear senderr
    task clear_senderr();
        @(negedge clk);
        res_senderr = 1;
        @(negedge clk);
        res_senderr = 0;
        #10;
    endtask
    
    // Main test sequence
    initial begin
        // Initialize
        initialize_dut();
        
        // Test 1: No char pending after reset
        check_charreceived("no_char_pending_after_reset", 1'b0);
        
        // Test 2: Char pending after write and transmission
        // Configure for simple SPI mode 0, MSB first
        prescaller = 3'b001;  // Divide by 2
        lsbfirst = 0;
        mode = 2'b00;
        
        // Write data and start transmission
        write_data(8'hA5);
        
        // Wait for transmission to complete
        wait_for_transmission();
        
        // Check charreceived is set (pending character)
        check_charreceived("char_pending_after_transmission", 1'b1);
        
        // Test 3: Read the received data to clear charreceived
        read_data();
        
        // Check charreceived is cleared after read
        check_charreceived("no_char_pending_after_read", 1'b0);
        
        // Test 4: Multiple transmissions - charreceived should toggle
        // Write another byte
        write_data(8'h5A);
        wait_for_transmission();
        
        // Check charreceived is set again
        check_charreceived("char_pending_second_transmission", 1'b1);
        
        // Test 5: Verify charreceived reflects XOR of internal flags
        // Read to clear
        read_data();
        
        // Check cleared
        check_charreceived("no_char_pending_after_second_read", 1'b0);
        
        // Test 6: Write without transmission (buffer full scenario)
        // First fill the buffer and complete transmission
        write_data(8'h01);
        wait_for_transmission();
        
        // Verify buffer is empty before testing full condition
        if (buffempty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_13] buffer not empty after transmission");
        end
        
        // Write first byte to fill buffer
        write_data(8'h02);
        
        // Wait for transmission to start (ss goes low)
        wait(ss == 1'b0);
        #10;
        
        // Try to write again while buffer is full (during transmission)
        @(negedge clk);
        data_drive = 8'h03;
        wr = 1;
        @(negedge clk);
        wr = 0;
        data_drive = 8'h00;
        #10;
        
        // Check senderr is set
        if (senderr !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_13] senderr not set on buffer full write");
        end
        
        // Check charreceived still reflects pending character
        check_charreceived("char_pending_with_senderr", 1'b1);
        
        // Clear senderr
        clear_senderr();
        
        // Wait for transmission to complete
        wait_for_transmission();
        
        // Read to clear charreceived
        read_data();
        
        // Check cleared
        check_charreceived("no_char_pending_after_clear", 1'b0);
        
        // Test 7: Verify charreceived toggles with each new character
        // Write and receive multiple characters
        for (int i = 0; i < 3; i++) begin
            write_data(8'h55);
            wait_for_transmission();
            
            // After each transmission, charreceived should be 1
            check_charreceived($sformatf("char_pending_iteration_%0d", i), 1'b1);
            
            // Read to clear
            read_data();
            
            // After read, charreceived should be 0
            check_charreceived($sformatf("no_char_pending_iteration_%0d", i), 1'b0);
        end
        
        // Test 8: Verify charreceived with different SPI modes
        // Test mode 1
        mode = 2'b01;
        write_data(8'h33);
        wait_for_transmission();
        check_charreceived("char_pending_mode1", 1'b1);
        
        read_data();
        check_charreceived("no_char_pending_mode1", 1'b0);
        
        // Test mode 2
        mode = 2'b10;
        write_data(8'hCC);
        wait_for_transmission();
        check_charreceived("char_pending_mode2", 1'b1);
        
        read_data();
        check_charreceived("no_char_pending_mode2", 1'b0);
        
        // Test mode 3
        mode = 2'b11;
        write_data(8'hF0);
        wait_for_transmission();
        check_charreceived("char_pending_mode3", 1'b1);
        
        read_data();
        check_charreceived("no_char_pending_mode3", 1'b0);
        
        // Test 9: Verify with LSB first
        lsbfirst = 1;
        mode = 2'b00;
        write_data(8'h0F);
        wait_for_transmission();
        check_charreceived("char_pending_lsb_first", 1'b1);
        
        read_data();
        check_charreceived("no_char_pending_lsb_first", 1'b0);
        
        // Test 10: Verify with different prescaler values
        prescaller = 3'b111;  // Maximum division
        write_data(8'hAA);
        wait_for_transmission();
        check_charreceived("char_pending_max_prescaler", 1'b1);
        
        read_data();
        check_charreceived("no_char_pending_max_prescaler", 1'b0);
        
        // Test 11: Verify charreceived remains stable during transmission
        // Start a transmission and check charreceived doesn't change mid-transmission
        prescaller = 3'b001;  // Reset to faster prescaler
        write_data(8'h11);
        
        // Wait a few clock cycles during transmission
        #30;
        
        // charreceived should still be 0 during transmission (no new char yet)
        check_charreceived("no_char_pending_during_transmission", 1'b0);
        
        // Complete the transmission
        wait_for_transmission();
        check_charreceived("char_pending_after_completion", 1'b1);
        
        // Clean up
        read_data();
        
        // Final check
        check_charreceived("final_no_char_pending", 1'b0);
        
        // All tests passed
        $display("PASS: [REQ_13]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #200000;
        $fatal(1, "FAIL: [REQ_13] Testbench timeout");
    end

endmodule
