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
    integer errors = 0;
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
    task reset_dut;
        begin
            Rst = 1;
            DAV = 0;
            LSB = 0;
            Mode = 2'b00;
            Rate = 3'b000;
            TD = 9'h000;
            MISO = 0;
            repeat(5) @(negedge Clk);
            Rst = 0;
            repeat(5) @(negedge Clk);
        end
    endtask
    
    // Task to wait for a specific number of clock cycles
    task wait_cycles(input int cycles);
        repeat(cycles) @(negedge Clk);
    endtask
    
    // Task to perform a complete transmission and return to idle
    task perform_transmission(input logic [1:0] mode, input logic [2:0] rate);
        begin
            Mode = mode;
            Rate = rate;
            LSB = 0;
            DAV = 1;
            TD = 9'h0AA;
            @(negedge Clk);
            DAV = 0;
            // Wait for transmission to complete
            wait(SS == 0);
            wait(SS == 1);
            // Allow SCK to settle to idle
            wait_cycles(5);
        end
    endtask
    
    // Task to check SCK idle level after a transmission
    task check_sck_idle(input expected_level, input string scenario);
        begin
            test_count++;
            if (SCK !== expected_level) begin
                $fatal(1, "FAIL: [REQ_SCK_GENERATION] %s: SCK idle level mismatch. Expected %0b, got %0b", 
                       scenario, expected_level, SCK);
            end
        end
    endtask
    
    // Task to check SCK toggle behavior during transmission
    task check_sck_toggle(input logic [1:0] mode, input logic [2:0] rate);
        reg [7:0] expected_toggles;
        reg [7:0] actual_toggles;
        reg prev_sck;
        integer i;
        begin
            // Configure and start transmission
            Mode = mode;
            Rate = rate;
            LSB = 0;
            DAV = 1;
            TD = 9'h0AA;
            @(negedge Clk);
            DAV = 0;
            
            // Wait for SS to go low (start of transmission)
            wait(SS == 0);
            
            // Count SCK toggles during transmission
            expected_toggles = 9; // 9 bits per frame (TD[8:0])
            actual_toggles = 0;
            prev_sck = SCK;
            
            // Wait for transmission to complete (SS goes high)
            while (SS == 0) begin
                @(posedge Clk);
                if (SCK !== prev_sck) begin
                    actual_toggles++;
                    prev_sck = SCK;
                end
            end
            
            // Check toggle count
            if (actual_toggles !== expected_toggles) begin
                $fatal(1, "FAIL: [REQ_SCK_GENERATION] sck_toggle_event: Expected %0d toggles, got %0d", 
                       expected_toggles, actual_toggles);
            end
            
            // Check SCK returns to idle level after transmission
            wait_cycles(5);
            if (mode[1] == 1) begin
                check_sck_idle(1, "sck_toggle_event");
            end else begin
                check_sck_idle(0, "sck_toggle_event");
            end
        end
    endtask
    
    // Task to check OSR clock enable behavior
    task check_osr_clock(input logic [1:0] mode);
        reg [7:0] bit_count;
        reg prev_sck;
        reg sck_expected;
        integer i;
        begin
            // Configure for test
            Mode = mode;
            Rate = 3'b001; // Use a moderate rate
            LSB = 0;
            DAV = 1;
            TD = 9'h0FF;
            @(negedge Clk);
            DAV = 0;
            
            // Wait for transmission start
            wait(SS == 0);
            
            // Monitor SCK and MOSI behavior
            bit_count = 0;
            prev_sck = SCK;
            
            // Sample at each SCK edge to verify data shifting
            while (SS == 0) begin
                @(posedge Clk);
                if (SCK !== prev_sck) begin
                    // SCK toggled - check MOSI changes appropriately
                    if (bit_count < 9) begin
                        // Verify MOSI matches expected bit (MSB first for LSB=0)
                        // TD[8] is the first bit sent, then TD[7:0]
                        if (bit_count == 0) begin
                            if (MOSI !== TD[8]) begin
                                $fatal(1, "FAIL: [REQ_SCK_GENERATION] osr_clock_active: MOSI bit %0d mismatch. Expected %0b, got %0b",
                                       bit_count, TD[8], MOSI);
                            end
                        end else begin
                            if (MOSI !== TD[8-bit_count]) begin
                                $fatal(1, "FAIL: [REQ_SCK_GENERATION] osr_clock_active: MOSI bit %0d mismatch. Expected %0b, got %0b",
                                       bit_count, TD[8-bit_count], MOSI);
                            end
                        end
                        bit_count++;
                    end
                    prev_sck = SCK;
                end
            end
            
            // Verify all 9 bits were shifted (8 data + 1 extra)
            if (bit_count !== 9) begin
                $fatal(1, "FAIL: [REQ_SCK_GENERATION] osr_clock_active: Expected 9 bits shifted, got %0d", bit_count);
            end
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
        
        // Test 1: SCK idle level for all modes (after transmission)
        reset_dut();
        
        // Mode 0: CPOL=0, CPHA=0 -> idle low
        perform_transmission(2'b00, 3'b001);
        check_sck_idle(0, "sck_idle_level");
        
        // Mode 1: CPOL=0, CPHA=1 -> idle low
        perform_transmission(2'b01, 3'b001);
        check_sck_idle(0, "sck_idle_level");
        
        // Mode 2: CPOL=1, CPHA=0 -> idle high
        perform_transmission(2'b10, 3'b001);
        check_sck_idle(1, "sck_idle_level");
        
        // Mode 3: CPOL=1, CPHA=1 -> idle high
        perform_transmission(2'b11, 3'b001);
        check_sck_idle(1, "sck_idle_level");
        
        // Test 2: SCK inverted idle level (after reset and transmission)
        reset_dut();
        
        // Mode 2 and 3 should have inverted idle (high)
        perform_transmission(2'b10, 3'b001);
        check_sck_idle(1, "sck_inverted_idle");
        
        perform_transmission(2'b11, 3'b001);
        check_sck_idle(1, "sck_inverted_idle");
        
        // Test 3: SCK toggle events for each mode
        reset_dut();
        check_sck_toggle(2'b00, 3'b001);
        
        reset_dut();
        check_sck_toggle(2'b01, 3'b001);
        
        reset_dut();
        check_sck_toggle(2'b10, 3'b001);
        
        reset_dut();
        check_sck_toggle(2'b11, 3'b001);
        
        // Test 4: OSR clock active (data shifting)
        reset_dut();
        check_osr_clock(2'b00);
        
        reset_dut();
        check_osr_clock(2'b01);
        
        reset_dut();
        check_osr_clock(2'b10);
        
        reset_dut();
        check_osr_clock(2'b11);
        
        // Test 5: Rate effect on SCK frequency
        reset_dut();
        begin
            reg [7:0] toggles_fast, toggles_slow;
            reg prev_sck;
            integer i;
            
            // Test with fast rate
            Mode = 2'b00;
            Rate = 3'b000; // Fastest
            DAV = 1;
            TD = 9'h0AA;
            @(negedge Clk);
            DAV = 0;
            wait(SS == 0);
            toggles_fast = 0;
            prev_sck = SCK;
            while (SS == 0) begin
                @(posedge Clk);
                if (SCK !== prev_sck) begin
                    toggles_fast++;
                    prev_sck = SCK;
                end
            end
            
            // Test with slow rate
            reset_dut();
            Mode = 2'b00;
            Rate = 3'b111; // Slowest
            DAV = 1;
            TD = 9'h0AA;
            @(negedge Clk);
            DAV = 0;
            wait(SS == 0);
            toggles_slow = 0;
            prev_sck = SCK;
            while (SS == 0) begin
                @(posedge Clk);
                if (SCK !== prev_sck) begin
                    toggles_slow++;
                    prev_sck = SCK;
                end
            end
            
            // Both should have 9 toggles (one per bit including extra bit)
            if (toggles_fast !== 9 || toggles_slow !== 9) begin
                $fatal(1, "FAIL: [REQ_SCK_GENERATION] rate_control: Toggle count mismatch. Fast=%0d, Slow=%0d", 
                       toggles_fast, toggles_slow);
            end
        end
        
        // Test 6: SCK returns to idle after transmission
        reset_dut();
        perform_transmission(2'b00, 3'b001);
        check_sck_idle(0, "sck_idle_after_transmission");
        
        // Test 7: SCK idle during reset
        reset_dut();
        Rst = 1;
        wait_cycles(5);
        check_sck_idle(0, "sck_idle_during_reset");
        Rst = 0;
        
        // All tests passed
        $display("PASS: [REQ_SCK_GENERATION]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #200000;
        $fatal(1, "FAIL: [REQ_SCK_GENERATION] Testbench timeout");
    end

endmodule
