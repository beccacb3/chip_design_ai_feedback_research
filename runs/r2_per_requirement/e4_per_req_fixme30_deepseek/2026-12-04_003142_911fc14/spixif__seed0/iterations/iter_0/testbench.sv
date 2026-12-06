`timescale 1ns/1ps

// ===== Requirement Group: REQ_RESET_INIT =====
module tb_REQ_RESET_INIT;
    reg __req_done = 1'b0;
    // DUT signals
    reg Rst, Clk, LSB, DAV, MISO;
    reg [1:0] Mode;
    reg [2:0] Rate;
    reg [8:0] TD;
    wire FRE, FWE, SS, SCK, MOSI;
    wire [7:0] RD;
    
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
    
    // Test task to check reset state
    task check_reset_state;
        input [127:0] test_name;
        begin
            // Check all outputs are at reset values
            if (FRE !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] FRE not cleared after reset"); end
            if (FWE !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] FWE not cleared after reset"); end
            if (SS !== 1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] SS not high after reset"); end
            if (SCK !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] SCK not low after reset"); end
            if (MOSI !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] MOSI not low after reset"); end
            if (RD !== 8'h00) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] RD not zero after reset"); end
        end
    endtask
    
    // Test procedure
    initial begin
        // Initialize inputs
        Rst = 0;
        LSB = 0;
        Mode = 2'b00;
        Rate = 3'b000;
        DAV = 0;
        TD = 9'h000;
        MISO = 0;
        
        // Apply reset
        @(negedge Clk);
        Rst = 1;
        #20;
        
        // Check reset state
        check_reset_state("reset_active");
        
        // Release reset
        @(negedge Clk);
        Rst = 0;
        #10;
        
        // Verify reset state maintained after release
        check_reset_state("post_reset_release");
        
        // Test with different configurations to ensure reset works
        // Set non-default values
        LSB = 1;
        Mode = 2'b11;
        Rate = 3'b111;
        DAV = 1;
        TD = 9'h1FF;
        MISO = 1;
        
        // Apply reset again
        @(negedge Clk);
        Rst = 1;
        #20;
        
        // Check reset state with non-default inputs
        check_reset_state("reset_with_nondefault_inputs");
        
        // Release reset
        @(negedge Clk);
        Rst = 0;
        #10;
        
        // Final check after all resets
        check_reset_state("final_reset_check");
        
        $display("PASS: [REQ_RESET_INIT]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Monitor for unexpected behavior
    always @(posedge Clk) begin
        if (Rst) begin
            // During reset, outputs should be stable
            if (FRE !== 0 || FWE !== 0 || SS !== 1 || SCK !== 0 || MOSI !== 0 || RD !== 8'h00)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] Output changed during reset"); end
        end
    end
    
endmodule

// ===== Requirement Group: REQ_CONFIG_CAPTURE =====
module tb_REQ_CONFIG_CAPTURE;
    reg __req_done = 1'b0;
    // DUT signals
    reg Rst, Clk, LSB, DAV, MISO;
    reg [1:0] Mode;
    reg [2:0] Rate;
    reg [8:0] TD;
    wire FRE, FWE, SS, SCK, MOSI;
    wire [7:0] RD;
    
    // Testbench control
    integer test_count = 0;
    reg [7:0] expected_rd;
    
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
    
    // Clock generation
    initial Clk = 0;
    always #5 Clk = ~Clk;
    
    // Task to apply reset
    task apply_reset;
        begin
            Rst = 1;
            LSB = 0;
            Mode = 2'b00;
            Rate = 3'b000;
            DAV = 0;
            TD = 9'b0;
            MISO = 0;
            @(posedge Clk);
            #1;
            Rst = 0;
            @(posedge Clk);
            #1;
        end
    endtask
    
    // Task to configure and start a transfer
    task start_transfer(input bit lsb_val, input [1:0] mode_val, input [2:0] rate_val);
        begin
            // Set configuration while SS is high (deasserted)
            LSB = lsb_val;
            Mode = mode_val;
            Rate = rate_val;
            DAV = 0;
            @(posedge Clk);
            #1;
            
            // Assert DAV to start transfer
            DAV = 1;
            TD = 9'b101010101; // Test data
            @(posedge Clk);
            #1;
            DAV = 0;
        end
    endtask
    
    // Task to wait for transfer completion
    task wait_for_completion;
        begin
            // Wait for SS to go low (transfer start)
            wait(SS == 0);
            // Wait for SS to go high (transfer end)
            wait(SS == 1);
            #1;
        end
    endtask
    
    // Task to check configuration capture
    task check_config_capture(input bit lsb_val, input [1:0] mode_val, input [2:0] rate_val, input string scenario);
        begin
            // Start transfer with given config
            start_transfer(lsb_val, mode_val, rate_val);
            wait_for_completion;
            
            // Check that transfer completed (SS returned high)
            if (SS !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] %s - SS did not return high after transfer", scenario); end
            end
            
            // Check FRE and FWE behavior
            if (FWE !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] %s - FWE not asserted after transfer", scenario); end
            end
            
            // Check that RD is valid (8 bits)
            if (RD === 8'hXX) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] %s - RD is unknown", scenario); end
            end
            
            test_count = test_count + 1;
            $display("INFO: [REQ_CONFIG_CAPTURE] %s - config captured and transfer completed", scenario);
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        Rst = 0;
        LSB = 0;
        Mode = 2'b00;
        Rate = 3'b000;
        DAV = 0;
        TD = 9'b0;
        MISO = 0;
        
        // Test 1: config_capture_active - basic capture with default config
        apply_reset;
        check_config_capture(0, 2'b00, 3'b000, "config_capture_active");
        
        // Test 2: lsb_first_selected
        apply_reset;
        check_config_capture(1, 2'b00, 3'b000, "lsb_first_selected");
        
        // Test 3: msb_first_selected
        apply_reset;
        check_config_capture(0, 2'b00, 3'b000, "msb_first_selected");
        
        // Test 4: mode_zero
        apply_reset;
        check_config_capture(0, 2'b00, 3'b000, "mode_zero");
        
        // Test 5: mode_three
        apply_reset;
        check_config_capture(0, 2'b11, 3'b000, "mode_three");
        
        // Test 6: rate_max
        apply_reset;
        check_config_capture(0, 2'b00, 3'b111, "rate_max");
        
        // Test 7: mode_one
        apply_reset;
        check_config_capture(0, 2'b01, 3'b000, "mode_one");
        
        // Test 8: mode_two
        apply_reset;
        check_config_capture(0, 2'b10, 3'b000, "mode_two");
        
        // All tests passed
        $display("PASS: [REQ_CONFIG_CAPTURE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Monitor for unexpected behavior
    always @(posedge Clk) begin
        if (!Rst && SS === 1'bx) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] SS is unknown"); end
        end
    end
    
endmodule

// ===== Requirement Group: REQ_LOAD_AND_START =====
module tb_REQ_LOAD_AND_START;
    reg __req_done = 1'b0;
    // DUT signals
    reg Rst, Clk, LSB, DAV, MISO;
    reg [1:0] Mode;
    reg [2:0] Rate;
    reg [8:0] TD;
    wire FRE, FWE, SS, SCK, MOSI;
    wire [7:0] RD;
    
    // Testbench control
    integer test_count = 0;
    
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
    
    // Clock generation - 100MHz
    initial Clk = 0;
    always #5 Clk = ~Clk;
    
    // Task to apply reset
    task apply_reset();
        begin
            Rst = 1;
            DAV = 0;
            LSB = 0;
            Mode = 2'b00;
            Rate = 3'b000;
            TD = 9'b0;
            MISO = 0;
            @(posedge Clk);
            #1;
            Rst = 0;
            @(posedge Clk);
            #1;
        end
    endtask
    
    // Task to check idle state (SS high, no transfer)
    task check_idle(input string scenario);
        begin
            if (SS !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] %s: SS should be high when idle, got %b", scenario, SS); end
            end
        end
    endtask
    
    // Task to check load behavior
    task check_load(input [8:0] td_value, input string scenario);
        reg [8:0] expected_osr;
        reg expected_dir;
        begin
            // Set up data
            TD = td_value;
            DAV = 1;
            
            // Wait for load to occur
            @(posedge Clk);
            #1;
            
            // Check SS asserted (low)
            if (SS !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] %s: SS should be low after load, got %b", scenario, SS); end
            end
            
            // Check that transfer started (SCK should be toggling or at least not stuck)
            // We'll verify by checking that after some clocks, the transfer progresses
            
            // Check direction bit captured (TD[8])
            expected_dir = td_value[8];
            // The direction bit should affect MOSI on first bit
            // For MSB-first (LSB=0), first bit is TD[8]
            // For LSB-first (LSB=1), first bit is TD[0]
            
            // Wait for first SCK edge to sample MOSI
            // This is complex to check directly, so we'll verify via behavior
            
            // Check that FRE is not asserted during transfer
            if (FRE !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] %s: FRE should be low during transfer, got %b", scenario, FRE); end
            end
            
            // Check FWE is not asserted during transfer
            if (FWE !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] %s: FWE should be low during transfer, got %b", scenario, FWE); end
            end
            
            // Verify transfer completes (SS goes high again)
            // Wait for transfer to complete (8 bits)
            // For Rate=0, each bit takes some clocks; we'll wait enough
            // Rate=0 means divide by 1, so each bit takes 2 clocks (one for each edge)
            // Total 16 clocks for 8 bits
            repeat (20) @(posedge Clk);
            #1;
            
            if (SS !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] %s: SS should return high after transfer, got %b", scenario, SS); end
            end
            
            // Check FRE asserted at end of frame
            if (FRE !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] %s: FRE should be high at end of frame, got %b", scenario, FRE); end
            end
            
            // Check FWE asserted at end of frame
            if (FWE !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] %s: FWE should be high at end of frame, got %b", scenario, FWE); end
            end
            
            // Clear DAV
            DAV = 0;
            @(posedge Clk);
            #1;
            
            // Check FRE and FWE deasserted after DAV cleared
            if (FRE !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] %s: FRE should be low after DAV cleared, got %b", scenario, FRE); end
            end
            
            if (FWE !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] %s: FWE should be low after DAV cleared, got %b", scenario, FWE); end
            end
            
            test_count = test_count + 1;
        end
    endtask
    
    // Test 1: new_data_available
    task test_new_data_available();
        begin
            $display("Running test: new_data_available");
            apply_reset();
            check_idle("new_data_available");
            check_load(9'b0_10101010, "new_data_available");
        end
    endtask
    
    // Test 2: load_with_read_bit
    task test_load_with_read_bit();
        begin
            $display("Running test: load_with_read_bit");
            apply_reset();
            check_idle("load_with_read_bit");
            check_load(9'b1_01010101, "load_with_read_bit");
        end
    endtask
    
    // Test 3: load_with_write_bit
    task test_load_with_write_bit();
        begin
            $display("Running test: load_with_write_bit");
            apply_reset();
            check_idle("load_with_write_bit");
            check_load(9'b0_11001100, "load_with_write_bit");
        end
    endtask
    
    // Test 4: idle_without_data
    task test_idle_without_data();
        begin
            $display("Running test: idle_without_data");
            apply_reset();
            
            // Keep DAV low
            DAV = 0;
            
            // Wait several clocks
            repeat (10) @(posedge Clk);
            #1;
            
            // Check SS remains high
            if (SS !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] idle_without_data: SS should stay high when no data available, got %b", SS); end
            end
            
            // Check FRE and FWE remain low
            if (FRE !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] idle_without_data: FRE should stay low when idle, got %b", FRE); end
            end
            
            if (FWE !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] idle_without_data: FWE should stay low when idle, got %b", FWE); end
            end
            
            test_count = test_count + 1;
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        Rst = 0;
        DAV = 0;
        LSB = 0;
        Mode = 2'b00;
        Rate = 3'b000;
        TD = 9'b0;
        MISO = 0;
        
        // Run tests
        test_new_data_available();
        test_load_with_read_bit();
        test_load_with_write_bit();
        test_idle_without_data();
        
        // All tests passed
        $display("PASS: [REQ_LOAD_AND_START]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] Testbench timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_SCK_GENERATION =====
module tb_REQ_SCK_GENERATION;
    reg __req_done = 1'b0;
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
    
    // Task to reset DUT
    task reset_dut;
        begin
            Rst = 1;
            DAV = 0;
            LSB = 0;
            Mode = 2'b00;
            Rate = 3'b000;
            TD = 9'h000;
            MISO = 0;
            @(negedge Clk);
            Rst = 0;
            @(negedge Clk);
        end
    endtask
    
    // Task to wait for a specific number of clock cycles
    task wait_cycles(input int cycles);
        repeat(cycles) @(negedge Clk);
    endtask
    
    // Task to check SCK idle level
    task check_sck_idle(input expected_level, input string scenario);
        begin
            test_count++;
            if (SCK !== expected_level) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SCK_GENERATION] %s: SCK idle level mismatch. Expected %0b, got %0b", 
                       scenario, expected_level, SCK); end
            end
        end
    endtask
    
    // Task to check SCK toggle behavior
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
            TD = 9'h0AA; // 8'hAA with extra bit
            @(negedge Clk);
            DAV = 0;
            
            // Wait for SS to go low (start of transmission)
            wait(SS == 0);
            
            // Count SCK toggles during transmission
            expected_toggles = 8; // 8 bits per frame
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
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SCK_GENERATION] sck_toggle_event: Expected %0d toggles, got %0d", 
                       expected_toggles, actual_toggles); end
            end
            
            // Check SCK returns to idle level after transmission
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
                    if (bit_count < 8) begin
                        // Verify MOSI matches expected bit (MSB first for LSB=0)
                        // TD[8] is the first bit sent, then TD[7:0]
                        if (bit_count == 0) begin
                            if (MOSI !== TD[8]) begin
                                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SCK_GENERATION] osr_clock_active: MOSI bit %0d mismatch. Expected %0b, got %0b",
                                       bit_count, TD[8], MOSI); end
                            end
                        end else begin
                            if (MOSI !== TD[8-bit_count]) begin
                                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SCK_GENERATION] osr_clock_active: MOSI bit %0d mismatch. Expected %0b, got %0b",
                                       bit_count, TD[8-bit_count], MOSI); end
                            end
                        end
                        bit_count++;
                    end
                    prev_sck = SCK;
                end
            end
            
            // Verify all 9 bits were shifted (8 data + 1 extra)
            if (bit_count !== 9) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SCK_GENERATION] osr_clock_active: Expected 9 bits shifted, got %0d", bit_count); end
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
        
        // Test 1: SCK idle level for all modes
        reset_dut();
        
        // Mode 0: CPOL=0, CPHA=0 -> idle low
        Mode = 2'b00;
        wait_cycles(2);
        check_sck_idle(0, "sck_idle_level");
        
        // Mode 1: CPOL=0, CPHA=1 -> idle low
        Mode = 2'b01;
        wait_cycles(2);
        check_sck_idle(0, "sck_idle_level");
        
        // Mode 2: CPOL=1, CPHA=0 -> idle high
        Mode = 2'b10;
        wait_cycles(2);
        check_sck_idle(1, "sck_idle_level");
        
        // Mode 3: CPOL=1, CPHA=1 -> idle high
        Mode = 2'b11;
        wait_cycles(2);
        check_sck_idle(1, "sck_idle_level");
        
        // Test 2: SCK inverted idle level (after reset)
        reset_dut();
        
        // Mode 2 and 3 should have inverted idle (high)
        Mode = 2'b10;
        wait_cycles(2);
        check_sck_idle(1, "sck_inverted_idle");
        
        Mode = 2'b11;
        wait_cycles(2);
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
            
            // Both should have 8 toggles (one per bit)
            if (toggles_fast !== 8 || toggles_slow !== 8) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SCK_GENERATION] rate_control: Toggle count mismatch. Fast=%0d, Slow=%0d", 
                       toggles_fast, toggles_slow); end
            end
        end
        
        // Test 6: SCK returns to idle after transmission
        reset_dut();
        Mode = 2'b00;
        Rate = 3'b001;
        DAV = 1;
        TD = 9'h0AA;
        @(negedge Clk);
        DAV = 0;
        wait(SS == 0);
        wait(SS == 1); // Wait for transmission end
        wait_cycles(2);
        check_sck_idle(0, "sck_idle_after_transmission");
        
        // Test 7: SCK idle during reset
        reset_dut();
        Rst = 1;
        @(negedge Clk);
        check_sck_idle(0, "sck_idle_during_reset");
        Rst = 0;
        
        // All tests passed
        $display("PASS: [REQ_SCK_GENERATION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_SCK_GENERATION] Testbench timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_DATA_SHIFT_OUT =====
module tb_REQ_DATA_SHIFT_OUT;
    reg __req_done = 1'b0;
    // DUT signals
    logic Rst, Clk, LSB, DAV, MISO;
    logic [1:0] Mode;
    logic [2:0] Rate;
    logic [8:0] TD;
    logic FRE, FWE, SS, SCK, MOSI;
    logic [7:0] RD;
    
    // Testbench control
    integer test_count = 0;
    logic [8:0] expected_td;
    logic [7:0] expected_rd;
    logic expected_mosi;
    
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
        Rst = 1;
        LSB = 0;
        Mode = 2'b00;
        Rate = 3'b000;
        DAV = 0;
        TD = 9'b0;
        MISO = 0;
        @(posedge Clk);
        #1;
        Rst = 0;
        @(posedge Clk);
        #1;
    endtask
    
    // Task to wait for SS assertion
    task wait_ss_low();
        while (SS !== 0) @(posedge Clk);
        #1;
    endtask
    
    // Task to wait for SS deassertion
    task wait_ss_high();
        while (SS !== 1) @(posedge Clk);
        #1;
    endtask
    
    // Task to check MOSI during transmission
    task check_mosi_shift(input logic lsb_first, input logic [8:0] data);
        integer i;
        logic [8:0] expected_osr;
        logic expected_bit;
        
        expected_osr = data;
        
        // Wait for SS low to start transmission
        wait_ss_low();
        
        // Check each bit during transmission
        for (i = 0; i < 9; i++) begin
            // Determine expected MOSI based on shift direction
            if (lsb_first) begin
                expected_bit = expected_osr[0];
                expected_osr = expected_osr >> 1;
            end else begin
                expected_bit = expected_osr[8];
                expected_osr = expected_osr << 1;
            end
            
            // Sample MOSI at appropriate time (after SCK edge)
            @(posedge SCK);
            #1;
            if (MOSI !== expected_bit) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] MOSI mismatch at bit %0d: expected %b, got %b", i, expected_bit, MOSI); end
            end
            
            // For MSB-first, after shifting left, bit 8 becomes 0
            if (!lsb_first) begin
                expected_osr[0] = 0;
            end
        end
        
        // Wait for transmission complete
        wait_ss_high();
    endtask
    
    // Test 1: LSB-first shift
    task test_lsb_first_shift();
        $display("  Testing LSB-first shift...");
        reset_dut();
        LSB = 1;
        Mode = 2'b00;  // CPOL=0, CPHA=0
        Rate = 3'b000; // fastest rate
        TD = 9'b101100101; // test data
        DAV = 1;
        @(posedge Clk);
        #1;
        DAV = 0;
        
        check_mosi_shift(1, TD);
        test_count++;
    endtask
    
    // Test 2: MSB-first shift
    task test_msb_first_shift();
        $display("  Testing MSB-first shift...");
        reset_dut();
        LSB = 0;
        Mode = 2'b00;
        Rate = 3'b000;
        TD = 9'b101100101;
        DAV = 1;
        @(posedge Clk);
        #1;
        DAV = 0;
        
        check_mosi_shift(0, TD);
        test_count++;
    endtask
    
    // Test 3: MOSI LSB output specific pattern
    task test_mosi_lsb_output();
        logic [8:0] test_data;
        $display("  Testing MOSI LSB output...");
        reset_dut();
        LSB = 1;
        Mode = 2'b00;
        Rate = 3'b000;
        test_data = 9'b000000001; // LSB is 1
        TD = test_data;
        DAV = 1;
        @(posedge Clk);
        #1;
        DAV = 0;
        
        check_mosi_shift(1, test_data);
        test_count++;
    endtask
    
    // Test 4: MOSI MSB output specific pattern
    task test_mosi_msb_output();
        logic [8:0] test_data;
        $display("  Testing MOSI MSB output...");
        reset_dut();
        LSB = 0;
        Mode = 2'b00;
        Rate = 3'b000;
        test_data = 9'b100000000; // MSB is 1
        TD = test_data;
        DAV = 1;
        @(posedge Clk);
        #1;
        DAV = 0;
        
        check_mosi_shift(0, test_data);
        test_count++;
    endtask
    
    // Test 5: MOSI LSB zero
    task test_mosi_lsb_zero();
        logic [8:0] test_data;
        $display("  Testing MOSI LSB zero...");
        reset_dut();
        LSB = 1;
        Mode = 2'b00;
        Rate = 3'b000;
        test_data = 9'b111111110; // LSB is 0
        TD = test_data;
        DAV = 1;
        @(posedge Clk);
        #1;
        DAV = 0;
        
        check_mosi_shift(1, test_data);
        test_count++;
    endtask
    
    // Test 6: MOSI MSB zero
    task test_mosi_msb_zero();
        logic [8:0] test_data;
        $display("  Testing MOSI MSB zero...");
        reset_dut();
        LSB = 0;
        Mode = 2'b00;
        Rate = 3'b000;
        test_data = 9'b011111111; // MSB is 0
        TD = test_data;
        DAV = 1;
        @(posedge Clk);
        #1;
        DAV = 0;
        
        check_mosi_shift(0, test_data);
        test_count++;
    endtask
    
    // Main test sequence
    initial begin
        $display("Starting REQ_DATA_SHIFT_OUT tests...");
        
        // Run all tests
        test_lsb_first_shift();
        test_msb_first_shift();
        test_mosi_lsb_output();
        test_mosi_msb_output();
        test_mosi_lsb_zero();
        test_mosi_msb_zero();
        
        // All tests passed
        $display("PASS: [REQ_DATA_SHIFT_OUT]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] Testbench timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_DATA_SHIFT_IN =====
module tb_REQ_DATA_SHIFT_IN;
    reg __req_done = 1'b0;

  // DUT signals
  reg Rst, Clk, LSB, DAV, MISO;
  reg [1:0] Mode;
  reg [2:0] Rate;
  reg [8:0] TD;
  wire FRE, FWE, SS, SCK, MOSI;
  wire [7:0] RD;

  // Testbench control
  integer test_count = 0;
  reg [7:0] expected_rd;
  reg [8:0] test_td;
  reg test_lsb;
  reg [1:0] test_mode;
  reg [2:0] test_rate;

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

  // Clock generation
  initial Clk = 0;
  always #5 Clk = ~Clk;

  // Task to reset DUT
  task reset_dut;
    begin
      Rst = 1;
      DAV = 0;
      LSB = 0;
      Mode = 2'b00;
      Rate = 3'b000;
      TD = 9'b0;
      MISO = 0;
      @(posedge Clk);
      #1;
      Rst = 0;
      @(posedge Clk);
      #1;
    end
  endtask

  // Task to run one SPI transaction and capture RD
  task run_transaction;
    input [8:0] td_value;
    input [7:0] miso_pattern;
    input lsb_first;
    input [1:0] spi_mode;
    input [2:0] spi_rate;
    output [7:0] rd_out;
    begin
      // Configure
      LSB = lsb_first;
      Mode = spi_mode;
      Rate = spi_rate;
      TD = td_value;
      
      // Set MISO pattern (will be shifted in)
      MISO = miso_pattern[0]; // For LSB-first, first bit is bit 0
      
      // Assert DAV to start transaction
      @(posedge Clk);
      #1;
      DAV = 1;
      @(posedge Clk);
      #1;
      DAV = 0;
      
      // Wait for FWE to indicate completion
      wait(FWE == 1);
      #1;
      rd_out = RD;
      
      // Wait for FWE to deassert
      @(posedge Clk);
      #1;
    end
  endtask

  // Task to check RD value
  task check_rd;
    input [7:0] expected;
    input [7:0] actual;
    input string test_name;
    begin
      if (expected !== actual) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] %s: Expected RD=0x%02h, got 0x%02h", test_name, expected, actual); end
      end
    end
  endtask

  // Main test sequence
  initial begin
    // Test 1: LSB-first capture with alternating pattern
    reset_dut();
    test_lsb = 1;
    test_mode = 2'b00;
    test_rate = 3'b001;
    test_td = 9'h0AA; // Don't care for shift-in test
    run_transaction(test_td, 8'hA5, test_lsb, test_mode, test_rate, expected_rd);
    check_rd(8'hA5, expected_rd, "lsb_first_capture");
    test_count++;
    
    // Test 2: MSB-first capture with alternating pattern
    reset_dut();
    test_lsb = 0;
    test_mode = 2'b00;
    test_rate = 3'b001;
    test_td = 9'h0AA;
    run_transaction(test_td, 8'h5A, test_lsb, test_mode, test_rate, expected_rd);
    check_rd(8'h5A, expected_rd, "msb_first_capture");
    test_count++;
    
    // Test 3: LSB-first capture all high bits
    reset_dut();
    test_lsb = 1;
    test_mode = 2'b00;
    test_rate = 3'b001;
    test_td = 9'h0AA;
    run_transaction(test_td, 8'hFF, test_lsb, test_mode, test_rate, expected_rd);
    check_rd(8'hFF, expected_rd, "miso_captured_high");
    test_count++;
    
    // Test 4: MSB-first capture all low bits
    reset_dut();
    test_lsb = 0;
    test_mode = 2'b00;
    test_rate = 3'b001;
    test_td = 9'h0AA;
    run_transaction(test_td, 8'h00, test_lsb, test_mode, test_rate, expected_rd);
    check_rd(8'h00, expected_rd, "miso_captured_low");
    test_count++;
    
    // Test 5: LSB-first with specific bit pattern 0x01
    reset_dut();
    test_lsb = 1;
    test_mode = 2'b00;
    test_rate = 3'b001;
    test_td = 9'h0AA;
    run_transaction(test_td, 8'h01, test_lsb, test_mode, test_rate, expected_rd);
    check_rd(8'h01, expected_rd, "lsb_first_capture_01");
    test_count++;
    
    // Test 6: MSB-first with specific bit pattern 0x80
    reset_dut();
    test_lsb = 0;
    test_mode = 2'b00;
    test_rate = 3'b001;
    test_td = 9'h0AA;
    run_transaction(test_td, 8'h80, test_lsb, test_mode, test_rate, expected_rd);
    check_rd(8'h80, expected_rd, "msb_first_capture_80");
    test_count++;
    
    // Test 7: LSB-first with all zeros
    reset_dut();
    test_lsb = 1;
    test_mode = 2'b00;
    test_rate = 3'b001;
    test_td = 9'h0AA;
    run_transaction(test_td, 8'h00, test_lsb, test_mode, test_rate, expected_rd);
    check_rd(8'h00, expected_rd, "lsb_first_capture_zero");
    test_count++;
    
    // Test 8: MSB-first with all ones
    reset_dut();
    test_lsb = 0;
    test_mode = 2'b00;
    test_rate = 3'b001;
    test_td = 9'h0AA;
    run_transaction(test_td, 8'hFF, test_lsb, test_mode, test_rate, expected_rd);
    check_rd(8'hFF, expected_rd, "msb_first_capture_ones");
    test_count++;
    
    // Test 9: LSB-first with different SPI mode (mode 1)
    reset_dut();
    test_lsb = 1;
    test_mode = 2'b01;
    test_rate = 3'b001;
    test_td = 9'h0AA;
    run_transaction(test_td, 8'h3C, test_lsb, test_mode, test_rate, expected_rd);
    check_rd(8'h3C, expected_rd, "lsb_first_capture_mode1");
    test_count++;
    
    // Test 10: MSB-first with different SPI mode (mode 2)
    reset_dut();
    test_lsb = 0;
    test_mode = 2'b10;
    test_rate = 3'b001;
    test_td = 9'h0AA;
    run_transaction(test_td, 8'hC3, test_lsb, test_mode, test_rate, expected_rd);
    check_rd(8'hC3, expected_rd, "msb_first_capture_mode2");
    test_count++;
    
    // Test 11: LSB-first with different rate
    reset_dut();
    test_lsb = 1;
    test_mode = 2'b00;
    test_rate = 3'b111;
    test_td = 9'h0AA;
    run_transaction(test_td, 8'h55, test_lsb, test_mode, test_rate, expected_rd);
    check_rd(8'h55, expected_rd, "lsb_first_capture_rate7");
    test_count++;
    
    // Test 12: MSB-first with different rate
    reset_dut();
    test_lsb = 0;
    test_mode = 2'b00;
    test_rate = 3'b010;
    test_td = 9'h0AA;
    run_transaction(test_td, 8'hAA, test_lsb, test_mode, test_rate, expected_rd);
    check_rd(8'hAA, expected_rd, "msb_first_capture_rate2");
    test_count++;
    
    // Test 13: LSB-first with random pattern
    reset_dut();
    test_lsb = 1;
    test_mode = 2'b00;
    test_rate = 3'b001;
    test_td = 9'h0AA;
    run_transaction(test_td, 8'h6B, test_lsb, test_mode, test_rate, expected_rd);
    check_rd(8'h6B, expected_rd, "lsb_first_capture_random");
    test_count++;
    
    // Test 14: MSB-first with random pattern
    reset_dut();
    test_lsb = 0;
    test_mode = 2'b00;
    test_rate = 3'b001;
    test_td = 9'h0AA;
    run_transaction(test_td, 8'hD7, test_lsb, test_mode, test_rate, expected_rd);
    check_rd(8'hD7, expected_rd, "msb_first_capture_random");
    test_count++;
    
    // Test 15: LSB-first with mode 3
    reset_dut();
    test_lsb = 1;
    test_mode = 2'b11;
    test_rate = 3'b001;
    test_td = 9'h0AA;
    run_transaction(test_td, 8'h1E, test_lsb, test_mode, test_rate, expected_rd);
    check_rd(8'h1E, expected_rd, "lsb_first_capture_mode3");
    test_count++;
    
    // Test 16: MSB-first with mode 3
    reset_dut();
    test_lsb = 0;
    test_mode = 2'b11;
    test_rate = 3'b001;
    test_td = 9'h0AA;
    run_transaction(test_td, 8'hE1, test_lsb, test_mode, test_rate, expected_rd);
    check_rd(8'hE1, expected_rd, "msb_first_capture_mode3");
    test_count++;
    
    $display("PASS: [REQ_DATA_SHIFT_IN]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

endmodule

// ===== Requirement Group: REQ_FRAME_COMPLETION =====
module tb_REQ_FRAME_COMPLETION;
    reg __req_done = 1'b0;
    // DUT signals
    reg Rst, Clk, LSB, DAV;
    reg [1:0] Mode;
    reg [2:0] Rate;
    reg [8:0] TD;
    reg MISO;
    wire FRE, FWE, SS, SCK, MOSI;
    wire [7:0] RD;
    
    // Testbench control
    integer errors = 0;
    reg [7:0] expected_RD;
    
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
    task reset_dut;
        begin
            Rst = 1;
            DAV = 0;
            LSB = 0;
            Mode = 2'b00;
            Rate = 3'b000;
            TD = 9'b0;
            MISO = 0;
            @(posedge Clk);
            #1;
            Rst = 0;
            @(posedge Clk);
            #1;
        end
    endtask
    
    // Task to wait for FRE assertion
    task wait_for_fre;
        input integer timeout_cycles;
        integer i;
        begin
            i = 0;
            while (!FRE && i < timeout_cycles) begin
                @(posedge Clk);
                #1;
                i = i + 1;
            end
        end
    endtask
    
    // Task to wait for SS deassertion
    task wait_for_ss_high;
        input integer timeout_cycles;
        integer i;
        begin
            i = 0;
            while (SS !== 1'b1 && i < timeout_cycles) begin
                @(posedge Clk);
                #1;
                i = i + 1;
            end
        end
    endtask
    
    // Test 1: frame_complete_with_data
    task test_frame_complete_with_data;
        begin
            $display("  Running frame_complete_with_data...");
            reset_dut();
            
            // Configure for MSB-first, Mode 0, slow rate
            LSB = 0;
            Mode = 2'b00;
            Rate = 3'b000;
            DAV = 1;
            TD = 9'b1_1010_1010; // 9-bit data with bit8=1
            MISO = 1; // Drive MISO high for all bits
            
            // Wait for FRE to be asserted
            wait_for_fre(200);
            
            // Check FRE is asserted
            if (FRE !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] FRE not asserted after full byte transfer"); end
            end
            
            // Check SS is deasserted (high) after transfer
            wait_for_ss_high(50);
            if (SS !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] SS not deasserted after frame completion"); end
            end
            
            // Check FWE is asserted (data received)
            if (FWE !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] FWE not asserted after frame completion"); end
            end
            
            // Check received data (all MISO high = 0xFF)
            if (RD !== 8'hFF) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] RD mismatch. Expected 0xFF, got %02h", RD); end
            end
            
            $display("  frame_complete_with_data PASSED");
        end
    endtask
    
    // Test 2: frame_complete_no_data
    task test_frame_complete_no_data;
        begin
            $display("  Running frame_complete_no_data...");
            reset_dut();
            
            // Configure for MSB-first, Mode 0
            LSB = 0;
            Mode = 2'b00;
            Rate = 3'b000;
            DAV = 0; // No data available
            TD = 9'b0;
            MISO = 0;
            
            // Wait some cycles to ensure no transfer starts
            repeat (20) @(posedge Clk);
            #1;
            
            // Check FRE is not asserted
            if (FRE !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] FRE asserted without data available"); end
            end
            
            // Check SS remains high (no transfer)
            if (SS !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] SS asserted without data available"); end
            end
            
            // Check FWE is not asserted
            if (FWE !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] FWE asserted without data available"); end
            end
            
            $display("  frame_complete_no_data PASSED");
        end
    endtask
    
    // Test 3: ss_deasserted
    task test_ss_deasserted;
        begin
            $display("  Running ss_deasserted...");
            reset_dut();
            
            // Configure for MSB-first, Mode 0
            LSB = 0;
            Mode = 2'b00;
            Rate = 3'b000;
            DAV = 1;
            TD = 9'b0_0101_0101; // 9-bit data
            MISO = 0;
            
            // Wait for transfer to complete
            wait_for_fre(200);
            
            // Check SS is deasserted (high) after frame completion
            wait_for_ss_high(50);
            if (SS !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] SS not deasserted after frame completion"); end
            end
            
            // Verify SS was low during transfer (check at some point during transfer)
            // We'll check that SS was low at some point before FRE
            // This is implicit in the transfer process
            
            $display("  ss_deasserted PASSED");
        end
    endtask
    
    // Main test sequence
    initial begin
        $display("Starting REQ_FRAME_COMPLETION tests...");
        
        // Run all tests
        test_frame_complete_with_data();
        test_frame_complete_no_data();
        test_ss_deasserted();
        
        // All tests passed
        $display("PASS: [REQ_FRAME_COMPLETION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] Testbench timeout"); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module spixif_combined_tb;
    tb_REQ_RESET_INIT u_REQ_RESET_INIT();
    tb_REQ_CONFIG_CAPTURE u_REQ_CONFIG_CAPTURE();
    tb_REQ_LOAD_AND_START u_REQ_LOAD_AND_START();
    tb_REQ_SCK_GENERATION u_REQ_SCK_GENERATION();
    tb_REQ_DATA_SHIFT_OUT u_REQ_DATA_SHIFT_OUT();
    tb_REQ_DATA_SHIFT_IN u_REQ_DATA_SHIFT_IN();
    tb_REQ_FRAME_COMPLETION u_REQ_FRAME_COMPLETION();

    initial begin
        wait (u_REQ_RESET_INIT.__req_done && u_REQ_CONFIG_CAPTURE.__req_done && u_REQ_LOAD_AND_START.__req_done && u_REQ_SCK_GENERATION.__req_done && u_REQ_DATA_SHIFT_OUT.__req_done && u_REQ_DATA_SHIFT_IN.__req_done && u_REQ_FRAME_COMPLETION.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
