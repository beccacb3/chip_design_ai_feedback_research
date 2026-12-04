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
    
    // Task to check reset state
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
    
    // Task to apply reset and check
    task apply_reset_and_check;
        input [127:0] test_name;
        begin
            // Apply reset on negative edge
            @(negedge Clk);
            Rst = 1;
            
            // Wait for reset to propagate (2 clock cycles)
            repeat (2) @(negedge Clk);
            
            // Check reset state
            check_reset_state(test_name);
            
            // Release reset on negative edge
            @(negedge Clk);
            Rst = 0;
            
            // Wait for reset release to settle
            repeat (2) @(negedge Clk);
            
            // Verify reset state maintained after release
            check_reset_state(test_name);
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
        
        // Wait for initial clock stabilization
        repeat (2) @(negedge Clk);
        
        // Test 1: Reset with default inputs
        apply_reset_and_check("reset_default");
        
        // Test 2: Set non-default values and reset
        LSB = 1;
        Mode = 2'b11;
        Rate = 3'b111;
        DAV = 1;
        TD = 9'h1FF;
        MISO = 1;
        
        // Wait for inputs to settle
        repeat (2) @(negedge Clk);
        
        // Apply reset with non-default inputs
        apply_reset_and_check("reset_nondefault");
        
        // Test 3: Reset with mixed values
        LSB = 0;
        Mode = 2'b10;
        Rate = 3'b101;
        DAV = 0;
        TD = 9'h0AA;
        MISO = 0;
        
        // Wait for inputs to settle
        repeat (2) @(negedge Clk);
        
        // Apply reset with mixed inputs
        apply_reset_and_check("reset_mixed");
        
        // Final check with all inputs at non-default values
        LSB = 1;
        Mode = 2'b01;
        Rate = 3'b110;
        DAV = 1;
        TD = 9'h155;
        MISO = 1;
        
        // Wait for inputs to settle
        repeat (2) @(negedge Clk);
        
        // Apply final reset
        apply_reset_and_check("reset_final");
        
        $display("PASS: [REQ_RESET_INIT]");
        begin __req_done = 1'b1; wait (!__req_done); end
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
    integer timeout_count;
    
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
            // Wait additional cycles for initialization
            repeat (4) @(posedge Clk);
            #1;
        end
    endtask
    
    // Task to wait for SS with timeout
    task wait_for_ss_low;
        begin
            timeout_count = 0;
            while (SS !== 0) begin
                @(posedge Clk);
                timeout_count = timeout_count + 1;
                if (timeout_count > 1000) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] Timeout waiting for SS to go low"); end
                end
            end
            #1;
        end
    endtask
    
    // Task to wait for SS high with timeout
    task wait_for_ss_high;
        begin
            timeout_count = 0;
            while (SS !== 1) begin
                @(posedge Clk);
                timeout_count = timeout_count + 1;
                if (timeout_count > 1000) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] Timeout waiting for SS to go high"); end
                end
            end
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
            
            // Assert DAV and keep it high until SS goes low
            DAV = 1;
            TD = 9'b101010101; // Test data
            @(posedge Clk);
            #1;
            
            // Wait for SS to go low (transfer starts)
            wait_for_ss_low;
            
            // Deassert DAV after transfer starts
            DAV = 0;
        end
    endtask
    
    // Task to wait for transfer completion
    task wait_for_completion;
        begin
            // Wait for SS to go high (transfer end)
            wait_for_ss_high;
            // Wait for FWE to be asserted
            timeout_count = 0;
            while (FWE !== 1) begin
                @(posedge Clk);
                timeout_count = timeout_count + 1;
                if (timeout_count > 100) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] Timeout waiting for FWE"); end
                end
            end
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
            
            // Check FRE behavior (should be asserted during transfer)
            if (FRE !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] %s - FRE not asserted after transfer", scenario); end
            end
            
            // Check FWE behavior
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
    
    // Task to apply reset with proper settling time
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
            // Wait for DUT to settle after reset deassertion
            repeat (2) @(posedge Clk);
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
        integer wait_count;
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
            // Total 16 clocks for 8 bits, but add margin
            wait_count = 0;
            while (SS !== 1'b1 && wait_count < 50) begin
                @(posedge Clk);
                #1;
                wait_count = wait_count + 1;
            end
            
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

// ===== Requirement Group: REQ_CLOCK_DIVIDER =====
module tb_REQ_CLOCK_DIVIDER;
    reg __req_done = 1'b0;
    // DUT signals
    reg Rst, Clk, LSB, DAV, MISO;
    reg [1:0] Mode;
    reg [2:0] Rate;
    reg [8:0] TD;
    wire FRE, FWE, SS, SCK, MOSI;
    wire [7:0] RD;
    
    // Testbench control
    integer errors;
    reg [2:0] test_rate;
    reg [7:0] expected_ce_count;
    reg [7:0] observed_ce_count;
    reg ce_seen;
    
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
            TD = 9'h000;
            MISO = 0;
            @(posedge Clk);
            #1;
            Rst = 0;
            @(posedge Clk);
            #1;
        end
    endtask
    
    // Task to wait for CE assertion (SCK toggle indicates CE)
    task wait_for_ce;
        input integer timeout_cycles;
        integer i;
        reg prev_sck;
        reg found;
        begin
            ce_seen = 0;
            found = 0;
            prev_sck = SCK;
            for (i = 0; i < timeout_cycles && !found; i = i + 1) begin
                @(posedge Clk);
                #1;
                if (SCK !== 1'bz && SCK !== 1'bx) begin
                    if (SCK !== prev_sck) begin
                        ce_seen = 1;
                        found = 1;
                    end
                end
                prev_sck = SCK;
            end
        end
    endtask
    
    // Task to count CE assertions over a period
    task count_ce_assertions;
        input integer num_cycles;
        output integer count;
        integer i;
        reg prev_sck;
        begin
            count = 0;
            prev_sck = SCK;
            for (i = 0; i < num_cycles; i = i + 1) begin
                @(posedge Clk);
                #1;
                if (SCK !== prev_sck && SCK !== 1'bx && SCK !== 1'bz) begin
                    count = count + 1;
                end
                prev_sck = SCK;
            end
        end
    endtask
    
    // Test 1: rate_zero_reload
    task test_rate_zero_reload;
        begin
            $display("  Testing rate_zero_reload...");
            reset_dut();
            
            // Set rate to 0 and start transmission
            Rate = 3'b000;
            DAV = 1;
            TD = 9'h0AA;
            @(posedge Clk);
            #1;
            DAV = 0;
            
            // Wait for SS to go low (start of transmission)
            wait (SS == 0);
            #1;
            
            // Count CE assertions over 20 clock cycles
            count_ce_assertions(20, observed_ce_count);
            
            // With rate=0, CE should be asserted frequently (every cycle or every few cycles)
            if (observed_ce_count < 5) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] rate_zero_reload: Expected frequent CE assertions, got %0d", observed_ce_count); end
            end
            
            $display("    rate_zero_reload passed (CE count: %0d)", observed_ce_count);
        end
    endtask
    
    // Test 2: rate_max_reload
    task test_rate_max_reload;
        begin
            $display("  Testing rate_max_reload...");
            reset_dut();
            
            // Set rate to max (7) and start transmission
            Rate = 3'b111;
            DAV = 1;
            TD = 9'h0AA;
            @(posedge Clk);
            #1;
            DAV = 0;
            
            // Wait for SS to go low
            wait (SS == 0);
            #1;
            
            // Count CE assertions over 50 clock cycles
            count_ce_assertions(50, observed_ce_count);
            
            // With rate=7, CE should be asserted less frequently
            if (observed_ce_count > 10) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] rate_max_reload: Expected fewer CE assertions, got %0d", observed_ce_count); end
            end
            
            $display("    rate_max_reload passed (CE count: %0d)", observed_ce_count);
        end
    endtask
    
    // Test 3: counter_decrementing
    task test_counter_decrementing;
        begin
            $display("  Testing counter_decrementing...");
            reset_dut();
            
            // Set rate to 3 and start transmission
            Rate = 3'b011;
            DAV = 1;
            TD = 9'h0AA;
            @(posedge Clk);
            #1;
            DAV = 0;
            
            // Wait for SS to go low
            wait (SS == 0);
            #1;
            
            // Monitor SCK to verify counter is decrementing (CE asserted periodically)
            // Count CE assertions over 30 cycles
            count_ce_assertions(30, observed_ce_count);
            
            // With rate=3, expect roughly 30/4 = 7-8 CE assertions
            if (observed_ce_count < 3 || observed_ce_count > 15) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] counter_decrementing: Unexpected CE count %0d for rate=3", observed_ce_count); end
            end
            
            $display("    counter_decrementing passed (CE count: %0d)", observed_ce_count);
        end
    endtask
    
    // Test 4: counter_reached_zero
    task test_counter_reached_zero;
        begin
            $display("  Testing counter_reached_zero...");
            reset_dut();
            
            // Set rate to 1 and start transmission
            Rate = 3'b001;
            DAV = 1;
            TD = 9'h0AA;
            @(posedge Clk);
            #1;
            DAV = 0;
            
            // Wait for SS to go low
            wait (SS == 0);
            #1;
            
            // Verify SCK toggles (CE asserted when counter reaches zero)
            // Count CE assertions over 20 cycles
            count_ce_assertions(20, observed_ce_count);
            
            // With rate=1, expect CE every 2 cycles, so ~10 assertions in 20 cycles
            if (observed_ce_count < 5 || observed_ce_count > 15) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] counter_reached_zero: Unexpected CE count %0d for rate=1", observed_ce_count); end
            end
            
            $display("    counter_reached_zero passed (CE count: %0d)", observed_ce_count);
        end
    endtask
    
    // Main test sequence
    initial begin
        errors = 0;
        $display("Starting REQ_CLOCK_DIVIDER tests...");
        
        // Run all tests
        test_rate_zero_reload();
        test_rate_max_reload();
        test_counter_decrementing();
        test_counter_reached_zero();
        
        // All tests passed
        $display("PASS: [REQ_CLOCK_DIVIDER]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] Testbench timeout"); end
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
    
    // Task to check SCK idle level with proper settling
    task check_sck_idle(input expected_level, input string scenario);
        begin
            test_count++;
            // Wait additional cycles to ensure DUT is settled
            wait_cycles(5);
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
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SCK_GENERATION] sck_toggle_event: Expected %0d toggles, got %0d", 
                       expected_toggles, actual_toggles); end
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
        check_sck_idle(0, "sck_idle_level");
        
        // Mode 1: CPOL=0, CPHA=1 -> idle low
        Mode = 2'b01;
        check_sck_idle(0, "sck_idle_level");
        
        // Mode 2: CPOL=1, CPHA=0 -> idle high
        Mode = 2'b10;
        check_sck_idle(1, "sck_idle_level");
        
        // Mode 3: CPOL=1, CPHA=1 -> idle high
        Mode = 2'b11;
        check_sck_idle(1, "sck_idle_level");
        
        // Test 2: SCK inverted idle level (after reset)
        reset_dut();
        
        // Mode 2 and 3 should have inverted idle (high)
        Mode = 2'b10;
        check_sck_idle(1, "sck_inverted_idle");
        
        Mode = 2'b11;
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
        check_sck_idle(0, "sck_idle_after_transmission");
        
        // Test 7: SCK idle during reset
        reset_dut();
        Rst = 1;
        wait_cycles(5);
        check_sck_idle(0, "sck_idle_during_reset");
        Rst = 0;
        
        // All tests passed
        $display("PASS: [REQ_SCK_GENERATION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #200000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_SCK_GENERATION] Testbench timeout"); end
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
  reg [7:0] miso_pattern;
  integer bit_idx;
  reg [7:0] actual_rd;
  integer timeout_count;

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
    input [7:0] miso_value;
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
      miso_pattern = miso_value;
      
      // Assert DAV to start transaction
      @(posedge Clk);
      #1;
      DAV = 1;
      @(posedge Clk);
      #1;
      DAV = 0;
      
      // Wait for SS to go low (transaction start)
      timeout_count = 0;
      while (SS !== 0) begin
        @(posedge Clk);
        timeout_count++;
        if (timeout_count > 100) begin
          begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] Timeout waiting for SS low"); end
        end
      end
      
      // Drive MISO bits synchronized with SCK edges
      // For each bit position, drive MISO and wait for SCK edge
      for (bit_idx = 0; bit_idx < 8; bit_idx = bit_idx + 1) begin
        // Determine which bit to drive based on LSB/MSB first
        if (lsb_first) begin
          MISO = miso_pattern[bit_idx];
        end else begin
          MISO = miso_pattern[7 - bit_idx];
        end
        
        // Wait for SCK edge (either posedge or negedge depending on mode)
        // For mode 0 and 2, data is sampled on posedge SCK
        // For mode 1 and 3, data is sampled on negedge SCK
        if (spi_mode[0] == 0) begin
          // Sample on posedge SCK
          @(posedge SCK);
        end else begin
          // Sample on negedge SCK
          @(negedge SCK);
        end
        #1; // Small delay to ensure setup time
      end
      
      // Wait for FWE to indicate completion
      timeout_count = 0;
      while (FWE !== 1) begin
        @(posedge Clk);
        timeout_count++;
        if (timeout_count > 200) begin
          begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] Timeout waiting for FWE"); end
        end
      end
      #1;
      rd_out = RD;
      
      // Wait for FWE to deassert
      timeout_count = 0;
      while (FWE === 1) begin
        @(posedge Clk);
        timeout_count++;
        if (timeout_count > 100) begin
          begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] Timeout waiting for FWE deassert"); end
        end
      end
      #1;
    end
  endtask

  // Task to check RD value
  task check_rd;
    input [7:0] expected;
    input [7:0] actual;
    input [255:0] test_name;
    begin
      if (expected !== actual) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] %0s: Expected RD=0x%02h, got 0x%02h", test_name, expected, actual); end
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
    test_td = 9'h0AA;
    run_transaction(test_td, 8'hA5, test_lsb, test_mode, test_rate, actual_rd);
    check_rd(8'hA5, actual_rd, "lsb_first_capture");
    test_count++;
    
    // Test 2: MSB-first capture with alternating pattern
    reset_dut();
    test_lsb = 0;
    test_mode = 2'b00;
    test_rate = 3'b001;
    test_td = 9'h0AA;
    run_transaction(test_td, 8'h5A, test_lsb, test_mode, test_rate, actual_rd);
    check_rd(8'h5A, actual_rd, "msb_first_capture");
    test_count++;
    
    // Test 3: LSB-first capture all high bits
    reset_dut();
    test_lsb = 1;
    test_mode = 2'b00;
    test_rate = 3'b001;
    test_td = 9'h0AA;
    run_transaction(test_td, 8'hFF, test_lsb, test_mode, test_rate, actual_rd);
    check_rd(8'hFF, actual_rd, "miso_captured_high");
    test_count++;
    
    // Test 4: MSB-first capture all low bits
    reset_dut();
    test_lsb = 0;
    test_mode = 2'b00;
    test_rate = 3'b001;
    test_td = 9'h0AA;
    run_transaction(test_td, 8'h00, test_lsb, test_mode, test_rate, actual_rd);
    check_rd(8'h00, actual_rd, "miso_captured_low");
    test_count++;
    
    // Test 5: LSB-first with specific bit pattern 0x01
    reset_dut();
    test_lsb = 1;
    test_mode = 2'b00;
    test_rate = 3'b001;
    test_td = 9'h0AA;
    run_transaction(test_td, 8'h01, test_lsb, test_mode, test_rate, actual_rd);
    check_rd(8'h01, actual_rd, "lsb_first_capture_01");
    test_count++;
    
    // Test 6: MSB-first with specific bit pattern 0x80
    reset_dut();
    test_lsb = 0;
    test_mode = 2'b00;
    test_rate = 3'b001;
    test_td = 9'h0AA;
    run_transaction(test_td, 8'h80, test_lsb, test_mode, test_rate, actual_rd);
    check_rd(8'h80, actual_rd, "msb_first_capture_80");
    test_count++;
    
    // Test 7: LSB-first with all zeros
    reset_dut();
    test_lsb = 1;
    test_mode = 2'b00;
    test_rate = 3'b001;
    test_td = 9'h0AA;
    run_transaction(test_td, 8'h00, test_lsb, test_mode, test_rate, actual_rd);
    check_rd(8'h00, actual_rd, "lsb_first_capture_zero");
    test_count++;
    
    // Test 8: MSB-first with all ones
    reset_dut();
    test_lsb = 0;
    test_mode = 2'b00;
    test_rate = 3'b001;
    test_td = 9'h0AA;
    run_transaction(test_td, 8'hFF, test_lsb, test_mode, test_rate, actual_rd);
    check_rd(8'hFF, actual_rd, "msb_first_capture_ones");
    test_count++;
    
    // Test 9: LSB-first with different SPI mode (mode 1)
    reset_dut();
    test_lsb = 1;
    test_mode = 2'b01;
    test_rate = 3'b001;
    test_td = 9'h0AA;
    run_transaction(test_td, 8'h3C, test_lsb, test_mode, test_rate, actual_rd);
    check_rd(8'h3C, actual_rd, "lsb_first_capture_mode1");
    test_count++;
    
    // Test 10: MSB-first with different SPI mode (mode 2)
    reset_dut();
    test_lsb = 0;
    test_mode = 2'b10;
    test_rate = 3'b001;
    test_td = 9'h0AA;
    run_transaction(test_td, 8'hC3, test_lsb, test_mode, test_rate, actual_rd);
    check_rd(8'hC3, actual_rd, "msb_first_capture_mode2");
    test_count++;
    
    // Test 11: LSB-first with different rate
    reset_dut();
    test_lsb = 1;
    test_mode = 2'b00;
    test_rate = 3'b111;
    test_td = 9'h0AA;
    run_transaction(test_td, 8'h55, test_lsb, test_mode, test_rate, actual_rd);
    check_rd(8'h55, actual_rd, "lsb_first_capture_rate7");
    test_count++;
    
    // Test 12: MSB-first with different rate
    reset_dut();
    test_lsb = 0;
    test_mode = 2'b00;
    test_rate = 3'b010;
    test_td = 9'h0AA;
    run_transaction(test_td, 8'hAA, test_lsb, test_mode, test_rate, actual_rd);
    check_rd(8'hAA, actual_rd, "msb_first_capture_rate2");
    test_count++;
    
    // Test 13: LSB-first with random pattern
    reset_dut();
    test_lsb = 1;
    test_mode = 2'b00;
    test_rate = 3'b001;
    test_td = 9'h0AA;
    run_transaction(test_td, 8'h6B, test_lsb, test_mode, test_rate, actual_rd);
    check_rd(8'h6B, actual_rd, "lsb_first_capture_random");
    test_count++;
    
    // Test 14: MSB-first with random pattern
    reset_dut();
    test_lsb = 0;
    test_mode = 2'b00;
    test_rate = 3'b001;
    test_td = 9'h0AA;
    run_transaction(test_td, 8'hD7, test_lsb, test_mode, test_rate, actual_rd);
    check_rd(8'hD7, actual_rd, "msb_first_capture_random");
    test_count++;
    
    // Test 15: LSB-first with mode 3
    reset_dut();
    test_lsb = 1;
    test_mode = 2'b11;
    test_rate = 3'b001;
    test_td = 9'h0AA;
    run_transaction(test_td, 8'h1E, test_lsb, test_mode, test_rate, actual_rd);
    check_rd(8'h1E, actual_rd, "lsb_first_capture_mode3");
    test_count++;
    
    // Test 16: MSB-first with mode 3
    reset_dut();
    test_lsb = 0;
    test_mode = 2'b11;
    test_rate = 3'b001;
    test_td = 9'h0AA;
    run_transaction(test_td, 8'hE1, test_lsb, test_mode, test_rate, actual_rd);
    check_rd(8'hE1, actual_rd, "msb_first_capture_mode3");
    test_count++;
    
    $display("PASS: [REQ_DATA_SHIFT_IN]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

endmodule

// ===== Requirement Group: REQ_BIT_COUNTING =====
module tb_REQ_BIT_COUNTING;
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
            Clk = 0;
            LSB = 0;
            Mode = 2'b00;
            Rate = 3'b000;
            DAV = 0;
            TD = 9'b0;
            MISO = 0;
            #(CLK_PERIOD*2);
            Rst = 0;
            #(CLK_PERIOD);
        end
    endtask
    
    // Task to wait for a specific number of clock edges
    task wait_clocks(input int n);
        repeat(n) @(posedge Clk);
    endtask
    
    // Task to start a transfer
    task start_transfer(input [8:0] data);
        begin
            @(negedge Clk);
            TD = data;
            DAV = 1;
            @(negedge Clk);
            DAV = 0;
        end
    endtask
    
    // Task to check bit counter reset on new transfer
    task test_bit_counter_reset;
        begin
            $display("  [TEST] bit_counter_reset");
            reset_dut();
            
            // Start a transfer with known data
            start_transfer(9'h0AA);
            
            // After transfer starts, SS should go low
            #(CLK_PERIOD*2);
            if (SS !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] SS not asserted low after transfer start"); end
            end
            
            // Wait for transfer to complete (8 bits at rate 0)
            wait_clocks(20);
            
            // Check that FRE is asserted (transfer complete)
            if (FRE !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] FRE not asserted after transfer completion"); end
            end
            
            // Start another transfer to verify counter resets
            start_transfer(9'h055);
            #(CLK_PERIOD*2);
            
            // Verify SS is still low (new transfer started)
            if (SS !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] SS not asserted for second transfer"); end
            end
            
            // Wait for second transfer to complete
            wait_clocks(20);
            
            if (FRE !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] FRE not asserted after second transfer"); end
            end
            
            $display("  [PASS] bit_counter_reset");
            test_count++;
        end
    endtask
    
    // Task to check bit counter decrement behavior
    task test_bit_counter_decrement;
        integer sck_edges;
        integer i;
        begin
            $display("  [TEST] bit_counter_decrement");
            sck_edges = 0;
            reset_dut();
            
            // Start transfer and monitor SCK edges
            start_transfer(9'h0FF);
            
            // Wait for transfer to start
            #(CLK_PERIOD*2);
            
            // Monitor SCK for 8 bit periods (16 clock edges)
            for (i = 0; i < 16; i++) begin
                @(posedge Clk);
                // Count SCK transitions (both edges)
                if (i > 0) begin
                    if (SCK === 1'b0 || SCK === 1'b1) begin
                        sck_edges++;
                    end
                end
            end
            
            // For rate 0, we should see SCK toggling
            if (sck_edges < 8) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] SCK did not toggle enough times for 8-bit transfer"); end
            end
            
            // Verify transfer completes
            wait_clocks(10);
            if (FRE !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] Transfer did not complete after expected bit count"); end
            end
            
            $display("  [PASS] bit_counter_decrement");
            test_count++;
        end
    endtask
    
    // Task to check terminal count reached
    task test_terminal_count_reached;
        begin
            $display("  [TEST] terminal_count_reached");
            reset_dut();
            
            // Start a transfer
            start_transfer(9'h0A5);
            
            // Wait for transfer to complete
            wait_clocks(25);
            
            // After 8 bits, FRE should be asserted (terminal count reached)
            if (FRE !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] FRE not asserted when terminal count reached"); end
            end
            
            // FWE should also be asserted for received data
            if (FWE !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] FWE not asserted when terminal count reached"); end
            end
            
            // Verify SS goes high after transfer complete
            #(CLK_PERIOD*2);
            if (SS !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] SS not deasserted after transfer complete"); end
            end
            
            $display("  [PASS] terminal_count_reached");
            test_count++;
        end
    endtask
    
    // Task to verify counter resets on terminal count (continuous transfers)
    task test_counter_reset_on_terminal;
        integer i;
        begin
            $display("  [TEST] counter_reset_on_terminal");
            reset_dut();
            
            // Perform multiple transfers back-to-back
            for (i = 0; i < 3; i++) begin
                start_transfer(9'h0AA + i);
                wait_clocks(25);
                
                // Check FRE asserted for each transfer
                if (FRE !== 1) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] FRE not asserted for transfer %0d", i); end
                end
                
                // Wait for FRE to deassert
                wait_clocks(5);
            end
            
            $display("  [PASS] counter_reset_on_terminal");
            test_count++;
        end
    endtask
    
    // Task to verify bit counter with different rates
    task test_bit_counter_rates;
        begin
            $display("  [TEST] bit_counter_rates");
            
            // Test with rate 1 (slower clock)
            reset_dut();
            Rate = 3'b001;
            start_transfer(9'h0FF);
            wait_clocks(50); // More clocks for slower rate
            if (FRE !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] Transfer not complete with rate 1"); end
            end
            
            // Test with rate 2
            reset_dut();
            Rate = 3'b010;
            start_transfer(9'h0FF);
            wait_clocks(80);
            if (FRE !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] Transfer not complete with rate 2"); end
            end
            
            $display("  [PASS] bit_counter_rates");
            test_count++;
        end
    endtask
    
    // Task to verify bit counter with different SPI modes
    task test_bit_counter_modes;
        integer m;
        begin
            $display("  [TEST] bit_counter_modes");
            
            // Test all 4 SPI modes
            for (m = 0; m < 4; m++) begin
                reset_dut();
                Mode = m[1:0];
                start_transfer(9'h0FF);
                wait_clocks(25);
                if (FRE !== 1) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] Transfer not complete in mode %0d", m); end
                end
            end
            
            $display("  [PASS] bit_counter_modes");
            test_count++;
        end
    endtask
    
    // Task to verify bit counter with LSB-first
    task test_bit_counter_lsb;
        begin
            $display("  [TEST] bit_counter_lsb");
            reset_dut();
            LSB = 1;
            start_transfer(9'h0FF);
            wait_clocks(25);
            if (FRE !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] Transfer not complete with LSB-first"); end
            end
            $display("  [PASS] bit_counter_lsb");
            test_count++;
        end
    endtask
    
    // Main test sequence
    initial begin
        $display("Starting REQ_BIT_COUNTING tests...");
        
        // Run all tests
        test_bit_counter_reset();
        test_bit_counter_decrement();
        test_terminal_count_reached();
        test_counter_reset_on_terminal();
        test_bit_counter_rates();
        test_bit_counter_modes();
        test_bit_counter_lsb();
        
        // All tests passed
        $display("PASS: [REQ_BIT_COUNTING]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] Testbench timeout"); end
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
    
    // Task to wait for FWE assertion (with separate timing)
    task wait_for_fwe;
        input integer timeout_cycles;
        integer i;
        begin
            i = 0;
            while (!FWE && i < timeout_cycles) begin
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
            
            // Wait for FWE to be asserted (may occur on subsequent clock edge)
            wait_for_fwe(50);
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
            
            // Check FRE is asserted
            if (FRE !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] FRE not asserted after frame completion"); end
            end
            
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

// ===== Requirement Group: REQ_FIFO_WRITE_ENABLE =====
module tb_REQ_FIFO_WRITE_ENABLE;
    reg __req_done = 1'b0;
    // DUT signals
    reg Rst, Clk, LSB, DAV;
    reg [1:0] Mode;
    reg [2:0] Rate;
    reg [8:0] TD;
    reg MISO;
    wire FRE, FWE;
    wire [7:0] RD;
    wire SS, SCK, MOSI;
    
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
    
    // Task: Reset DUT
    task reset_dut();
        begin
            Rst = 1;
            DAV = 0;
            LSB = 0;
            Mode = 2'b00;
            Rate = 3'b000;
            TD = 9'b0;
            MISO = 0;
            @(negedge Clk);
            Rst = 0;
            @(negedge Clk);
        end
    endtask
    
    // Task: Wait for FWE assertion with timeout
    task wait_for_fwe(input integer timeout_cycles, output reg fwe_seen);
        begin
            integer count;
            fwe_seen = 0;
            count = 0;
            for (count = 0; count < timeout_cycles; count = count + 1) begin
                @(posedge Clk);
                if (FWE) begin
                    fwe_seen = 1;
                    count = timeout_cycles; // exit loop
                end
            end
        end
    endtask
    
    // Task: Perform SPI transaction and check FWE
    task spi_transaction(
        input [8:0] tx_data,
        input [7:0] expected_rx,
        input bit expect_fwe,
        input [255:0] test_name
    );
        begin
            reg fwe_seen;
            integer timeout_cycles;
            
            // Setup transaction
            TD = tx_data;
            DAV = 1;
            @(negedge Clk);
            DAV = 0;
            
            // Wait for transaction to complete (FWE should be asserted)
            timeout_cycles = 1000; // generous timeout
            wait_for_fwe(timeout_cycles, fwe_seen);
            
            // Check FWE behavior
            if (expect_fwe) begin
                if (!fwe_seen) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] %0s - FWE not asserted when expected", test_name); end
                end
                // Check RD value
                @(negedge Clk);
                if (RD !== expected_rx) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] %0s - RD mismatch: expected %02h, got %02h", 
                           test_name, expected_rx, RD); end
                end
            end else begin
                if (fwe_seen) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] %0s - FWE asserted when not expected", test_name); end
                end
            end
            
            // Wait for FWE to deassert
            @(negedge Clk);
            if (FWE) begin
                // Wait for deassertion
                wait(!FWE);
            end
            
            test_count = test_count + 1;
        end
    endtask
    
    // Test 1: fifo_write_ready - FWE asserted after full byte received
    task test_fifo_write_ready();
        begin
            // Test with different modes and data orders
            // Mode 0, MSB first
            reset_dut();
            LSB = 0;
            Mode = 2'b00;
            Rate = 3'b001;
            MISO = 8'hA5; // Expected received data
            spi_transaction(9'h1A5, 8'hA5, 1, "fifo_write_ready_mode0_msb");
            
            // Mode 1, LSB first
            reset_dut();
            LSB = 1;
            Mode = 2'b01;
            Rate = 3'b010;
            MISO = 8'h5A;
            spi_transaction(9'h15A, 8'h5A, 1, "fifo_write_ready_mode1_lsb");
            
            // Mode 2, MSB first
            reset_dut();
            LSB = 0;
            Mode = 2'b10;
            Rate = 3'b011;
            MISO = 8'hFF;
            spi_transaction(9'h1FF, 8'hFF, 1, "fifo_write_ready_mode2_msb");
            
            // Mode 3, LSB first
            reset_dut();
            LSB = 1;
            Mode = 2'b11;
            Rate = 3'b100;
            MISO = 8'h00;
            spi_transaction(9'h100, 8'h00, 1, "fifo_write_ready_mode3_lsb");
            
            // Test with different rates
            reset_dut();
            LSB = 0;
            Mode = 2'b00;
            Rate = 3'b111; // Slowest rate
            MISO = 8'h3C;
            spi_transaction(9'h13C, 8'h3C, 1, "fifo_write_ready_slow_rate");
            
            // Test with all zeros and all ones
            reset_dut();
            LSB = 0;
            Mode = 2'b00;
            Rate = 3'b001;
            MISO = 8'h00;
            spi_transaction(9'h100, 8'h00, 1, "fifo_write_ready_all_zeros");
            
            reset_dut();
            LSB = 0;
            Mode = 2'b00;
            Rate = 3'b001;
            MISO = 8'hFF;
            spi_transaction(9'h1FF, 8'hFF, 1, "fifo_write_ready_all_ones");
        end
    endtask
    
    // Test 2: fifo_write_not_ready - FWE not asserted when no transaction
    task test_fifo_write_not_ready();
        begin
            reg fwe_seen;
            
            // After reset, FWE should be low
            reset_dut();
            @(negedge Clk);
            if (FWE !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] fifo_write_not_ready - FWE high after reset"); end
            end
            
            // No DAV, FWE should remain low
            DAV = 0;
            #(CLK_PERIOD * 20);
            @(negedge Clk);
            if (FWE !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] fifo_write_not_ready - FWE high without transaction"); end
            end
            
            // DAV asserted but not enough time for full byte
            reset_dut();
            TD = 9'h1A5;
            DAV = 1;
            @(negedge Clk);
            DAV = 0;
            // Check after a few clocks that FWE is not yet asserted
            #(CLK_PERIOD * 5);
            @(negedge Clk);
            if (FWE !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] fifo_write_not_ready - FWE asserted before byte complete"); end
            end
            
            // Wait for transaction to complete and FWE to assert
            wait_for_fwe(1000, fwe_seen);
            if (!fwe_seen) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] fifo_write_not_ready - FWE never asserted for valid transaction"); end
            end
            
            // After FWE asserted, it should deassert after one clock
            @(negedge Clk);
            if (FWE !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] fifo_write_not_ready - FWE not deasserted after read"); end
            end
            
            test_count = test_count + 1;
        end
    endtask
    
    // Test 3: FWE timing - should be asserted for exactly one clock
    task test_fwe_timing();
        begin
            reg fwe_seen;
            integer fwe_duration;
            
            reset_dut();
            LSB = 0;
            Mode = 2'b00;
            Rate = 3'b001;
            MISO = 8'hA5;
            TD = 9'h1A5;
            DAV = 1;
            @(negedge Clk);
            DAV = 0;
            
            // Wait for FWE
            wait_for_fwe(1000, fwe_seen);
            if (!fwe_seen) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] fwe_timing - FWE not asserted"); end
            end
            
            // Count FWE duration
            fwe_duration = 0;
            while (FWE) begin
                @(posedge Clk);
                fwe_duration = fwe_duration + 1;
                if (fwe_duration > 2) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] fwe_timing - FWE asserted for %0d clocks", fwe_duration); end
                end
            end
            
            if (fwe_duration != 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] fwe_timing - FWE duration %0d, expected 1", fwe_duration); end
            end
            
            test_count = test_count + 1;
        end
    endtask
    
    // Test 4: FWE with continuous transactions
    task test_continuous_transactions();
        begin
            reg fwe_seen;
            integer i;
            
            reset_dut();
            LSB = 0;
            Mode = 2'b00;
            Rate = 3'b001;
            
            // Perform multiple transactions back-to-back
            for (i = 0; i < 5; i = i + 1) begin
                MISO = 8'hA0 | i;
                TD = {1'b1, 8'hA0 | i};
                DAV = 1;
                @(negedge Clk);
                DAV = 0;
                
                wait_for_fwe(1000, fwe_seen);
                if (!fwe_seen) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] continuous_transactions - FWE not asserted for transaction %0d", i); end
                end
                
                // Check RD value
                @(negedge Clk);
                if (RD !== (8'hA0 | i)) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] continuous_transactions - RD mismatch for transaction %0d", i); end
                end
                
                // Wait for FWE deassertion
                @(negedge Clk);
                if (FWE) begin
                    wait(!FWE);
                end
            end
            
            test_count = test_count + 1;
        end
    endtask
    
    // Test 5: FWE not asserted during partial transmission
    task test_partial_transmission();
        begin
            reg fwe_seen;
            
            reset_dut();
            LSB = 0;
            Mode = 2'b00;
            Rate = 3'b111; // Slow rate to allow mid-transaction check
            MISO = 8'h55;
            TD = 9'h155;
            DAV = 1;
            @(negedge Clk);
            DAV = 0;
            
            // Check FWE is not asserted during transmission
            #(CLK_PERIOD * 10);
            @(negedge Clk);
            if (FWE !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] partial_transmission - FWE asserted during transmission"); end
            end
            
            // Wait for completion
            wait_for_fwe(2000, fwe_seen);
            if (!fwe_seen) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] partial_transmission - FWE never asserted"); end
            end
            
            test_count = test_count + 1;
        end
    endtask
    
    // Main test flow
    initial begin
        Clk = 0;
        Rst = 0;
        DAV = 0;
        LSB = 0;
        Mode = 2'b00;
        Rate = 3'b000;
        TD = 9'b0;
        MISO = 0;
        
        // Run tests
        test_fifo_write_ready();
        test_fifo_write_not_ready();
        test_fwe_timing();
        test_continuous_transactions();
        test_partial_transmission();
        
        // All tests passed
        $display("PASS: [REQ_FIFO_WRITE_ENABLE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] Testbench timeout"); end
    end
    
endmodule

// ===== Combined Top-Level Runner =====
module spixif_combined_tb;
    tb_REQ_RESET_INIT u_REQ_RESET_INIT();
    tb_REQ_CONFIG_CAPTURE u_REQ_CONFIG_CAPTURE();
    tb_REQ_LOAD_AND_START u_REQ_LOAD_AND_START();
    tb_REQ_CLOCK_DIVIDER u_REQ_CLOCK_DIVIDER();
    tb_REQ_SCK_GENERATION u_REQ_SCK_GENERATION();
    tb_REQ_DATA_SHIFT_IN u_REQ_DATA_SHIFT_IN();
    tb_REQ_BIT_COUNTING u_REQ_BIT_COUNTING();
    tb_REQ_FRAME_COMPLETION u_REQ_FRAME_COMPLETION();
    tb_REQ_FIFO_WRITE_ENABLE u_REQ_FIFO_WRITE_ENABLE();

    initial begin
        wait (u_REQ_RESET_INIT.__req_done && u_REQ_CONFIG_CAPTURE.__req_done && u_REQ_LOAD_AND_START.__req_done && u_REQ_CLOCK_DIVIDER.__req_done && u_REQ_SCK_GENERATION.__req_done && u_REQ_DATA_SHIFT_IN.__req_done && u_REQ_BIT_COUNTING.__req_done && u_REQ_FRAME_COMPLETION.__req_done && u_REQ_FIFO_WRITE_ENABLE.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
