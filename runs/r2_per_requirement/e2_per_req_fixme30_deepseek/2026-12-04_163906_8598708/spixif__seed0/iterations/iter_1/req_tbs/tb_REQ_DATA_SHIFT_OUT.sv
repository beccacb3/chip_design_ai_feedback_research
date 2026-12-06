`timescale 1ns/1ps

module tb_REQ_DATA_SHIFT_OUT;
    // DUT signals
    logic Rst, Clk, LSB, DAV, MISO;
    logic [1:0] Mode;
    logic [2:0] Rate;
    logic [8:0] TD;
    logic FRE, FWE;
    logic [7:0] RD;
    logic SS, SCK, MOSI;
    
    // Clock generation
    initial Clk = 0;
    always #5 Clk = ~Clk;
    
    // DUT instantiation
    SPIxIF dut (
        .Rst(Rst),
        .Clk(Clk),
        .LSB(LSB),
        .Mode(Mode),
        .Rate(Rate),
        .DAV(DAV),
        .FRE(FRE),
        .TD(TD),
        .FWE(FWE),
        .RD(RD),
        .SS(SS),
        .SCK(SCK),
        .MOSI(MOSI),
        .MISO(MISO)
    );
    
    // Task to reset DUT
    task reset_dut();
        begin
            Rst = 1;
            DAV = 0;
            TD = 9'b0;
            MISO = 0;
            LSB = 0;
            Mode = 2'b00;
            Rate = 3'b000;
            @(posedge Clk);
            #1;
            Rst = 0;
            @(posedge Clk);
            #1;
        end
    endtask
    
    // Task to wait for SS to go low (start of transmission)
    task wait_for_ss_low();
        begin
            wait(SS == 0);
            #1;
        end
    endtask
    
    // Task to wait for SS to go high (end of transmission)
    task wait_for_ss_high();
        begin
            wait(SS == 1);
            #1;
        end
    endtask
    
    // Task to check MOSI during transmission
    // bit_index: 0-7 for data bits, 8 for TD[8] (first bit sent)
    // expected_bit: expected value on MOSI
    task check_mosi_bit(input integer bit_index, input logic expected_bit, input string scenario);
        begin
            // Wait for the appropriate clock edge based on mode
            // For Mode 0 (CPOL=0, CPHA=0), data is sampled on posedge SCK
            // MOSI is updated on posedge SCK, so sample after posedge
            @(posedge SCK);
            #2; // Small delay to allow output to settle
            if (MOSI !== expected_bit) begin
                $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] %s: MOSI mismatch at bit %0d. Expected %b, got %b", 
                       scenario, bit_index, expected_bit, MOSI);
            end
        end
    endtask
    
    // Task to check first bit (driven when SS goes low, before first SCK edge)
    task check_first_bit(input logic expected_bit, input string scenario);
        begin
            #2; // Small delay after SS goes low
            if (MOSI !== expected_bit) begin
                $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] %s: MOSI mismatch at first bit. Expected %b, got %b", 
                       scenario, expected_bit, MOSI);
            end
        end
    endtask
    
    // Test 1: LSB-first shift
    task test_lsb_first_shift();
        begin
            logic [8:0] test_data;
            integer i;
            
            $display("Starting LSB-first shift test");
            reset_dut();
            
            // Configure for LSB-first, Mode 0 (CPOL=0, CPHA=0)
            LSB = 1;
            Mode = 2'b00;
            Rate = 3'b001; // Slow enough to observe
            
            // Test data: 9'b101100101
            test_data = 9'b101100101;
            TD = test_data;
            DAV = 1;
            
            // Wait for transmission to start
            @(posedge Clk);
            #1;
            DAV = 0;
            
            wait_for_ss_low();
            
            // Check first bit (TD[0] for LSB-first) - driven when SS goes low
            check_first_bit(test_data[0], "lsb_first_shift");
            
            // Check remaining bits
            for (i = 1; i < 9; i++) begin
                check_mosi_bit(i, test_data[i], "lsb_first_shift");
            end
            
            wait_for_ss_high();
            $display("LSB-first shift test completed");
        end
    endtask
    
    // Test 2: MSB-first shift
    task test_msb_first_shift();
        begin
            logic [8:0] test_data;
            integer i;
            
            $display("Starting MSB-first shift test");
            reset_dut();
            
            // Configure for MSB-first, Mode 0
            LSB = 0;
            Mode = 2'b00;
            Rate = 3'b001;
            
            // Test data: 9'b110010101
            test_data = 9'b110010101;
            TD = test_data;
            DAV = 1;
            
            @(posedge Clk);
            #1;
            DAV = 0;
            
            wait_for_ss_low();
            
            // Check first bit (TD[8] for MSB-first) - driven when SS goes low
            check_first_bit(test_data[8], "msb_first_shift");
            
            // Check remaining bits
            for (i = 1; i < 9; i++) begin
                check_mosi_bit(i, test_data[8-i], "msb_first_shift");
            end
            
            wait_for_ss_high();
            $display("MSB-first shift test completed");
        end
    endtask
    
    // Test 3: MOSI LSB output with specific pattern
    task test_mosi_lsb_output();
        begin
            logic [8:0] test_data;
            integer i;
            
            $display("Starting MOSI LSB output test");
            reset_dut();
            
            LSB = 1;
            Mode = 2'b00;
            Rate = 3'b001;
            
            // Test pattern: 9'b101010101
            test_data = 9'b101010101;
            TD = test_data;
            DAV = 1;
            
            @(posedge Clk);
            #1;
            DAV = 0;
            
            wait_for_ss_low();
            
            // Check first bit
            check_first_bit(test_data[0], "mosi_lsb_output");
            
            // Check remaining bits in LSB order
            for (i = 1; i < 9; i++) begin
                check_mosi_bit(i, test_data[i], "mosi_lsb_output");
            end
            
            wait_for_ss_high();
            $display("MOSI LSB output test completed");
        end
    endtask
    
    // Test 4: MOSI MSB output with specific pattern
    task test_mosi_msb_output();
        begin
            logic [8:0] test_data;
            integer i;
            
            $display("Starting MOSI MSB output test");
            reset_dut();
            
            LSB = 0;
            Mode = 2'b00;
            Rate = 3'b001;
            
            // Test pattern: 9'b011001100
            test_data = 9'b011001100;
            TD = test_data;
            DAV = 1;
            
            @(posedge Clk);
            #1;
            DAV = 0;
            
            wait_for_ss_low();
            
            // Check first bit
            check_first_bit(test_data[8], "mosi_msb_output");
            
            // Check remaining bits in MSB order
            for (i = 1; i < 9; i++) begin
                check_mosi_bit(i, test_data[8-i], "mosi_msb_output");
            end
            
            wait_for_ss_high();
            $display("MOSI MSB output test completed");
        end
    endtask
    
    // Test 5: MOSI LSB zero pattern
    task test_mosi_lsb_zero();
        begin
            logic [8:0] test_data;
            integer i;
            
            $display("Starting MOSI LSB zero test");
            reset_dut();
            
            LSB = 1;
            Mode = 2'b00;
            Rate = 3'b001;
            
            // All zeros
            test_data = 9'b000000000;
            TD = test_data;
            DAV = 1;
            
            @(posedge Clk);
            #1;
            DAV = 0;
            
            wait_for_ss_low();
            
            // Check first bit
            check_first_bit(1'b0, "mosi_lsb_zero");
            
            // Check all remaining bits are zero
            for (i = 1; i < 9; i++) begin
                check_mosi_bit(i, 1'b0, "mosi_lsb_zero");
            end
            
            wait_for_ss_high();
            $display("MOSI LSB zero test completed");
        end
    endtask
    
    // Test 6: MOSI MSB zero pattern
    task test_mosi_msb_zero();
        begin
            logic [8:0] test_data;
            integer i;
            
            $display("Starting MOSI MSB zero test");
            reset_dut();
            
            LSB = 0;
            Mode = 2'b00;
            Rate = 3'b001;
            
            // All zeros
            test_data = 9'b000000000;
            TD = test_data;
            DAV = 1;
            
            @(posedge Clk);
            #1;
            DAV = 0;
            
            wait_for_ss_low();
            
            // Check first bit
            check_first_bit(1'b0, "mosi_msb_zero");
            
            // Check all remaining bits are zero
            for (i = 1; i < 9; i++) begin
                check_mosi_bit(i, 1'b0, "mosi_msb_zero");
            end
            
            wait_for_ss_high();
            $display("MOSI MSB zero test completed");
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        Rst = 0;
        DAV = 0;
        TD = 9'b0;
        MISO = 0;
        LSB = 0;
        Mode = 2'b00;
        Rate = 3'b000;
        
        // Run all tests
        test_lsb_first_shift();
        test_msb_first_shift();
        test_mosi_lsb_output();
        test_mosi_msb_output();
        test_mosi_lsb_zero();
        test_mosi_msb_zero();
        
        // All tests passed
        $display("PASS: [REQ_DATA_SHIFT_OUT]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] Testbench timeout");
    end

endmodule
