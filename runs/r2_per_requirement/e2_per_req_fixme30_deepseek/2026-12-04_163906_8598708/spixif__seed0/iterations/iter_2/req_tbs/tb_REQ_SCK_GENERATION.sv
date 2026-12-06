`timescale 1ns/1ps

module tb_REQ_SCK_GENERATION;
    // DUT signals
    reg Rst, Clk, LSB, DAV, MISO;
    reg [1:0] Mode;
    reg [2:0] Rate;
    reg [8:0] TD;
    wire FRE, FWE, SS, SCK, MOSI;
    wire [7:0] RD;
    
    // Testbench control
    integer error_count = 0;
    integer test_count = 0;
    
    // Clock generation
    localparam CLK_PERIOD = 10;
    always #(CLK_PERIOD/2) Clk = ~Clk;
    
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
    
    // Task to reset DUT with proper settling time
    task reset_dut();
        begin
            Rst = 1;
            DAV = 0;
            LSB = 0;
            Mode = 2'b00;
            Rate = 3'b000;
            TD = 9'h000;
            MISO = 0;
            // Hold reset for multiple clock cycles
            repeat (4) @(negedge Clk);
            Rst = 0;
            // Wait for DUT to settle after reset release
            repeat (4) @(negedge Clk);
        end
    endtask
    
    // Task to check SCK idle level after reset
    task check_sck_idle(input logic expected_level, input string scenario);
        begin
            // Sample on posedge to ensure stable value
            @(posedge Clk);
            if (SCK !== expected_level) begin
                $fatal(1, "FAIL: [REQ_SCK_GENERATION] %s: SCK idle level mismatch. Expected %0b, got %0b", scenario, expected_level, SCK);
            end
            test_count = test_count + 1;
        end
    endtask
    
    // Task to check SCK toggle behavior
    task check_sck_toggle(input logic [1:0] mode, input logic [2:0] rate);
        logic prev_sck;
        integer toggle_count;
        integer expected_toggles;
        begin
            // Start transmission
            DAV = 1;
            TD = 9'h1FF; // All ones for easy tracking
            @(negedge Clk);
            DAV = 0;
            
            // Wait for SS to go low (start of transmission)
            wait(SS == 0);
            
            // Count SCK toggles for 8 bits
            toggle_count = 0;
            expected_toggles = 8;
            prev_sck = SCK;
            
            // Wait for transmission to complete (SS goes high)
            while (SS == 0) begin
                @(posedge Clk);
                if (SCK !== prev_sck) begin
                    toggle_count = toggle_count + 1;
                    prev_sck = SCK;
                end
            end
            
            if (toggle_count < expected_toggles) begin
                $fatal(1, "FAIL: [REQ_SCK_GENERATION] sck_toggle_event: Expected at least %0d SCK toggles, got %0d", expected_toggles, toggle_count);
            end
            test_count = test_count + 1;
        end
    endtask
    
    // Task to check OSR clock active (CE_OSR derived from SCK)
    task check_osr_clock_active(input logic [1:0] mode, input logic lsb_first);
        logic [7:0] expected_osr;
        integer bit_count;
        logic prev_sck;
        begin
            // Setup transmission
            LSB = lsb_first;
            DAV = 1;
            TD = 9'h0A5; // 1010_0101
            @(negedge Clk);
            DAV = 0;
            
            // Wait for SS low
            wait(SS == 0);
            
            // Check that OSR shifts correctly (indirectly verifies CE_OSR)
            expected_osr = 8'hA5;
            bit_count = 0;
            prev_sck = SCK;
            
            // Monitor MOSI during transmission
            while (SS == 0) begin
                @(posedge Clk);
                if (SCK !== prev_sck) begin
                    // SCK toggled - check if OSR shifted
                    if (bit_count < 8) begin
                        if (lsb_first) begin
                            // LSB-first: check LSB of expected_osr
                            if (MOSI !== expected_osr[0]) begin
                                $fatal(1, "FAIL: [REQ_SCK_GENERATION] osr_clock_active: MOSI bit %0d mismatch. Expected %0b, got %0b", 
                                       bit_count, expected_osr[0], MOSI);
                            end
                            expected_osr = {1'b0, expected_osr[7:1]};
                        end else begin
                            // MSB-first: check MSB of expected_osr
                            if (MOSI !== expected_osr[7]) begin
                                $fatal(1, "FAIL: [REQ_SCK_GENERATION] osr_clock_active: MOSI bit %0d mismatch. Expected %0b, got %0b", 
                                       bit_count, expected_osr[7], MOSI);
                            end
                            expected_osr = {expected_osr[6:0], 1'b0};
                        end
                        bit_count = bit_count + 1;
                    end
                    prev_sck = SCK;
                end
            end
            
            if (bit_count != 8) begin
                $fatal(1, "FAIL: [REQ_SCK_GENERATION] osr_clock_active: Expected 8 bits shifted, got %0d", bit_count);
            end
            test_count = test_count + 1;
        end
    endtask
    
    // Test 1: SCK idle level for all modes
    task test_sck_idle_level();
        begin
            // Mode 0: CPOL=0, CPHA=0 -> idle low
            reset_dut();
            Mode = 2'b00;
            @(negedge Clk);
            check_sck_idle(1'b0, "sck_idle_level");
            
            // Mode 1: CPOL=0, CPHA=1 -> idle low
            reset_dut();
            Mode = 2'b01;
            @(negedge Clk);
            check_sck_idle(1'b0, "sck_idle_level");
            
            // Mode 2: CPOL=1, CPHA=0 -> idle high
            reset_dut();
            Mode = 2'b10;
            @(negedge Clk);
            check_sck_idle(1'b1, "sck_idle_level");
            
            // Mode 3: CPOL=1, CPHA=1 -> idle high
            reset_dut();
            Mode = 2'b11;
            @(negedge Clk);
            check_sck_idle(1'b1, "sck_idle_level");
        end
    endtask
    
    // Test 2: SCK inverted idle level during transmission
    task test_sck_inverted_idle();
        begin
            // Mode 0: idle low, should toggle high during active phase
            reset_dut();
            Mode = 2'b00;
            Rate = 3'b000;
            DAV = 1;
            TD = 9'h0FF;
            @(negedge Clk);
            DAV = 0;
            
            wait(SS == 0);
            @(negedge Clk);
            if (SCK !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_SCK_GENERATION] sck_inverted_idle: SCK should be high during active phase for Mode 0");
            end
            test_count = test_count + 1;
            
            // Mode 2: idle high, should toggle low during active phase
            reset_dut();
            Mode = 2'b10;
            Rate = 3'b000;
            DAV = 1;
            TD = 9'h0FF;
            @(negedge Clk);
            DAV = 0;
            
            wait(SS == 0);
            @(negedge Clk);
            if (SCK !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_SCK_GENERATION] sck_inverted_idle: SCK should be low during active phase for Mode 2");
            end
            test_count = test_count + 1;
        end
    endtask
    
    // Test 3: SCK toggle events with different rates
    task test_sck_toggle_event();
        begin
            // Test with different rates
            reset_dut();
            Mode = 2'b00;
            Rate = 3'b000; // Fastest rate
            check_sck_toggle(Mode, Rate);
            
            reset_dut();
            Mode = 2'b01;
            Rate = 3'b001;
            check_sck_toggle(Mode, Rate);
            
            reset_dut();
            Mode = 2'b10;
            Rate = 3'b010;
            check_sck_toggle(Mode, Rate);
            
            reset_dut();
            Mode = 2'b11;
            Rate = 3'b011;
            check_sck_toggle(Mode, Rate);
        end
    endtask
    
    // Test 4: OSR clock active (CE_OSR derived from SCK)
    task test_osr_clock_active();
        begin
            // Test MSB-first
            reset_dut();
            Mode = 2'b00;
            Rate = 3'b000;
            check_osr_clock_active(Mode, 0);
            
            // Test LSB-first
            reset_dut();
            Mode = 2'b00;
            Rate = 3'b000;
            check_osr_clock_active(Mode, 1);
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        Clk = 0;
        Rst = 0;
        DAV = 0;
        LSB = 0;
        Mode = 2'b00;
        Rate = 3'b000;
        TD = 9'h000;
        MISO = 0;
        
        // Run tests
        test_sck_idle_level();
        test_sck_inverted_idle();
        test_sck_toggle_event();
        test_osr_clock_active();
        
        // Report results
        $display("PASS: [REQ_SCK_GENERATION]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #200000;
        $fatal(1, "FAIL: [REQ_SCK_GENERATION] Testbench timeout");
    end

endmodule
