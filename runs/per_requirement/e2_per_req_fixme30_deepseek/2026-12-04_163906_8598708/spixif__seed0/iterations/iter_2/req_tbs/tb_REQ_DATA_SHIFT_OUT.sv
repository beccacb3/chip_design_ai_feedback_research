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
    
    // Task to check MOSI after each SCK edge
    // bit_index: 0-8 for data bits
    // expected_bit: expected value on MOSI
    task check_mosi_bit(input integer bit_index, input logic expected_bit, input string scenario);
        begin
            // Wait for SCK edge (posedge for Mode 0)
            @(posedge SCK);
            #2; // Small delay to allow output to settle
            if (MOSI !== expected_bit) begin
                $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] %s: MOSI mismatch at bit %0d. Expected %b, got %b", 
                       scenario, bit_index, expected_bit, MOSI);
            end
        end
    endtask
    
    // Task to run a shift test
    // test_data: 9-bit data to transmit
    // lsb_first: 1 for LSB-first, 0 for MSB-first
    // scenario: scenario name for error messages
    task run_shift_test(input logic [8:0] test_data, input logic lsb_first, input string scenario);
        begin
            integer i;
            logic [8:0] expected_bit;
            
            reset_dut();
            
            // Configure for the test
            LSB = lsb_first;
            Mode = 2'b00;
            Rate = 3'b001;
            
            // Load data and start transmission
            TD = test_data;
            DAV = 1;
            
            @(posedge Clk);
            #1;
            DAV = 0;
            
            wait_for_ss_low();
            
            // Check all 9 bits after each SCK edge
            for (i = 0; i < 9; i++) begin
                if (lsb_first) begin
                    expected_bit = test_data[i];
                end else begin
                    expected_bit = test_data[8-i];
                end
                check_mosi_bit(i, expected_bit, scenario);
            end
            
            wait_for_ss_high();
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
        
        // Test 1: LSB-first shift with pattern
        $display("Starting LSB-first shift test");
        run_shift_test(9'b101100101, 1'b1, "lsb_first_shift");
        $display("LSB-first shift test completed");
        
        // Test 2: MSB-first shift with pattern
        $display("Starting MSB-first shift test");
        run_shift_test(9'b110010101, 1'b0, "msb_first_shift");
        $display("MSB-first shift test completed");
        
        // Test 3: MOSI LSB output with specific pattern
        $display("Starting MOSI LSB output test");
        run_shift_test(9'b101010101, 1'b1, "mosi_lsb_output");
        $display("MOSI LSB output test completed");
        
        // Test 4: MOSI MSB output with specific pattern
        $display("Starting MOSI MSB output test");
        run_shift_test(9'b011001100, 1'b0, "mosi_msb_output");
        $display("MOSI MSB output test completed");
        
        // Test 5: MOSI LSB zero pattern
        $display("Starting MOSI LSB zero test");
        run_shift_test(9'b000000000, 1'b1, "mosi_lsb_zero");
        $display("MOSI LSB zero test completed");
        
        // Test 6: MOSI MSB zero pattern
        $display("Starting MOSI MSB zero test");
        run_shift_test(9'b000000000, 1'b0, "mosi_msb_zero");
        $display("MOSI MSB zero test completed");
        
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
