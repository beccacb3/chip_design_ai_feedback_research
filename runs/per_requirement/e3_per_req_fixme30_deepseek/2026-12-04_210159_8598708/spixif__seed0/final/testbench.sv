`timescale 1ns/1ps

// ===== Requirement Group: REQ_RESET_INIT =====
module tb_REQ_RESET_INIT;
    reg __req_done = 1'b0;
    // DUT signals
    reg Rst;
    reg Clk;
    reg LSB;
    reg [1:0] Mode;
    reg [2:0] Rate;
    reg DAV;
    reg [8:0] TD;
    reg MISO;
    wire FRE;
    wire FWE;
    wire [7:0] RD;
    wire SS;
    wire SCK;
    wire MOSI;
    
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
    
    // Task to check reset state with proper settle delay
    task check_reset_state;
        input [127:0] test_name;
        begin
            // Wait for outputs to settle after reset
            #1;
            
            // Check all outputs are in reset state
            if (FRE !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] FRE not cleared after reset"); end
            if (FWE !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] FWE not cleared after reset"); end
            if (RD !== 8'h00) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] RD not cleared after reset"); end
            if (SS !== 1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] SS not high after reset"); end
            if (SCK !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] SCK not low after reset"); end
            if (MOSI !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] MOSI not low after reset"); end
        end
    endtask
    
    // Task to apply reset synchronously
    task apply_reset;
        begin
            // Assert reset at negedge to avoid race with posedge sampling
            @(negedge Clk);
            Rst = 1;
            // Wait for reset to propagate through DUT (synchronous reset needs clock edge)
            repeat (2) @(posedge Clk);
            #1; // Settle delay
        end
    endtask
    
    // Task to release reset synchronously
    task release_reset;
        begin
            @(negedge Clk);
            Rst = 0;
            // Wait for reset release to propagate
            repeat (2) @(posedge Clk);
            #1; // Settle delay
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
        repeat (2) @(posedge Clk);
        
        // Test 1: Basic reset with default inputs
        apply_reset();
        check_reset_state("reset_active_basic");
        release_reset();
        check_reset_state("after_reset_release_basic");
        
        // Test 2: Reset with different input configurations
        LSB = 1;
        Mode = 2'b11;
        Rate = 3'b111;
        DAV = 1;
        TD = 9'h1FF;
        MISO = 1;
        
        apply_reset();
        check_reset_state("reset_with_different_inputs");
        release_reset();
        check_reset_state("after_reset_release_diff_inputs");
        
        // Test 3: Reset during active operation
        // Start a transmission
        Rst = 0;
        LSB = 0;
        Mode = 2'b00;
        Rate = 3'b001;
        DAV = 1;
        TD = 9'h0AA;
        MISO = 0;
        
        // Wait for some clock cycles to start transmission
        repeat (5) @(posedge Clk);
        
        // Apply reset during operation
        apply_reset();
        check_reset_state("reset_during_operation");
        release_reset();
        check_reset_state("after_reset_during_operation");
        
        // Test 4: Multiple reset cycles
        apply_reset();
        check_reset_state("reset_cycle_1");
        release_reset();
        
        apply_reset();
        check_reset_state("reset_cycle_2");
        release_reset();
        
        // Test 5: Reset with all inputs at maximum values
        LSB = 1;
        Mode = 2'b11;
        Rate = 3'b111;
        DAV = 1;
        TD = 9'h1FF;
        MISO = 1;
        
        apply_reset();
        check_reset_state("reset_max_inputs");
        release_reset();
        check_reset_state("after_reset_max_inputs");
        
        // Final check - apply reset one more time and verify
        apply_reset();
        check_reset_state("final_reset_check");
        
        $display("PASS: [REQ_RESET_INIT]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Monitor for unexpected behavior during reset
    // Check on negedge to avoid race with DUT's synchronous reset logic
    always @(negedge Clk) begin
        if (Rst) begin
            // Wait for outputs to settle after clock edge
            #1;
            
            // During reset, outputs should be in reset state
            if (FRE !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] FRE not cleared during reset"); end
            if (FWE !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] FWE not cleared during reset"); end
            if (RD !== 8'h00) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] RD not cleared during reset"); end
            if (SS !== 1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] SS not high during reset"); end
            if (SCK !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] SCK not low during reset"); end
            if (MOSI !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] MOSI not low during reset"); end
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
    task start_transfer;
        input new_lsb;
        input [1:0] new_mode;
        input [2:0] new_rate;
        input [8:0] new_td;
        begin
            // Set configuration while SS is high (deasserted)
            LSB = new_lsb;
            Mode = new_mode;
            Rate = new_rate;
            TD = new_td;
            // Wait for configuration to be stable
            @(posedge Clk);
            #1;
            // Assert DAV to start transfer
            DAV = 1;
            @(posedge Clk);
            #1;
            DAV = 0;
        end
    endtask
    
    // Task to wait for transfer completion with timeout
    task wait_for_completion;
        input [31:0] timeout_cycles;
        integer cycle_count;
        begin
            cycle_count = 0;
            // Wait for SS to go low (transfer start)
            while (SS !== 0) begin
                @(posedge Clk);
                cycle_count = cycle_count + 1;
                if (cycle_count > timeout_cycles) 
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] SS never asserted"); end
            end
            // Small delay to avoid sampling during transition
            #1;
            // Wait for SS to go high (transfer end)
            cycle_count = 0;
            while (SS !== 1) begin
                @(posedge Clk);
                cycle_count = cycle_count + 1;
                if (cycle_count > timeout_cycles) 
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] Transfer timeout - SS never deasserted"); end
            end
            #1;
        end
    endtask
    
    // Task to check SCK idle level and behavior
    task check_sck_behavior;
        input [1:0] expected_mode;
        input [2:0] expected_rate;
        integer sck_edges;
        integer cycle_count;
        reg last_sck;
        begin
            // Check SCK idle level based on mode
            case (expected_mode)
                2'b00, 2'b01: begin
                    if (SCK !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] SCK idle level incorrect for mode %0d", expected_mode); end
                end
                2'b10, 2'b11: begin
                    if (SCK !== 1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] SCK idle level incorrect for mode %0d", expected_mode); end
                end
            endcase
            
            // Count SCK edges during transfer (should be 9 for 9-bit data)
            sck_edges = 0;
            last_sck = SCK;
            cycle_count = 0;
            while (SS == 0) begin
                @(posedge Clk);
                cycle_count = cycle_count + 1;
                if (SCK !== last_sck) begin
                    sck_edges = sck_edges + 1;
                    last_sck = SCK;
                end
                if (cycle_count > 10000) 
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] SCK edge counting timeout"); end
            end
            // Expected edges: 9 data bits * 2 edges per bit = 18 edges
            if (sck_edges < 18) 
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] Too few SCK edges (%0d) for mode %0d", sck_edges, expected_mode); end
        end
    endtask
    
    // Task to check data ordering
    task check_data_ordering;
        input expected_lsb;
        input [8:0] sent_td;
        integer bit_count;
        reg [8:0] expected_mosi;
        begin
            // Build expected MOSI sequence
            if (expected_lsb) begin
                expected_mosi = sent_td;
            end else begin
                // Reverse bits for MSB-first
                for (bit_count = 0; bit_count < 9; bit_count = bit_count + 1) begin
                    expected_mosi[bit_count] = sent_td[8 - bit_count];
                end
            end
            
            // Check first bit on MOSI
            if (expected_lsb) begin
                if (MOSI !== sent_td[0]) begin if (!__req_done) $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] LSB-first MOSI first bit incorrect"); end
            end else begin
                if (MOSI !== sent_td[8]) begin if (!__req_done) $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] MSB-first MOSI first bit incorrect"); end
            end
        end
    endtask
    
    // Test 1: config_capture_active - Verify config captured while SS high
    task test_config_capture_active;
        begin
            reset_dut();
            // Set config and start transfer
            start_transfer(0, 2'b00, 3'b000, 9'h0AA);
            // Check SS goes low
            if (SS !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] SS not asserted during transfer"); end
            wait_for_completion(10000);
            test_count = test_count + 1;
        end
    endtask
    
    // Test 2: lsb_first_selected
    task test_lsb_first;
        begin
            reset_dut();
            start_transfer(1, 2'b00, 3'b000, 9'h0AA);
            wait_for_completion(10000);
            // Check data ordering was LSB-first
            check_data_ordering(1, 9'h0AA);
            test_count = test_count + 1;
        end
    endtask
    
    // Test 3: msb_first_selected
    task test_msb_first;
        begin
            reset_dut();
            start_transfer(0, 2'b00, 3'b000, 9'h0AA);
            wait_for_completion(10000);
            // Check data ordering was MSB-first
            check_data_ordering(0, 9'h0AA);
            test_count = test_count + 1;
        end
    endtask
    
    // Test 4: mode_zero
    task test_mode_zero;
        begin
            reset_dut();
            start_transfer(0, 2'b00, 3'b000, 9'h0AA);
            wait_for_completion(10000);
            check_sck_behavior(2'b00, 3'b000);
            test_count = test_count + 1;
        end
    endtask
    
    // Test 5: mode_three
    task test_mode_three;
        begin
            reset_dut();
            start_transfer(0, 2'b11, 3'b000, 9'h0AA);
            wait_for_completion(10000);
            check_sck_behavior(2'b11, 3'b000);
            test_count = test_count + 1;
        end
    endtask
    
    // Test 6: rate_max
    task test_rate_max;
        begin
            reset_dut();
            start_transfer(0, 2'b00, 3'b111, 9'h0AA);
            wait_for_completion(10000);
            // Verify transfer completes with max rate
            check_sck_behavior(2'b00, 3'b111);
            test_count = test_count + 1;
        end
    endtask
    
    // Test 7: mode_one
    task test_mode_one;
        begin
            reset_dut();
            start_transfer(0, 2'b01, 3'b000, 9'h0AA);
            wait_for_completion(10000);
            check_sck_behavior(2'b01, 3'b000);
            test_count = test_count + 1;
        end
    endtask
    
    // Test 8: mode_two
    task test_mode_two;
        begin
            reset_dut();
            start_transfer(0, 2'b10, 3'b000, 9'h0AA);
            wait_for_completion(10000);
            check_sck_behavior(2'b10, 3'b000);
            test_count = test_count + 1;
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
        
        // Run all tests
        test_config_capture_active();
        test_lsb_first();
        test_msb_first();
        test_mode_zero();
        test_mode_three();
        test_rate_max();
        test_mode_one();
        test_mode_two();
        
        // All tests passed
        $display("PASS: [REQ_CONFIG_CAPTURE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #1000000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] Testbench timeout"); end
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
    
    // Clock generation
    initial Clk = 0;
    always #5 Clk = ~Clk;
    
    // Task to apply reset and wait for idle state
    task apply_reset;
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
            // Wait for DUT to fully settle to idle state
            repeat (10) @(posedge Clk);
            #1;
        end
    endtask
    
    // Task to check idle state (SS high, no transfer)
    task check_idle;
        begin
            if (SS !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] SS should be high when idle"); end
            end
            if (FRE !== 1'b0 || FWE !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] FRE/FWE should be low when idle"); end
            end
        end
    endtask
    
    // Task to check load behavior
    task check_load;
        input [8:0] td_value;
        input expected_dir;
        begin
            // Set up data
            TD = td_value;
            DAV = 1;
            
            // Wait for load to occur
            @(posedge Clk);
            #1;
            
            // Check SS asserted low
            if (SS !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] SS should be low after load"); end
            end
            
            // Check direction bit captured via MOSI output
            // For MSB-first, first bit out is TD[7]
            // For LSB-first, first bit out is TD[0]
            if (LSB === 1'b0) begin
                if (MOSI !== td_value[7]) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] MOSI should be TD[7] for MSB-first"); end
                end
            end else begin
                if (MOSI !== td_value[0]) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] MOSI should be TD[0] for LSB-first"); end
                end
            end
            
            DAV = 0;
            test_count = test_count + 1;
        end
    endtask
    
    // Task to complete a transfer and check results
    task complete_transfer;
        input [8:0] td_value;
        input expected_dir;
        input [7:0] miso_value;
        begin
            integer i;
            reg [7:0] expected_rd;
            reg [7:0] expected_mosi;
            
            // Set MISO data
            MISO = miso_value[0];
            
            // Wait for transfer to complete (8 bits)
            for (i = 0; i < 8; i = i + 1) begin
                @(posedge Clk);
                #1;
                // Update MISO for next bit
                if (i < 7) MISO = miso_value[i+1];
            end
            
            // Check FWE asserted after transfer
            if (FWE !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] FWE should be asserted after transfer"); end
            end
            
            // Check received data
            expected_rd = miso_value;
            if (RD !== expected_rd) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] RD mismatch: expected %h, got %h", expected_rd, RD); end
            end
            
            // Check SS returns high
            if (SS !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] SS should return high after transfer"); end
            end
            
            // Check FRE asserted
            if (FRE !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] FRE should be asserted after transfer"); end
            end
            
            // Wait for FRE/FWE to deassert
            @(posedge Clk);
            #1;
            if (FRE !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] FRE should deassert after one clock"); end
            end
            if (FWE !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] FWE should deassert after one clock"); end
            end
        end
    endtask
    
    // Test 1: new_data_available - basic load with MSB-first
    task test_new_data_available;
        begin
            $display("  Test: new_data_available");
            apply_reset;
            check_idle;
            
            // Test with MSB-first, mode 0
            LSB = 0;
            Mode = 2'b00;
            Rate = 3'b001;
            
            // Load data with direction bit = 0 (write)
            check_load(9'b0_10101010, 0);
            
            // Complete transfer with known MISO data
            complete_transfer(9'b0_10101010, 0, 8'hA5);
            
            // Test with LSB-first
            apply_reset;
            check_idle;
            LSB = 1;
            Mode = 2'b00;
            Rate = 3'b001;
            
            check_load(9'b0_10101010, 0);
            complete_transfer(9'b0_10101010, 0, 8'h5A);
        end
    endtask
    
    // Test 2: load_with_read_bit - direction bit = 1
    task test_load_with_read_bit;
        begin
            $display("  Test: load_with_read_bit");
            apply_reset;
            check_idle;
            
            LSB = 0;
            Mode = 2'b00;
            Rate = 3'b001;
            
            // Load data with direction bit = 1 (read)
            check_load(9'b1_10101010, 1);
            complete_transfer(9'b1_10101010, 1, 8'h3C);
            
            // Test with LSB-first
            apply_reset;
            check_idle;
            LSB = 1;
            Mode = 2'b00;
            Rate = 3'b001;
            
            check_load(9'b1_10101010, 1);
            complete_transfer(9'b1_10101010, 1, 8'hC3);
        end
    endtask
    
    // Test 3: load_with_write_bit - direction bit = 0
    task test_load_with_write_bit;
        begin
            $display("  Test: load_with_write_bit");
            apply_reset;
            check_idle;
            
            LSB = 0;
            Mode = 2'b00;
            Rate = 3'b001;
            
            // Load data with direction bit = 0 (write)
            check_load(9'b0_01010101, 0);
            complete_transfer(9'b0_01010101, 0, 8'h0F);
            
            // Test with LSB-first
            apply_reset;
            check_idle;
            LSB = 1;
            Mode = 2'b00;
            Rate = 3'b001;
            
            check_load(9'b0_01010101, 0);
            complete_transfer(9'b0_01010101, 0, 8'hF0);
        end
    endtask
    
    // Test 4: idle_without_data - no load when DAV low
    task test_idle_without_data;
        begin
            $display("  Test: idle_without_data");
            apply_reset;
            check_idle;
            
            LSB = 0;
            Mode = 2'b00;
            Rate = 3'b001;
            
            // Keep DAV low, check SS stays high
            DAV = 0;
            #20;
            
            if (SS !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] SS should stay high when DAV is low"); end
            end
            
            // Check no transfer started
            if (FRE !== 1'b0 || FWE !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] No flags should be asserted when idle"); end
            end
            
            test_count = test_count + 1;
        end
    endtask
    
    // Main test sequence
    initial begin
        $display("Starting REQ_LOAD_AND_START tests");
        
        // Run all tests
        test_new_data_available;
        test_load_with_read_bit;
        test_load_with_write_bit;
        test_idle_without_data;
        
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
    reg prev_sck;
    reg sck_toggled;
    reg [7:0] sck_high_count;
    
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
            LSB = 0;
            Mode = 2'b00;
            Rate = 3'b000;
            DAV = 0;
            TD = 9'b0;
            MISO = 0;
            @(posedge Clk);
            #2;
            Rst = 0;
            @(posedge Clk);
            #2;
        end
    endtask
    
    // Task to start a transaction and wait for SS low
    task start_transaction(input [2:0] rate_value);
        begin
            Rate = rate_value;
            DAV = 1;
            // Wait for SS to go low (transaction starts)
            wait (SS == 0);
            #2;
            DAV = 0;
        end
    endtask
    
    // Task to check SCK toggling over a period
    task check_sck_toggling(input [7:0] num_cycles, output reg toggled);
        begin
            toggled = 0;
            prev_sck = SCK;
            repeat (num_cycles) begin
                @(posedge Clk);
                #2;
                if (SCK !== prev_sck) begin
                    toggled = 1;
                end
                prev_sck = SCK;
            end
        end
    endtask
    
    // Task to count SCK high periods
    task count_sck_highs(input [7:0] num_cycles, output reg [7:0] high_count);
        begin
            high_count = 0;
            repeat (num_cycles) begin
                @(posedge Clk);
                #2;
                if (SCK === 1'b1) high_count = high_count + 1;
            end
        end
    endtask
    
    // Task to check rate_zero_reload scenario
    task check_rate_zero_reload;
        reg toggled;
        begin
            $display("Checking rate_zero_reload...");
            reset_dut;
            
            // Start transaction with Rate=0
            start_transaction(3'b000);
            
            // With Rate=0, counter reloads to 0, CE asserted immediately
            // SCK should toggle frequently (every cycle or every other cycle)
            check_sck_toggling(10, toggled);
            if (!toggled) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] SCK not toggling with Rate=0"); end
            end
            
            // Wait for transaction to complete (SS goes high)
            wait (SS == 1);
            #2;
            $display("  rate_zero_reload check passed");
        end
    endtask
    
    // Task to check rate_max_reload scenario
    task check_rate_max_reload;
        reg toggled;
        reg [7:0] high_count_rate7;
        reg [7:0] high_count_rate0;
        begin
            $display("Checking rate_max_reload...");
            reset_dut;
            
            // Start transaction with Rate=7 (max)
            start_transaction(3'b111);
            
            // Verify SCK is toggling
            check_sck_toggling(20, toggled);
            if (!toggled) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] SCK not toggling with Rate=7"); end
            end
            
            // Count SCK highs over 20 cycles
            count_sck_highs(20, high_count_rate7);
            
            // Wait for transaction to complete
            wait (SS == 1);
            #2;
            
            // Now check Rate=0 for comparison
            reset_dut;
            start_transaction(3'b000);
            count_sck_highs(20, high_count_rate0);
            
            // Rate=7 should have fewer or equal SCK highs than Rate=0
            if (high_count_rate7 > high_count_rate0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] Rate=7 has more SCK activity than Rate=0"); end
            end
            
            wait (SS == 1);
            #2;
            $display("  rate_max_reload check passed");
        end
    endtask
    
    // Task to check counter_decrementing
    task check_counter_decrementing;
        reg toggled;
        begin
            $display("Checking counter_decrementing...");
            reset_dut;
            
            // Start transaction with a mid-range rate
            start_transaction(3'b100);
            
            // Verify counter decrements by checking SCK toggles over time
            check_sck_toggling(50, toggled);
            if (!toggled) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] Counter not decrementing - no SCK toggles"); end
            end
            
            wait (SS == 1);
            #2;
            $display("  counter_decrementing check passed");
        end
    endtask
    
    // Task to check counter_reached_zero
    task check_counter_reached_zero;
        reg toggled;
        begin
            $display("Checking counter_reached_zero...");
            reset_dut;
            
            // Start transaction with Rate=0 (counter should reach zero immediately)
            start_transaction(3'b000);
            
            // With Rate=0, CE should be asserted immediately
            // SCK should toggle on consecutive cycles
            check_sck_toggling(10, toggled);
            if (!toggled) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] SCK not toggling when counter reaches zero"); end
            end
            
            // Verify SCK toggles on consecutive cycles (counter stays at zero)
            prev_sck = SCK;
            @(posedge Clk);
            #2;
            if (SCK === prev_sck) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] SCK not toggling on consecutive cycles"); end
            end
            
            wait (SS == 1);
            #2;
            $display("  counter_reached_zero check passed");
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
        
        // Wait for global reset
        #10;
        
        // Run all test scenarios
        check_rate_zero_reload;
        check_rate_max_reload;
        check_counter_decrementing;
        check_counter_reached_zero;
        
        // All checks passed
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
            // Hold reset for multiple cycles
            repeat (5) @(negedge Clk);
            Rst = 0;
            // Wait for reset state to fully propagate
            repeat (10) @(negedge Clk);
        end
    endtask
    
    // Task to wait for a specific number of clock cycles
    task wait_cycles(input integer cycles);
        integer i;
        begin
            for (i = 0; i < cycles; i = i + 1) begin
                @(negedge Clk);
            end
        end
    endtask
    
    // Task to configure DUT and wait for settling
    task configure_dut(input [1:0] mode, input [2:0] rate, input lsb);
        begin
            Mode = mode;
            Rate = rate;
            LSB = lsb;
            // Wait for configuration to take effect with sufficient settling time
            repeat (10) @(negedge Clk);
        end
    endtask
    
    // Task to check SCK idle level
    task check_sck_idle(input [1:0] mode, input [2:0] rate, input [7:0] expected_idle);
        begin
            reset_dut();
            configure_dut(mode, rate, 0);
            // Sample on posedge to ensure stable output
            @(posedge Clk);
            #1; // Small delay to avoid sampling during transition
            if (SCK !== expected_idle) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SCK_GENERATION] SCK idle level mismatch for Mode=%0d Rate=%0d. Expected=%0b Got=%0b", 
                       mode, rate, expected_idle, SCK); end
            end
            test_count = test_count + 1;
        end
    endtask
    
    // Task to check SCK toggling
    task check_sck_toggle(input [1:0] mode, input [2:0] rate);
        reg [7:0] sck_prev;
        integer toggle_count;
        integer i;
        begin
            reset_dut();
            configure_dut(mode, rate, 0);
            DAV = 1;
            TD = 9'h0AA; // Test data
            repeat (2) @(negedge Clk);
            DAV = 0;
            
            // Wait for SS to go low (start of transmission)
            wait_cycles(10);
            if (SS !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SCK_GENERATION] SS did not go low for Mode=%0d Rate=%0d", mode, rate); end
            end
            
            // Sample SCK toggling on posedge edges
            toggle_count = 0;
            sck_prev = SCK;
            for (i = 0; i < 50; i = i + 1) begin
                @(posedge Clk);
                #1;
                if (SCK !== sck_prev) begin
                    toggle_count = toggle_count + 1;
                    sck_prev = SCK;
                end
            end
            
            if (toggle_count < 8) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SCK_GENERATION] SCK did not toggle enough times for Mode=%0d Rate=%0d. Toggles=%0d", 
                       mode, rate, toggle_count); end
            end
            test_count = test_count + 1;
        end
    endtask
    
    // Task to check OSR clock enable (CE_OSR) indirectly through data shifting
    task check_osr_clock(input [1:0] mode, input [2:0] rate, input lsb_first);
        reg [8:0] test_data;
        reg [8:0] expected_mosi;
        integer i;
        reg [7:0] mosi_samples;
        begin
            reset_dut();
            configure_dut(mode, rate, lsb_first);
            test_data = 9'b101010101;
            TD = test_data;
            DAV = 1;
            repeat (2) @(negedge Clk);
            DAV = 0;
            
            // Wait for transmission to start
            wait_cycles(10);
            if (SS !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SCK_GENERATION] SS did not go low for OSR check Mode=%0d Rate=%0d", mode, rate); end
            end
            
            // Sample MOSI during transmission on posedge edges
            mosi_samples = 0;
            for (i = 0; i < 8; i = i + 1) begin
                @(posedge Clk);
                #1;
                mosi_samples[i] = MOSI;
            end
            
            // Check MOSI data
            if (lsb_first) begin
                expected_mosi = test_data;
                for (i = 0; i < 8; i = i + 1) begin
                    if (mosi_samples[i] !== expected_mosi[i]) begin
                        begin if (!__req_done) $fatal(1, "FAIL: [REQ_SCK_GENERATION] MOSI bit %0d mismatch for LSB-first Mode=%0d Rate=%0d. Expected=%0b Got=%0b",
                               i, mode, rate, expected_mosi[i], mosi_samples[i]); end
                    end
                end
            end else begin
                expected_mosi = test_data;
                for (i = 0; i < 8; i = i + 1) begin
                    if (mosi_samples[i] !== expected_mosi[7-i]) begin
                        begin if (!__req_done) $fatal(1, "FAIL: [REQ_SCK_GENERATION] MOSI bit %0d mismatch for MSB-first Mode=%0d Rate=%0d. Expected=%0b Got=%0b",
                               i, mode, rate, expected_mosi[7-i], mosi_samples[i]); end
                    end
                end
            end
            test_count = test_count + 1;
        end
    endtask
    
    // Task to check SCK inverted idle level
    task check_sck_inverted_idle(input [1:0] mode, input [2:0] rate);
        reg [7:0] expected_idle;
        begin
            // For modes 2 and 3, SCK idle is high (CPOL=1)
            if (mode[1]) begin
                expected_idle = 1;
            end else begin
                expected_idle = 0;
            end
            check_sck_idle(mode, rate, expected_idle);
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
        $display("Testing SCK idle levels...");
        // Mode 0: CPOL=0, CPHA=0 -> idle low
        check_sck_idle(2'b00, 3'b000, 0);
        // Mode 1: CPOL=0, CPHA=1 -> idle low
        check_sck_idle(2'b01, 3'b000, 0);
        // Mode 2: CPOL=1, CPHA=0 -> idle high
        check_sck_idle(2'b10, 3'b000, 1);
        // Mode 3: CPOL=1, CPHA=1 -> idle high
        check_sck_idle(2'b11, 3'b000, 1);
        
        // Test 2: SCK inverted idle level
        $display("Testing SCK inverted idle levels...");
        check_sck_inverted_idle(2'b00, 3'b000);
        check_sck_inverted_idle(2'b01, 3'b000);
        check_sck_inverted_idle(2'b10, 3'b000);
        check_sck_inverted_idle(2'b11, 3'b000);
        
        // Test 3: SCK toggle events for different rates
        $display("Testing SCK toggle events...");
        check_sck_toggle(2'b00, 3'b000);
        check_sck_toggle(2'b00, 3'b001);
        check_sck_toggle(2'b00, 3'b010);
        check_sck_toggle(2'b00, 3'b011);
        check_sck_toggle(2'b00, 3'b100);
        check_sck_toggle(2'b00, 3'b101);
        check_sck_toggle(2'b00, 3'b110);
        check_sck_toggle(2'b00, 3'b111);
        
        // Test 4: OSR clock active (data shifting) for different modes and LSB settings
        $display("Testing OSR clock active...");
        // Test all mode combinations with MSB-first
        check_osr_clock(2'b00, 3'b000, 0);
        check_osr_clock(2'b01, 3'b000, 0);
        check_osr_clock(2'b10, 3'b000, 0);
        check_osr_clock(2'b11, 3'b000, 0);
        
        // Test all mode combinations with LSB-first
        check_osr_clock(2'b00, 3'b000, 1);
        check_osr_clock(2'b01, 3'b000, 1);
        check_osr_clock(2'b10, 3'b000, 1);
        check_osr_clock(2'b11, 3'b000, 1);
        
        // Test with different rates
        check_osr_clock(2'b00, 3'b001, 0);
        check_osr_clock(2'b00, 3'b010, 0);
        check_osr_clock(2'b00, 3'b100, 0);
        
        $display("PASS: [REQ_SCK_GENERATION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
endmodule

// ===== Requirement Group: REQ_DATA_SHIFT_OUT =====
module tb_REQ_DATA_SHIFT_OUT;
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
    integer test_count = 0;
    reg [8:0] test_td;
    reg test_lsb;
    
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
            Rate = 3'b111;  // Fastest rate
            TD = 9'h000;
            MISO = 0;
            @(posedge Clk);
            #1;
            Rst = 0;
            @(posedge Clk);
            #1;
        end
    endtask
    
    // Task to start transmission
    task start_transfer;
        input [8:0] data;
        input lsb_first;
        input [1:0] spi_mode;
        input [2:0] spi_rate;
        begin
            LSB = lsb_first;
            Mode = spi_mode;
            Rate = spi_rate;
            TD = data;
            DAV = 1;
            @(posedge Clk);
            #1;
            DAV = 0;
        end
    endtask
    
    // Task to check MOSI during transmission
    task check_mosi_shift;
        input [8:0] data;
        input lsb_first;
        input [1:0] spi_mode;
        input [2:0] spi_rate;
        integer i;
        reg [8:0] osr_expected;
        reg mosi_expected;
        integer timeout_count;
        reg prev_sck;
        begin
            // Initialize expected OSR
            osr_expected = data;
            
            // Wait for SS to go low (start of transfer)
            timeout_count = 0;
            while (SS !== 0) begin
                @(posedge Clk);
                timeout_count++;
                if (timeout_count > 1000) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] SS never asserted"); end
                end
            end
            
            // Wait for first SCK rising edge (shift event)
            timeout_count = 0;
            while (SCK !== 1'b1) begin
                @(posedge Clk);
                timeout_count++;
                if (timeout_count > 1000) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] SCK never goes high"); end
                end
            end
            #1;
            
            // Check each bit
            for (i = 0; i < 9; i++) begin
                // Determine expected MOSI based on direction
                if (lsb_first)
                    mosi_expected = osr_expected[0];
                else
                    mosi_expected = osr_expected[8];
                
                // Sample MOSI after shift event
                #1;
                if (MOSI !== mosi_expected) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] MOSI mismatch at bit %0d: expected %b, got %b", i, mosi_expected, MOSI); end
                end
                
                // Update expected OSR after shift
                if (lsb_first)
                    osr_expected = osr_expected >> 1;
                else
                    osr_expected = osr_expected << 1;
                
                // Wait for next SCK rising edge (next shift event)
                if (i < 8) begin
                    timeout_count = 0;
                    prev_sck = SCK;
                    while (SCK !== 1'b1 || prev_sck === 1'b1) begin
                        prev_sck = SCK;
                        @(posedge Clk);
                        timeout_count++;
                        if (timeout_count > 1000) begin
                            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] SCK never goes high at bit %0d", i+1); end
                        end
                    end
                    #1;
                end
            end
            
            // Wait for transfer to complete
            timeout_count = 0;
            while (FWE !== 1) begin
                @(posedge Clk);
                timeout_count++;
                if (timeout_count > 1000) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] FWE never asserted"); end
                end
            end
            @(posedge Clk);
            #1;
        end
    endtask
    
    // Test 1: LSB-first shift
    task test_lsb_first_shift;
        begin
            $display("Testing LSB-first shift...");
            reset_dut();
            test_td = 9'b101100101;
            test_lsb = 1;
            start_transfer(test_td, test_lsb, 2'b00, 3'b111);
            check_mosi_shift(test_td, test_lsb, 2'b00, 3'b111);
            test_count++;
        end
    endtask
    
    // Test 2: MSB-first shift
    task test_msb_first_shift;
        begin
            $display("Testing MSB-first shift...");
            reset_dut();
            test_td = 9'b101100101;
            test_lsb = 0;
            start_transfer(test_td, test_lsb, 2'b00, 3'b111);
            check_mosi_shift(test_td, test_lsb, 2'b00, 3'b111);
            test_count++;
        end
    endtask
    
    // Test 3: MOSI LSB output specific pattern
    task test_mosi_lsb_output;
        begin
            $display("Testing MOSI LSB output...");
            reset_dut();
            test_td = 9'b000000001; // LSB = 1
            test_lsb = 1;
            start_transfer(test_td, test_lsb, 2'b00, 3'b111);
            check_mosi_shift(test_td, test_lsb, 2'b00, 3'b111);
            test_count++;
        end
    endtask
    
    // Test 4: MOSI MSB output specific pattern
    task test_mosi_msb_output;
        begin
            $display("Testing MOSI MSB output...");
            reset_dut();
            test_td = 9'b100000000; // MSB = 1
            test_lsb = 0;
            start_transfer(test_td, test_lsb, 2'b00, 3'b111);
            check_mosi_shift(test_td, test_lsb, 2'b00, 3'b111);
            test_count++;
        end
    endtask
    
    // Test 5: MOSI LSB zero
    task test_mosi_lsb_zero;
        begin
            $display("Testing MOSI LSB zero...");
            reset_dut();
            test_td = 9'b111111110; // LSB = 0
            test_lsb = 1;
            start_transfer(test_td, test_lsb, 2'b00, 3'b111);
            check_mosi_shift(test_td, test_lsb, 2'b00, 3'b111);
            test_count++;
        end
    endtask
    
    // Test 6: MOSI MSB zero
    task test_mosi_msb_zero;
        begin
            $display("Testing MOSI MSB zero...");
            reset_dut();
            test_td = 9'b011111111; // MSB = 0
            test_lsb = 0;
            start_transfer(test_td, test_lsb, 2'b00, 3'b111);
            check_mosi_shift(test_td, test_lsb, 2'b00, 3'b111);
            test_count++;
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        Rst = 0;
        DAV = 0;
        LSB = 0;
        Mode = 2'b00;
        Rate = 3'b111;
        TD = 9'h000;
        MISO = 0;
        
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
    
    // Task to wait for FWE assertion with timeout
    task wait_for_fwe;
        begin
            integer wait_count;
            wait_count = 0;
            while (FWE !== 1'b1) begin
                @(posedge Clk);
                wait_count = wait_count + 1;
                if (wait_count > 1000) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] FWE never asserted"); end
                end
            end
            #1;
        end
    endtask
    
    // Task to perform a full SPI transaction with MISO pattern
    // LSB_first: 1 for LSB-first, 0 for MSB-first
    // miso_pattern: 8-bit pattern to drive on MISO during transaction
    task spi_transaction;
        input LSB_first;
        input [7:0] miso_pattern;
        begin
            integer i;
            integer wait_count;
            reg [7:0] expected_pattern;
            
            // Configure
            LSB = LSB_first;
            Mode = 2'b00; // CPOL=0, CPHA=0
            Rate = 3'b000; // fastest rate
            DAV = 0;
            TD = 9'b0;
            
            // Start transaction
            @(posedge Clk);
            #1;
            DAV = 1;
            TD = 9'b0; // don't care for shift-in test
            @(posedge Clk);
            #1;
            DAV = 0;
            
            // Wait for SS to go low (transaction start) with timeout
            wait_count = 0;
            while (SS !== 1'b0) begin
                @(posedge Clk);
                wait_count = wait_count + 1;
                if (wait_count > 100) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] SS never asserted low"); end
                end
            end
            #1;
            
            // Drive MISO bits according to direction
            // For CPHA=0, data is sampled on rising edge of SCK
            // Drive MISO on falling edge of SCK (or before rising edge)
            // Use Clk edges to synchronize with SCK generation
            for (i = 0; i < 8; i = i + 1) begin
                // Wait for a falling edge of SCK (or low phase)
                // Since SCK toggles fast, use Clk-based synchronization
                // Drive MISO at a safe point before the sampling edge
                
                // Wait for SCK to be low (start of bit period)
                wait_count = 0;
                while (SCK !== 1'b0) begin
                    @(posedge Clk);
                    #1;
                    wait_count = wait_count + 1;
                    if (wait_count > 200) begin
                        begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] SCK never went low"); end
                    end
                end
                #1;
                
                // Set MISO for this bit
                if (LSB_first)
                    MISO = miso_pattern[i];
                else
                    MISO = miso_pattern[7-i];
                
                // Wait for rising edge (sampling edge)
                // Use a fixed delay based on Clk to ensure we catch the edge
                wait_count = 0;
                while (SCK !== 1'b1) begin
                    @(posedge Clk);
                    #1;
                    wait_count = wait_count + 1;
                    if (wait_count > 200) begin
                        begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] SCK never went high"); end
                    end
                end
                #1;
            end
            
            // Wait for transaction completion
            wait_for_fwe;
            
            // Capture expected value
            expected_pattern = miso_pattern;
            
            // Check RD
            if (RD !== expected_pattern) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] RD mismatch: expected %02h, got %02h", expected_pattern, RD); end
            end
            
            // Wait for SS to go high with timeout
            wait_count = 0;
            while (SS !== 1'b1) begin
                @(posedge Clk);
                wait_count = wait_count + 1;
                if (wait_count > 100) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] SS never went high"); end
                end
            end
            @(posedge Clk);
            #1;
        end
    endtask
    
    // Test 1: LSB-first capture with alternating pattern
    task test_lsb_first_capture;
        begin
            $display("Testing LSB-first capture...");
            reset_dut;
            spi_transaction(1, 8'b10101010);
            test_count = test_count + 1;
        end
    endtask
    
    // Test 2: MSB-first capture with alternating pattern
    task test_msb_first_capture;
        begin
            $display("Testing MSB-first capture...");
            reset_dut;
            spi_transaction(0, 8'b10101010);
            test_count = test_count + 1;
        end
    endtask
    
    // Test 3: MISO captured high (all ones)
    task test_miso_captured_high;
        begin
            $display("Testing MISO captured high...");
            reset_dut;
            spi_transaction(1, 8'b11111111);
            test_count = test_count + 1;
        end
    endtask
    
    // Test 4: MISO captured low (all zeros)
    task test_miso_captured_low;
        begin
            $display("Testing MISO captured low...");
            reset_dut;
            spi_transaction(0, 8'b00000000);
            test_count = test_count + 1;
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
        
        // Run tests
        test_lsb_first_capture;
        test_msb_first_capture;
        test_miso_captured_high;
        test_miso_captured_low;
        
        // All tests passed
        $display("PASS: [REQ_DATA_SHIFT_IN]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #200000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] Testbench timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_BIT_COUNTING =====
module tb_REQ_BIT_COUNTING;
    reg __req_done = 1'b0;
    // DUT interface signals
    logic Rst, Clk, LSB, DAV, MISO;
    logic [1:0] Mode;
    logic [2:0] Rate;
    logic [8:0] TD;
    logic FRE, FWE, SS, SCK, MOSI;
    logic [7:0] RD;
    
    // Testbench control
    integer errors = 0;
    logic [7:0] expected_rd;
    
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
    task reset_dut();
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
    endtask
    
    // Task to wait for a specific number of clock cycles
    task wait_cycles(input int cycles);
        repeat(cycles) @(negedge Clk);
    endtask
    
    // Task to start a transfer
    task start_transfer(input [8:0] data, input logic lsb, input logic [1:0] mode, input logic [2:0] rate);
        LSB = lsb;
        Mode = mode;
        Rate = rate;
        TD = data;
        @(negedge Clk);
        DAV = 1;
        @(negedge Clk);
        DAV = 0;
    endtask
    
    // Task to check bit counter behavior
    task check_bit_counter();
        int sck_edges;
        logic [7:0] received_bits;
        logic [7:0] expected_bits;
        
        // Wait for SS to go low
        wait(SS == 0);
        
        // Count SCK edges and capture MOSI data
        sck_edges = 0;
        received_bits = 0;
        
        // Sample MOSI on each SCK edge
        for (int i = 0; i < 8; i++) begin
            @(posedge SCK);
            received_bits[i] = MOSI;
            sck_edges++;
        end
        
        // Check that we got 8 SCK edges
        if (sck_edges != 8) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] Expected 8 SCK edges, got %0d", sck_edges); end
        end
        
        // Check that FRE is asserted after transfer
        wait(FRE == 1);
        
        // Check FWE is asserted
        if (FWE !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] FWE not asserted after transfer"); end
        end
        
        // Check SS goes high after transfer
        wait(SS == 1);
    endtask
    
    // Test 1: bit_counter_reset - Verify counter resets to 7 on new transfer
    task test_bit_counter_reset();
        $display("Testing bit_counter_reset...");
        reset_dut();
        
        // Start first transfer
        start_transfer(9'h0AA, 0, 2'b00, 3'b000);
        check_bit_counter();
        
        // Start second transfer immediately - counter should reset
        start_transfer(9'h055, 0, 2'b00, 3'b000);
        check_bit_counter();
        
        $display("bit_counter_reset test passed");
    endtask
    
    // Test 2: bit_counter_decrement - Verify counter decrements on each bit
    task test_bit_counter_decrement();
        logic [7:0] expected_seq;
        logic [7:0] actual_seq;
        
        $display("Testing bit_counter_decrement...");
        reset_dut();
        
        // Start transfer with known data pattern
        // MSB first: 0xAA = 10101010
        start_transfer(9'h0AA, 0, 2'b00, 3'b000);
        
        // Wait for SS low
        wait(SS == 0);
        
        // Check MOSI sequence for MSB-first
        // Expected: 1,0,1,0,1,0,1,0
        expected_seq = 8'b10101010;
        actual_seq = 0;
        
        for (int i = 0; i < 8; i++) begin
            @(posedge SCK);
            actual_seq[i] = MOSI;
        end
        
        if (actual_seq !== expected_seq) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] MOSI sequence mismatch. Expected %b, got %b", expected_seq, actual_seq); end
        end
        
        // Wait for transfer completion
        wait(FRE == 1);
        wait(SS == 1);
        
        $display("bit_counter_decrement test passed");
    endtask
    
    // Test 3: terminal_count_reached - Verify TC_BitCnt when counter reaches zero
    task test_terminal_count_reached();
        int edge_count;
        
        $display("Testing terminal_count_reached...");
        reset_dut();
        
        // Start transfer
        start_transfer(9'h0FF, 0, 2'b00, 3'b000);
        
        // Wait for SS low
        wait(SS == 0);
        
        // Count SCK edges - should be exactly 8
        edge_count = 0;
        while (SS == 0) begin
            @(posedge SCK);
            edge_count++;
            if (edge_count > 8) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] More than 8 SCK edges before SS goes high"); end
            end
        end
        
        if (edge_count != 8) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] Expected 8 SCK edges, got %0d", edge_count); end
        end
        
        // Verify FRE and FWE are asserted
        if (FRE !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] FRE not asserted after terminal count"); end
        end
        if (FWE !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] FWE not asserted after terminal count"); end
        end
        
        $display("terminal_count_reached test passed");
    endtask
    
    // Test LSB-first mode
    task test_lsb_first();
        logic [7:0] expected_seq;
        logic [7:0] actual_seq;
        
        $display("Testing LSB-first mode...");
        reset_dut();
        
        // Start transfer with LSB first: 0xAA = 10101010, LSB first = 01010101
        start_transfer(9'h0AA, 1, 2'b00, 3'b000);
        
        wait(SS == 0);
        
        expected_seq = 8'b01010101;
        actual_seq = 0;
        
        for (int i = 0; i < 8; i++) begin
            @(posedge SCK);
            actual_seq[i] = MOSI;
        end
        
        if (actual_seq !== expected_seq) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] LSB-first MOSI sequence mismatch. Expected %b, got %b", expected_seq, actual_seq); end
        end
        
        wait(FRE == 1);
        wait(SS == 1);
        
        $display("LSB-first test passed");
    endtask
    
    // Test different SPI modes
    task test_spi_modes();
        int edge_count;
        
        $display("Testing SPI modes...");
        
        // Test mode 1 (CPOL=0, CPHA=1)
        reset_dut();
        start_transfer(9'h0AA, 0, 2'b01, 3'b000);
        wait(SS == 0);
        edge_count = 0;
        while (SS == 0) begin
            @(posedge SCK);
            edge_count++;
            if (edge_count > 8) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] Mode 1: More than 8 SCK edges"); end
            end
        end
        if (edge_count != 8) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] Mode 1: Expected 8 SCK edges, got %0d", edge_count); end
        end
        
        // Test mode 2 (CPOL=1, CPHA=0)
        reset_dut();
        start_transfer(9'h0AA, 0, 2'b10, 3'b000);
        wait(SS == 0);
        edge_count = 0;
        while (SS == 0) begin
            @(posedge SCK);
            edge_count++;
            if (edge_count > 8) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] Mode 2: More than 8 SCK edges"); end
            end
        end
        if (edge_count != 8) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] Mode 2: Expected 8 SCK edges, got %0d", edge_count); end
        end
        
        // Test mode 3 (CPOL=1, CPHA=1)
        reset_dut();
        start_transfer(9'h0AA, 0, 2'b11, 3'b000);
        wait(SS == 0);
        edge_count = 0;
        while (SS == 0) begin
            @(posedge SCK);
            edge_count++;
            if (edge_count > 8) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] Mode 3: More than 8 SCK edges"); end
            end
        end
        if (edge_count != 8) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] Mode 3: Expected 8 SCK edges, got %0d", edge_count); end
        end
        
        $display("SPI modes test passed");
    endtask
    
    // Test different rates
    task test_rates();
        int edge_count;
        
        $display("Testing rates...");
        
        // Test rate 1
        reset_dut();
        start_transfer(9'h0AA, 0, 2'b00, 3'b001);
        wait(SS == 0);
        edge_count = 0;
        while (SS == 0) begin
            @(posedge SCK);
            edge_count++;
            if (edge_count > 8) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] Rate 1: More than 8 SCK edges"); end
            end
        end
        if (edge_count != 8) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] Rate 1: Expected 8 SCK edges, got %0d", edge_count); end
        end
        
        // Test rate 7 (max)
        reset_dut();
        start_transfer(9'h0AA, 0, 2'b00, 3'b111);
        wait(SS == 0);
        edge_count = 0;
        while (SS == 0) begin
            @(posedge SCK);
            edge_count++;
            if (edge_count > 8) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] Rate 7: More than 8 SCK edges"); end
            end
        end
        if (edge_count != 8) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] Rate 7: Expected 8 SCK edges, got %0d", edge_count); end
        end
        
        $display("Rates test passed");
    endtask
    
    // Test data reception
    task test_data_reception();
        $display("Testing data reception...");
        reset_dut();
        
        // Set MISO data pattern
        MISO = 1;
        
        // Start transfer
        start_transfer(9'h000, 0, 2'b00, 3'b000);
        
        // Wait for completion
        wait(FWE == 1);
        
        // Check RD value - should be 0xFF if MISO was high for all bits
        if (RD !== 8'hFF) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] Received data mismatch. Expected 0xFF, got 0x%02h", RD); end
        end
        
        // Test with MISO low
        reset_dut();
        MISO = 0;
        start_transfer(9'h000, 0, 2'b00, 3'b000);
        wait(FWE == 1);
        
        if (RD !== 8'h00) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] Received data mismatch. Expected 0x00, got 0x%02h", RD); end
        end
        
        $display("Data reception test passed");
    endtask
    
    // Main test sequence
    initial begin
        Clk = 0;
        Rst = 0;
        DAV = 0;
        LSB = 0;
        Mode = 2'b00;
        Rate = 3'b000;
        TD = 9'h000;
        MISO = 0;
        
        // Run all tests
        test_bit_counter_reset();
        test_bit_counter_decrement();
        test_terminal_count_reached();
        test_lsb_first();
        test_spi_modes();
        test_rates();
        test_data_reception();
        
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

// ===== Requirement Group: REQ_FIFO_WRITE_ENABLE =====
module tb_REQ_FIFO_WRITE_ENABLE;
    reg __req_done = 1'b0;
    // DUT interface signals
    logic Rst, Clk, LSB, DAV, MISO;
    logic [1:0] Mode;
    logic [2:0] Rate;
    logic [8:0] TD;
    logic FRE, FWE;
    logic [7:0] RD;
    logic SS, SCK, MOSI;
    
    // Testbench control
    logic [7:0] expected_RD;
    int timeout_count;
    
    // Clock generation
    initial Clk = 0;
    always #5 Clk = ~Clk; // 10ns period
    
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
        @(negedge Clk);
        @(negedge Clk);
        Rst = 0;
        @(negedge Clk);
        @(negedge Clk);
    endtask
    
    // Task to wait for a specific number of clock cycles
    task wait_cycles(int n);
        repeat(n) @(negedge Clk);
    endtask
    
    // Task to wait for FWE with timeout
    task wait_for_fwe(input string scenario);
        timeout_count = 0;
        while (FWE !== 1'b1) begin
            @(negedge Clk);
            timeout_count++;
            if (timeout_count > 10000) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] %s: Timeout waiting for FWE", scenario); end
            end
        end
    endtask
    
    // Task to drive MISO data based on system clock cycles
    task drive_miso_data(
        input [7:0] rx_data,
        input logic lsb_first,
        input logic [1:0] spi_mode,
        input logic [2:0] spi_rate
    );
        int bit_idx;
        logic [7:0] data_to_send;
        int cycles_per_bit;
        
        // Determine cycles per bit based on rate
        case (spi_rate)
            3'b000: cycles_per_bit = 2;
            3'b001: cycles_per_bit = 4;
            3'b010: cycles_per_bit = 8;
            3'b011: cycles_per_bit = 16;
            3'b100: cycles_per_bit = 32;
            3'b101: cycles_per_bit = 64;
            3'b110: cycles_per_bit = 128;
            3'b111: cycles_per_bit = 256;
            default: cycles_per_bit = 2;
        endcase
        
        // Wait for SS to go low
        timeout_count = 0;
        while (SS !== 1'b0) begin
            @(negedge Clk);
            timeout_count++;
            if (timeout_count > 1000) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] Timeout waiting for SS low"); end
            end
        end
        
        // Drive MISO bits synchronized with system clock
        for (bit_idx = 0; bit_idx < 8; bit_idx++) begin
            // Determine which bit to send
            if (lsb_first) begin
                MISO = rx_data[bit_idx];
            end else begin
                MISO = rx_data[7 - bit_idx];
            end
            
            // Wait for appropriate number of clock cycles
            wait_cycles(cycles_per_bit);
        end
        
        // Hold MISO stable after transfer
        MISO = 0;
    endtask
    
    // Task to check FWE after a full byte transfer
    task check_fwe_after_transfer(
        input [7:0] tx_data,
        input [7:0] rx_data,
        input logic lsb_first,
        input logic [1:0] spi_mode,
        input logic [2:0] spi_rate,
        input string scenario
    );
        // Configure
        LSB = lsb_first;
        Mode = spi_mode;
        Rate = spi_rate;
        TD = {1'b0, tx_data};
        
        // Start transfer
        DAV = 1;
        @(negedge Clk);
        DAV = 0;
        
        // Drive MISO data in parallel with transfer
        fork
            drive_miso_data(rx_data, lsb_first, spi_mode, spi_rate);
            wait_for_fwe(scenario);
        join
        
        // Check FWE should be high after full byte received
        if (FWE !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] %s: FWE not asserted after full byte transfer", scenario); end
        end
        
        // Check RD matches expected
        if (RD !== rx_data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] %s: RD mismatch, expected %02h got %02h", scenario, rx_data, RD); end
        end
        
        // Check FRE should be high too
        if (FRE !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] %s: FRE not asserted after full byte transfer", scenario); end
        end
        
        // Wait for FWE to deassert (should happen after next clock)
        wait_cycles(2);
        if (FWE !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] %s: FWE not deasserted after read", scenario); end
        end
    endtask
    
    // Task to check FWE is not asserted prematurely
    task check_fwe_not_ready(
        input [7:0] tx_data,
        input logic lsb_first,
        input logic [1:0] spi_mode,
        input logic [2:0] spi_rate,
        input string scenario
    );
        // Configure
        LSB = lsb_first;
        Mode = spi_mode;
        Rate = spi_rate;
        TD = {1'b0, tx_data};
        MISO = 0;
        
        // Start transfer
        DAV = 1;
        @(negedge Clk);
        DAV = 0;
        
        // Wait for SS to go low (transfer start)
        timeout_count = 0;
        while (SS !== 1'b0) begin
            @(negedge Clk);
            timeout_count++;
            if (timeout_count > 1000) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] %s: Timeout waiting for SS low", scenario); end
            end
        end
        
        // Check FWE should be low during transfer (before completion)
        wait_cycles(4); // Wait a few cycles but not full transfer
        if (FWE !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] %s: FWE asserted before full byte received", scenario); end
        end
        
        // Complete the transfer by waiting for FWE
        wait_for_fwe(scenario);
        
        if (FWE !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] %s: FWE not asserted after full byte", scenario); end
        end
        wait_cycles(2);
    endtask
    
    // Main test sequence
    initial begin
        // Initialize
        Rst = 0;
        LSB = 0;
        Mode = 2'b00;
        Rate = 3'b000;
        DAV = 0;
        TD = 9'b0;
        MISO = 0;
        
        // Reset DUT
        reset_dut();
        
        // Test 1: fifo_write_ready - MSB first, Mode 0, fastest rate
        $display("Testing fifo_write_ready - MSB first, Mode 0");
        check_fwe_after_transfer(8'hA5, 8'h5A, 0, 2'b00, 3'b000, "MSB_Mode0");
        
        // Test 2: fifo_write_ready - LSB first, Mode 0
        $display("Testing fifo_write_ready - LSB first, Mode 0");
        check_fwe_after_transfer(8'hA5, 8'h5A, 1, 2'b00, 3'b000, "LSB_Mode0");
        
        // Test 3: fifo_write_ready - MSB first, Mode 1
        $display("Testing fifo_write_ready - MSB first, Mode 1");
        check_fwe_after_transfer(8'hA5, 8'h5A, 0, 2'b01, 3'b000, "MSB_Mode1");
        
        // Test 4: fifo_write_ready - LSB first, Mode 1
        $display("Testing fifo_write_ready - LSB first, Mode 1");
        check_fwe_after_transfer(8'hA5, 8'h5A, 1, 2'b01, 3'b000, "LSB_Mode1");
        
        // Test 5: fifo_write_ready - MSB first, Mode 2
        $display("Testing fifo_write_ready - MSB first, Mode 2");
        check_fwe_after_transfer(8'hA5, 8'h5A, 0, 2'b10, 3'b000, "MSB_Mode2");
        
        // Test 6: fifo_write_ready - LSB first, Mode 2
        $display("Testing fifo_write_ready - LSB first, Mode 2");
        check_fwe_after_transfer(8'hA5, 8'h5A, 1, 2'b10, 3'b000, "LSB_Mode2");
        
        // Test 7: fifo_write_ready - MSB first, Mode 3
        $display("Testing fifo_write_ready - MSB first, Mode 3");
        check_fwe_after_transfer(8'hA5, 8'h5A, 0, 2'b11, 3'b000, "MSB_Mode3");
        
        // Test 8: fifo_write_ready - LSB first, Mode 3
        $display("Testing fifo_write_ready - LSB first, Mode 3");
        check_fwe_after_transfer(8'hA5, 8'h5A, 1, 2'b11, 3'b000, "LSB_Mode3");
        
        // Test 9: fifo_write_ready - different data patterns
        $display("Testing fifo_write_ready - data patterns");
        check_fwe_after_transfer(8'h00, 8'hFF, 0, 2'b00, 3'b000, "Data_00_FF");
        check_fwe_after_transfer(8'hFF, 8'h00, 0, 2'b00, 3'b000, "Data_FF_00");
        check_fwe_after_transfer(8'h55, 8'hAA, 1, 2'b00, 3'b000, "Data_55_AA");
        
        // Test 10: fifo_write_ready - different rates
        $display("Testing fifo_write_ready - rates");
        check_fwe_after_transfer(8'hA5, 8'h5A, 0, 2'b00, 3'b001, "Rate1");
        check_fwe_after_transfer(8'hA5, 8'h5A, 0, 2'b00, 3'b010, "Rate2");
        check_fwe_after_transfer(8'hA5, 8'h5A, 0, 2'b00, 3'b011, "Rate3");
        check_fwe_after_transfer(8'hA5, 8'h5A, 0, 2'b00, 3'b100, "Rate4");
        check_fwe_after_transfer(8'hA5, 8'h5A, 0, 2'b00, 3'b101, "Rate5");
        check_fwe_after_transfer(8'hA5, 8'h5A, 0, 2'b00, 3'b110, "Rate6");
        check_fwe_after_transfer(8'hA5, 8'h5A, 0, 2'b00, 3'b111, "Rate7");
        
        // Test 11: fifo_write_not_ready - FWE should be low during transfer
        $display("Testing fifo_write_not_ready");
        check_fwe_not_ready(8'hA5, 0, 2'b00, 3'b000, "NotReady_MSB_Mode0");
        check_fwe_not_ready(8'hA5, 1, 2'b00, 3'b000, "NotReady_LSB_Mode0");
        check_fwe_not_ready(8'hA5, 0, 2'b01, 3'b000, "NotReady_MSB_Mode1");
        check_fwe_not_ready(8'hA5, 1, 2'b01, 3'b000, "NotReady_LSB_Mode1");
        
        // Test 12: FWE should not be asserted when no transfer
        $display("Testing FWE not asserted without transfer");
        DAV = 0;
        wait_cycles(5);
        if (FWE !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] FWE asserted without transfer"); end
        end
        
        // Test 13: FWE after reset
        $display("Testing FWE after reset");
        reset_dut();
        if (FWE !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] FWE not low after reset"); end
        end
        
        // All tests passed
        $display("PASS: [REQ_FIFO_WRITE_ENABLE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #200000;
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
    tb_REQ_DATA_SHIFT_OUT u_REQ_DATA_SHIFT_OUT();
    tb_REQ_DATA_SHIFT_IN u_REQ_DATA_SHIFT_IN();
    tb_REQ_BIT_COUNTING u_REQ_BIT_COUNTING();
    tb_REQ_FIFO_WRITE_ENABLE u_REQ_FIFO_WRITE_ENABLE();

    initial begin
        wait (u_REQ_RESET_INIT.__req_done && u_REQ_CONFIG_CAPTURE.__req_done && u_REQ_LOAD_AND_START.__req_done && u_REQ_CLOCK_DIVIDER.__req_done && u_REQ_SCK_GENERATION.__req_done && u_REQ_DATA_SHIFT_OUT.__req_done && u_REQ_DATA_SHIFT_IN.__req_done && u_REQ_BIT_COUNTING.__req_done && u_REQ_FIFO_WRITE_ENABLE.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
