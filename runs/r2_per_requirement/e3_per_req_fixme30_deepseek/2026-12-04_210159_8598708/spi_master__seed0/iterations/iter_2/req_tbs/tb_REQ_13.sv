`timescale 1ns/1ps

module tb_REQ_13;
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
    
    // Bidirectional data bus control
    logic [7:0] data_drive;
    logic data_enable;
    assign data = data_enable ? data_drive : 8'hzz;
    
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
    
    // Clock generation
    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end
    
    // Task to reset DUT
    task reset_dut();
        rst = 1;
        wr = 0;
        rd = 0;
        data_drive = 8'h00;
        data_enable = 0;
        prescaller = 3'b001;
        lsbfirst = 0;
        mode = 2'b00;
        miso = 0;
        res_senderr = 0;
        @(posedge clk);
        #1;
        rst = 0;
        @(posedge clk);
        #1;
    endtask
    
    // Task to write data to DUT
    task write_data(input [7:0] write_val);
        @(posedge clk);
        #1;
        data_drive = write_val;
        data_enable = 1;
        wr = 1;
        @(posedge clk);
        #1;
        wr = 0;
        data_enable = 0;
        data_drive = 8'h00;
    endtask
    
    // Task to read data from DUT
    task read_data();
        @(posedge clk);
        #1;
        rd = 1;
        @(posedge clk);
        #1;
        rd = 0;
    endtask
    
    // Task to wait for transmission completion
    // Wait for buffempty to go high (indicating buffer is empty after transmission)
    task wait_for_transmission();
        // Wait for buffempty to go low (data loaded)
        wait(buffempty == 1'b0);
        // Wait for buffempty to go high (transmission complete)
        wait(buffempty == 1'b1);
        // Small settling delay
        #2;
    endtask
    
    // Task to check charreceived after transmission
    task check_charreceived(input string scenario, input logic expected_value);
        if (charreceived !== expected_value) begin
            $fatal(1, "FAIL: [REQ_13] %s - charreceived = %b, expected %b", 
                   scenario, charreceived, expected_value);
        end
        test_count = test_count + 1;
    endtask
    
    // Test 1: No char pending (initial state after reset)
    initial begin
        reset_dut();
        // After reset, charreceived should be 0 (no pending char)
        check_charreceived("no_char_pending_after_reset", 1'b0);
    end
    
    // Test 2: Char pending after transmission
    initial begin
        // Wait for reset test to complete
        #20;
        
        // Configure for simple transmission
        prescaller = 3'b001;  // Fast clock
        lsbfirst = 0;         // MSB first
        mode = 2'b00;         // SPI mode 0
        
        // Write data to trigger transmission
        write_data(8'hA5);
        
        // Wait for transmission to complete
        wait_for_transmission();
        
        // After transmission, charreceived should be 1 (pending char)
        check_charreceived("char_pending_after_transmission", 1'b1);
    end
    
    // Test 3: No char pending after read
    initial begin
        // Wait for previous test
        #50;
        
        // Read the received character
        read_data();
        
        // After read, charreceived should be 0 (no pending char)
        check_charreceived("no_char_pending_after_read", 1'b0);
    end
    
    // Test 4: Multiple transmissions - char pending each time
    initial begin
        // Wait for previous test
        #50;
        
        // First transmission
        write_data(8'h3C);
        wait_for_transmission();
        check_charreceived("char_pending_first_transmission", 1'b1);
        
        // Read to clear
        read_data();
        check_charreceived("no_char_pending_after_first_read", 1'b0);
        
        // Second transmission
        write_data(8'hF0);
        wait_for_transmission();
        check_charreceived("char_pending_second_transmission", 1'b1);
        
        // Read to clear
        read_data();
        check_charreceived("no_char_pending_after_second_read", 1'b0);
    end
    
    // Test 5: Verify charreceived toggles correctly with different modes
    initial begin
        // Wait for previous test
        #50;
        
        // Test with different SPI modes
        mode = 2'b01;  // SPI mode 1
        write_data(8'h55);
        wait_for_transmission();
        check_charreceived("char_pending_mode1", 1'b1);
        
        read_data();
        check_charreceived("no_char_pending_mode1_after_read", 1'b0);
        
        mode = 2'b10;  // SPI mode 2
        write_data(8'hAA);
        wait_for_transmission();
        check_charreceived("char_pending_mode2", 1'b1);
        
        read_data();
        check_charreceived("no_char_pending_mode2_after_read", 1'b0);
        
        mode = 2'b11;  // SPI mode 3
        write_data(8'h0F);
        wait_for_transmission();
        check_charreceived("char_pending_mode3", 1'b1);
        
        read_data();
        check_charreceived("no_char_pending_mode3_after_read", 1'b0);
    end
    
    // Test 6: Verify with LSB first
    initial begin
        // Wait for previous test
        #50;
        
        lsbfirst = 1;  // LSB first
        mode = 2'b00;
        
        write_data(8'hC3);
        wait_for_transmission();
        check_charreceived("char_pending_lsb_first", 1'b1);
        
        read_data();
        check_charreceived("no_char_pending_lsb_first_after_read", 1'b0);
    end
    
    // Test 7: Verify charreceived remains 0 when no transmission occurs
    initial begin
        // Wait for previous test
        #50;
        
        // No transmission, just idle
        #20;
        check_charreceived("no_char_pending_idle", 1'b0);
    end
    
    // Test 8: Verify charreceived after reset during operation
    initial begin
        // Wait for previous test
        #50;
        
        // Start a transmission
        write_data(8'h12);
        
        // Reset during transmission
        #10;
        reset_dut();
        
        // After reset, charreceived should be 0
        check_charreceived("no_char_pending_after_reset_during_op", 1'b0);
    end
    
    // Final test completion
    initial begin
        // Wait for all tests to complete
        #200;
        
        $display("PASS: [REQ_13]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        $fatal(1, "FAIL: [REQ_13] Testbench timeout");
    end
    
endmodule
