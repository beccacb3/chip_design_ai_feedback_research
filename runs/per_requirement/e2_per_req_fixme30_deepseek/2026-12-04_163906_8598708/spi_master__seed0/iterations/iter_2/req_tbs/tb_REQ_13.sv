`timescale 1ns/1ps

module tb_REQ_13;
    // DUT interface signals
    logic clk;
    logic rst;
    wire [7:0] data;  // Changed to wire for inout port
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
    
    // Testbench control
    integer test_count = 0;
    
    // Bidirectional data bus control
    assign data = (wr) ? data_drive : 8'hzz;
    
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
    initial clk = 0;
    always #5 clk = ~clk;
    
    // Task to reset DUT
    task reset_dut;
        rst = 1;
        wr = 0;
        rd = 0;
        data_drive = 8'h00;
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
        data_drive = write_val;
        wr = 1;
        @(negedge clk);
        wr = 0;
        data_drive = 8'hzz;
    endtask
    
    // Task to wait for transmission completion
    task wait_for_transmission;
        integer wait_count;
        logic transmission_done;
        wait_count = 0;
        transmission_done = 0;
        
        // Wait for busy state to complete
        while (wait_count < 200 && !transmission_done) begin
            @(negedge clk);
            if (buffempty && !ss) begin
                // Check if transmission is done
                if (charreceived) begin
                    transmission_done = 1;
                end
            end
            wait_count = wait_count + 1;
        end
        
        // Add settling time after transmission
        @(negedge clk);
        @(negedge clk);
    endtask
    
    // Task to check charreceived behavior
    task check_charreceived(input string scenario, input logic expected_value);
        @(negedge clk);
        if (charreceived !== expected_value) begin
            $fatal(1, "FAIL: [REQ_13] %s - charreceived = %b, expected %b", 
                   scenario, charreceived, expected_value);
        end
        test_count = test_count + 1;
    endtask
    
    // Task to read received data
    task read_data;
        @(negedge clk);
        rd = 1;
        @(negedge clk);
        rd = 0;
        @(negedge clk);
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        reset_dut();
        
        // Test 1: No char pending after reset
        check_charreceived("no_char_pending_after_reset", 1'b0);
        
        // Test 2: No char pending when buffer empty and no transmission
        prescaller = 3'b001;
        lsbfirst = 0;
        mode = 2'b00;
        check_charreceived("no_char_pending_idle", 1'b0);
        
        // Test 3: Char pending after transmission completes
        // Write data to start transmission
        write_data(8'hA5);
        
        // Wait for transmission to complete
        wait_for_transmission();
        
        // Check charreceived is high (pending character)
        check_charreceived("char_pending_after_transmission", 1'b1);
        
        // Test 4: Read the received data to clear charreceived
        read_data();
        
        // Check charreceived is low after read
        check_charreceived("no_char_pending_after_read", 1'b0);
        
        // Test 5: Multiple transmissions - char pending after each
        // First transmission
        write_data(8'h3C);
        wait_for_transmission();
        check_charreceived("char_pending_first_transmission", 1'b1);
        
        // Read to clear
        read_data();
        check_charreceived("no_char_pending_after_first_read", 1'b0);
        
        // Second transmission
        write_data(8'h5A);
        wait_for_transmission();
        check_charreceived("char_pending_second_transmission", 1'b1);
        
        // Read to clear
        read_data();
        check_charreceived("no_char_pending_after_second_read", 1'b0);
        
        // Test 6: Verify charreceived toggles correctly with different modes
        // Test with mode 1
        mode = 2'b01;
        write_data(8'hF0);
        wait_for_transmission();
        check_charreceived("char_pending_mode1", 1'b1);
        
        read_data();
        check_charreceived("no_char_pending_mode1_after_read", 1'b0);
        
        // Test with mode 2
        mode = 2'b10;
        write_data(8'h0F);
        wait_for_transmission();
        check_charreceived("char_pending_mode2", 1'b1);
        
        read_data();
        check_charreceived("no_char_pending_mode2_after_read", 1'b0);
        
        // Test with mode 3
        mode = 2'b11;
        write_data(8'h55);
        wait_for_transmission();
        check_charreceived("char_pending_mode3", 1'b1);
        
        read_data();
        check_charreceived("no_char_pending_mode3_after_read", 1'b0);
        
        // Test 7: LSB first mode
        mode = 2'b00;
        lsbfirst = 1;
        write_data(8'hAA);
        wait_for_transmission();
        check_charreceived("char_pending_lsb_first", 1'b1);
        
        read_data();
        check_charreceived("no_char_pending_lsb_first_after_read", 1'b0);
        
        // Test 8: Different prescaler values
        lsbfirst = 0;
        prescaller = 3'b010;
        write_data(8'h11);
        wait_for_transmission();
        check_charreceived("char_pending_prescaler2", 1'b1);
        
        read_data();
        check_charreceived("no_char_pending_prescaler2_after_read", 1'b0);
        
        prescaller = 3'b100;
        write_data(8'h22);
        wait_for_transmission();
        check_charreceived("char_pending_prescaler4", 1'b1);
        
        read_data();
        check_charreceived("no_char_pending_prescaler4_after_read", 1'b0);
        
        // Test 9: Verify charreceived stays low during transmission
        write_data(8'h33);
        // Check during transmission (should be low)
        @(negedge clk);
        if (charreceived !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_13] charreceived high during transmission");
        end
        test_count = test_count + 1;
        
        wait_for_transmission();
        check_charreceived("char_pending_after_transmission_9", 1'b1);
        
        // Test 10: Reset clears charreceived
        @(negedge clk);
        rst = 1;
        @(negedge clk);
        rst = 0;
        check_charreceived("no_char_pending_after_reset_10", 1'b0);
        
        // All tests passed
        $display("PASS: [REQ_13]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_13] Testbench timeout");
    end

endmodule
