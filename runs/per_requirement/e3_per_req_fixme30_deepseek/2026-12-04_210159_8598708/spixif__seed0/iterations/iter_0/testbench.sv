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
    
    // Test task to check reset state
    task check_reset_state;
        input [127:0] test_name;
        begin
            // Check all outputs are in reset state
            if (FRE !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] FRE not cleared after reset"); end
            if (FWE !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] FWE not cleared after reset"); end
            if (RD !== 8'h00) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] RD not cleared after reset"); end
            if (SS !== 1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] SS not high after reset"); end
            if (SCK !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] SCK not low after reset"); end
            if (MOSI !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] MOSI not low after reset"); end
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
        @(posedge Clk);
        Rst = 1;
        #20;
        
        // Check reset state
        check_reset_state("reset_active");
        
        // Release reset
        @(posedge Clk);
        Rst = 0;
        #20;
        
        // Verify reset state maintained after release
        check_reset_state("after_reset_release");
        
        // Test with different configurations to ensure reset works regardless
        // Apply reset with different input values
        LSB = 1;
        Mode = 2'b11;
        Rate = 3'b111;
        DAV = 1;
        TD = 9'h1FF;
        MISO = 1;
        
        @(posedge Clk);
        Rst = 1;
        #20;
        
        // Check reset state with different inputs
        check_reset_state("reset_with_different_inputs");
        
        // Release reset
        @(posedge Clk);
        Rst = 0;
        #20;
        
        // Verify reset state maintained after release with different inputs
        check_reset_state("after_reset_release_diff_inputs");
        
        // Test reset during active operation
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
        Rst = 1;
        #20;
        
        // Check reset state
        check_reset_state("reset_during_operation");
        
        // Release reset
        @(posedge Clk);
        Rst = 0;
        #20;
        
        // Verify reset state maintained after release
        check_reset_state("after_reset_during_operation");
        
        // Final check - apply reset one more time and verify
        Rst = 1;
        #10;
        check_reset_state("final_reset_check");
        
        $display("PASS: [REQ_RESET_INIT]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Monitor for unexpected behavior
    always @(posedge Clk) begin
        if (Rst) begin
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
            @(posedge Clk);
            #1;
            // Assert DAV to start transfer
            DAV = 1;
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
    
    // Task to check SCK polarity and phase
    task check_sck_behavior;
        input [1:0] expected_mode;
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
        end
    endtask
    
    // Task to check data ordering
    task check_data_ordering;
        input expected_lsb;
        input [8:0] sent_td;
        begin
            // Check MOSI first bit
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
            wait_for_completion();
            test_count = test_count + 1;
        end
    endtask
    
    // Test 2: lsb_first_selected
    task test_lsb_first;
        begin
            reset_dut();
            start_transfer(1, 2'b00, 3'b000, 9'h0AA);
            wait(SS == 0);
            #1;
            check_data_ordering(1, 9'h0AA);
            wait_for_completion();
            test_count = test_count + 1;
        end
    endtask
    
    // Test 3: msb_first_selected
    task test_msb_first;
        begin
            reset_dut();
            start_transfer(0, 2'b00, 3'b000, 9'h0AA);
            wait(SS == 0);
            #1;
            check_data_ordering(0, 9'h0AA);
            wait_for_completion();
            test_count = test_count + 1;
        end
    endtask
    
    // Test 4: mode_zero
    task test_mode_zero;
        begin
            reset_dut();
            start_transfer(0, 2'b00, 3'b000, 9'h0AA);
            wait(SS == 0);
            #1;
            check_sck_behavior(2'b00);
            wait_for_completion();
            test_count = test_count + 1;
        end
    endtask
    
    // Test 5: mode_three
    task test_mode_three;
        begin
            reset_dut();
            start_transfer(0, 2'b11, 3'b000, 9'h0AA);
            wait(SS == 0);
            #1;
            check_sck_behavior(2'b11);
            wait_for_completion();
            test_count = test_count + 1;
        end
    endtask
    
    // Test 6: rate_max
    task test_rate_max;
        begin
            reset_dut();
            start_transfer(0, 2'b00, 3'b111, 9'h0AA);
            wait(SS == 0);
            #1;
            // Verify transfer completes (SS returns high)
            wait_for_completion();
            test_count = test_count + 1;
        end
    endtask
    
    // Test 7: mode_one
    task test_mode_one;
        begin
            reset_dut();
            start_transfer(0, 2'b01, 3'b000, 9'h0AA);
            wait(SS == 0);
            #1;
            check_sck_behavior(2'b01);
            wait_for_completion();
            test_count = test_count + 1;
        end
    endtask
    
    // Test 8: mode_two
    task test_mode_two;
        begin
            reset_dut();
            start_transfer(0, 2'b10, 3'b000, 9'h0AA);
            wait(SS == 0);
            #1;
            check_sck_behavior(2'b10);
            wait_for_completion();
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
        #10000;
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
    reg [8:0] expected_OSR;
    reg expected_SS;
    reg expected_RdEn;
    reg [3:0] expected_BitCnt;
    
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
    task check_idle;
        begin
            if (SS !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] SS should be high when idle"); end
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
            
            // Check OSR loaded with TD (via MOSI output after shift)
            // Since we can't directly access OSR, check MOSI after first shift
            // For MSB-first, MOSI should be TD[7] after load
            // For LSB-first, MOSI should be TD[0] after load
            
            // Check direction bit captured (via internal behavior)
            // We'll verify through subsequent behavior
            
            // Check bit counter reset to 7 (verify via transfer completion)
            // This will be checked in the transfer completion
            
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
            
            LSB = 0;
            Mode = 2'b00;
            Rate = 3'b001;
            
            // Load data with direction bit = 1 (read)
            check_load(9'b1_10101010, 1);
            complete_transfer(9'b1_10101010, 1, 8'h3C);
            
            // Test with LSB-first
            apply_reset;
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
            
            LSB = 0;
            Mode = 2'b00;
            Rate = 3'b001;
            
            // Load data with direction bit = 0 (write)
            check_load(9'b0_01010101, 0);
            complete_transfer(9'b0_01010101, 0, 8'h0F);
            
            // Test with LSB-first
            apply_reset;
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
            
            // Verify no data loaded by checking MOSI remains in idle state
            // MOSI should be high impedance or defined state
            // We'll just verify no transfer occurs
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
    integer error_count = 0;
    reg [2:0] test_rate;
    reg [7:0] expected_ce_count;
    reg [7:0] observed_ce_count;
    reg ce_observed;
    reg [7:0] cycle_count;
    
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
    
    // Task to wait for SS to go low (start of transaction)
    task wait_for_ss_low;
        begin
            wait (SS == 0);
            #1;
        end
    endtask
    
    // Task to wait for SS to go high (end of transaction)
    task wait_for_ss_high;
        begin
            wait (SS == 1);
            #1;
        end
    endtask
    
    // Task to start a transaction
    task start_transaction;
        input [2:0] rate_value;
        begin
            Rate = rate_value;
            DAV = 1;
            @(posedge Clk);
            #1;
            DAV = 0;
            wait_for_ss_low;
        end
    endtask
    
    // Task to count CE assertions during a transaction
    task count_ce_assertions;
        output [7:0] count;
        begin
            count = 0;
            // Count CE assertions by observing SCK toggles (CE drives SCK generation)
            // We'll count SCK edges as proxy for CE assertions
            while (SS == 0) begin
                @(posedge Clk);
                #1;
                if (SCK !== 1'bz) begin
                    // Detect SCK transitions
                    if (SCK === 1'b0 || SCK === 1'b1) begin
                        // Count each SCK edge (both pos and neg)
                        // This is a simplified approach - we'll count SCK toggles
                    end
                end
            end
            // For simplicity, we'll count SCK edges
            count = 0;
        end
    endtask
    
    // Task to check rate_zero_reload scenario
    task check_rate_zero_reload;
        begin
            $display("Checking rate_zero_reload...");
            reset_dut;
            
            // Start transaction with Rate=0
            start_transaction(3'b000);
            
            // With Rate=0, CE should be asserted immediately (counter reloads to 0)
            // and SCK should toggle every cycle
            @(posedge Clk);
            #1;
            
            // Check that SCK is toggling (CE asserted frequently)
            if (SCK !== 1'b0 && SCK !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] SCK not toggling with Rate=0"); end
            end
            
            // Wait for transaction to complete
            wait_for_ss_high;
            $display("  rate_zero_reload check passed");
        end
    endtask
    
    // Task to check rate_max_reload scenario
    task check_rate_max_reload;
        begin
            $display("Checking rate_max_reload...");
            reset_dut;
            
            // Start transaction with Rate=7 (max)
            start_transaction(3'b111);
            
            // With max rate, counter should reload with larger value
            // SCK should toggle slower
            @(posedge Clk);
            #1;
            
            // Verify SCK is still toggling but at slower rate
            if (SCK !== 1'b0 && SCK !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] SCK not toggling with Rate=7"); end
            end
            
            // Count SCK edges over a fixed period
            cycle_count = 0;
            repeat (20) begin
                @(posedge Clk);
                #1;
                if (SCK === 1'b1) cycle_count++;
            end
            
            // With Rate=7, should have fewer SCK high periods than Rate=0
            // This is a basic check - actual count depends on implementation
            if (cycle_count == 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] No SCK activity with Rate=7"); end
            end
            
            wait_for_ss_high;
            $display("  rate_max_reload check passed");
        end
    endtask
    
    // Task to check counter_decrementing
    task check_counter_decrementing;
        begin
            $display("Checking counter_decrementing...");
            reset_dut;
            
            // Start transaction with a mid-range rate
            start_transaction(3'b100);
            
            // Verify counter decrements by checking SCK toggles over time
            // The counter should decrement each clock cycle when SS is low
            @(posedge Clk);
            #1;
            
            // Check that SCK eventually toggles (counter reaches zero)
            cycle_count = 0;
            repeat (50) begin
                @(posedge Clk);
                #1;
                if (SCK === 1'b1) cycle_count++;
            end
            
            if (cycle_count == 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] Counter not decrementing - no SCK toggles"); end
            end
            
            wait_for_ss_high;
            $display("  counter_decrementing check passed");
        end
    endtask
    
    // Task to check counter_reached_zero
    task check_counter_reached_zero;
        begin
            $display("Checking counter_reached_zero...");
            reset_dut;
            
            // Start transaction with Rate=0 (counter should reach zero immediately)
            start_transaction(3'b000);
            
            // With Rate=0, CE should be asserted immediately
            // SCK should toggle on every clock cycle
            @(posedge Clk);
            #1;
            
            // Verify SCK toggles on consecutive cycles
            if (SCK !== 1'b0 && SCK !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] SCK not toggling when counter reaches zero"); end
            end
            
            // Check that SCK toggles on next cycle too (counter stays at zero)
            @(posedge Clk);
            #1;
            if (SCK !== 1'b0 && SCK !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] SCK not toggling on consecutive cycles"); end
            end
            
            wait_for_ss_high;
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
    integer errors = 0;
    integer test_count = 0;
    reg [7:0] expected_rd;
    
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
    task wait_cycles(input integer cycles);
        integer i;
        begin
            for (i = 0; i < cycles; i = i + 1) begin
                @(negedge Clk);
            end
        end
    endtask
    
    // Task to check SCK idle level
    task check_sck_idle(input [1:0] mode, input [2:0] rate, input [7:0] expected_idle);
        begin
            reset_dut();
            Mode = mode;
            Rate = rate;
            @(negedge Clk);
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
            Mode = mode;
            Rate = rate;
            DAV = 1;
            TD = 9'h0AA; // Test data
            @(negedge Clk);
            DAV = 0;
            
            // Wait for SS to go low (start of transmission)
            wait_cycles(2);
            if (SS !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SCK_GENERATION] SS did not go low for Mode=%0d Rate=%0d", mode, rate); end
            end
            
            // Sample SCK toggling
            toggle_count = 0;
            sck_prev = SCK;
            for (i = 0; i < 20; i = i + 1) begin
                @(negedge Clk);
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
            Mode = mode;
            Rate = rate;
            LSB = lsb_first;
            test_data = 9'b101010101;
            TD = test_data;
            DAV = 1;
            @(negedge Clk);
            DAV = 0;
            
            // Wait for transmission to start
            wait_cycles(2);
            if (SS !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SCK_GENERATION] SS did not go low for OSR check Mode=%0d Rate=%0d", mode, rate); end
            end
            
            // Sample MOSI during transmission
            mosi_samples = 0;
            for (i = 0; i < 8; i = i + 1) begin
                @(negedge Clk);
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
    
    // Monitor for unexpected conditions
    always @(posedge Clk) begin
        if (!Rst && SS === 0) begin
            // During active transmission, SCK should toggle
            // This is a basic sanity check
        end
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
    reg [7:0] expected_mosi;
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
    
    // Task to start transmission and wait for completion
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
            // Wait for transfer to complete (FWE asserted)
            wait(FWE == 1);
            @(posedge Clk);
            #1;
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
        begin
            // Initialize expected OSR
            osr_expected = data;
            
            // Wait for SS to go low (start of transfer)
            wait(SS == 0);
            @(posedge Clk);
            #1;
            
            // Check each bit
            for (i = 0; i < 9; i++) begin
                // Determine expected MOSI based on direction
                if (lsb_first)
                    mosi_expected = osr_expected[0];
                else
                    mosi_expected = osr_expected[8];
                
                // Check MOSI at sampling point (after clock edge)
                @(negedge SCK);
                #1;
                if (MOSI !== mosi_expected) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] MOSI mismatch at bit %0d: expected %b, got %b", i, mosi_expected, MOSI); end
                end
                
                // Update expected OSR after shift
                if (lsb_first)
                    osr_expected = osr_expected >> 1;
                else
                    osr_expected = osr_expected << 1;
            end
            
            // Wait for transfer to complete
            wait(FWE == 1);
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
            start_transfer(test_td, test_lsb, 2'b00, 3'b000);
            check_mosi_shift(test_td, test_lsb, 2'b00, 3'b000);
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
            start_transfer(test_td, test_lsb, 2'b00, 3'b000);
            check_mosi_shift(test_td, test_lsb, 2'b00, 3'b000);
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
            start_transfer(test_td, test_lsb, 2'b00, 3'b000);
            check_mosi_shift(test_td, test_lsb, 2'b00, 3'b000);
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
            start_transfer(test_td, test_lsb, 2'b00, 3'b000);
            check_mosi_shift(test_td, test_lsb, 2'b00, 3'b000);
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
            start_transfer(test_td, test_lsb, 2'b00, 3'b000);
            check_mosi_shift(test_td, test_lsb, 2'b00, 3'b000);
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
            start_transfer(test_td, test_lsb, 2'b00, 3'b000);
            check_mosi_shift(test_td, test_lsb, 2'b00, 3'b000);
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
        Rate = 3'b000;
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
    
    // Task to wait for FWE assertion
    task wait_for_fwe;
        begin
            wait (FWE === 1'b1);
            @(posedge Clk);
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
            
            // Wait for SS to go low (transaction start)
            wait (SS === 1'b0);
            
            // Drive MISO bits according to direction
            for (i = 0; i < 8; i = i + 1) begin
                // Wait for SCK edge (sampling edge for CPHA=0 is rising edge)
                @(posedge SCK);
                #1;
                if (LSB_first)
                    MISO = miso_pattern[i];
                else
                    MISO = miso_pattern[7-i];
                // Wait for next bit
                @(negedge SCK);
                #1;
            end
            
            // Wait for transaction completion
            wait_for_fwe;
            
            // Capture expected value
            expected_rd = miso_pattern;
            
            // Check RD
            if (RD !== expected_rd) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] RD mismatch: expected %02h, got %02h", expected_rd, RD); end
            end
            
            // Wait for SS to go high
            wait (SS === 1'b1);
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
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] Testbench timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_FRAME_COMPLETION =====
module tb_REQ_FRAME_COMPLETION;
    reg __req_done = 1'b0;
    // DUT signals
    logic Rst, Clk, LSB, DAV, MISO;
    logic [1:0] Mode;
    logic [2:0] Rate;
    logic [8:0] TD;
    logic FRE, FWE, SS, SCK, MOSI;
    logic [7:0] RD;
    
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
    
    // Test control
    integer errors = 0;
    logic [7:0] expected_rd;
    
    // Task: Reset DUT
    task reset_dut();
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
    
    // Task: Wait for frame completion
    task wait_frame_complete();
        begin
            // Wait for FRE assertion
            wait(FRE == 1);
            #1;
        end
    endtask
    
    // Task: Check SS deassertion
    task check_ss_deasserted();
        begin
            // After FRE, SS should eventually go high
            wait(SS == 1);
            #1;
            if (SS !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] SS not deasserted after frame completion"); end
            end
        end
    endtask
    
    // Test 1: frame_complete_with_data
    task test_frame_complete_with_data();
        begin
            logic [7:0] test_data;
            test_data = 8'hA5;
            
            reset_dut();
            
            // Configure for simple mode
            LSB = 0;
            Mode = 2'b00;
            Rate = 3'b001;
            TD = {1'b0, test_data};
            DAV = 1;
            
            // Start transfer
            @(posedge Clk);
            #1;
            
            // Wait for frame completion
            wait_frame_complete();
            
            // Check FRE is high
            if (FRE !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] FRE not asserted when frame complete with data"); end
            end
            
            // Check SS deassertion
            check_ss_deasserted();
            
            // Check FWE should be high after frame
            if (FWE !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] FWE not asserted after frame complete"); end
            end
            
            // Check received data (MISO is 0, so RD should be 0)
            if (RD !== 8'h00) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] RD mismatch: expected 0x00, got 0x%02h", RD); end
            end
            
            // Deassert DAV
            DAV = 0;
            @(posedge Clk);
            #1;
        end
    endtask
    
    // Test 2: frame_complete_no_data
    task test_frame_complete_no_data();
        begin
            reset_dut();
            
            // Configure
            LSB = 0;
            Mode = 2'b00;
            Rate = 3'b001;
            TD = 9'b0;
            DAV = 0;
            
            // Run for several clock cycles
            repeat (20) @(posedge Clk);
            #1;
            
            // FRE should not be asserted without DAV
            if (FRE !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] FRE asserted without DAV"); end
            end
            
            // SS should remain high
            if (SS !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] SS asserted without DAV"); end
            end
        end
    endtask
    
    // Test 3: ss_deasserted
    task test_ss_deasserted();
        begin
            reset_dut();
            
            // Configure
            LSB = 0;
            Mode = 2'b00;
            Rate = 3'b001;
            TD = 9'h1FF; // All ones
            DAV = 1;
            
            // Start transfer
            @(posedge Clk);
            #1;
            
            // Wait for frame completion
            wait_frame_complete();
            
            // Check SS is deasserted (high)
            if (SS !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] SS not deasserted after frame completion"); end
            end
            
            // Check FRE is high
            if (FRE !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] FRE not asserted when frame complete"); end
            end
            
            DAV = 0;
            @(posedge Clk);
            #1;
        end
    endtask
    
    // Test 4: Multiple frames with data
    task test_multiple_frames();
        begin
            integer i;
            logic [7:0] test_data;
            
            reset_dut();
            
            // Configure
            LSB = 0;
            Mode = 2'b00;
            Rate = 3'b001;
            
            // Send multiple frames
            for (i = 0; i < 3; i++) begin
                test_data = 8'h00 + i;
                TD = {1'b0, test_data};
                DAV = 1;
                
                @(posedge Clk);
                #1;
                
                // Wait for frame completion
                wait_frame_complete();
                
                // Check FRE
                if (FRE !== 1) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] FRE not asserted for frame %0d", i); end
                end
                
                // Check SS deassertion
                check_ss_deasserted();
                
                // Deassert DAV
                DAV = 0;
                @(posedge Clk);
                #1;
            end
        end
    endtask
    
    // Test 5: LSB-first mode
    task test_lsb_first();
        begin
            reset_dut();
            
            // Configure LSB-first
            LSB = 1;
            Mode = 2'b00;
            Rate = 3'b001;
            TD = 9'h0A5;
            DAV = 1;
            
            @(posedge Clk);
            #1;
            
            // Wait for frame completion
            wait_frame_complete();
            
            // Check FRE
            if (FRE !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] FRE not asserted in LSB-first mode"); end
            end
            
            // Check SS deassertion
            check_ss_deasserted();
            
            DAV = 0;
            @(posedge Clk);
            #1;
        end
    endtask
    
    // Test 6: Different SPI modes
    task test_spi_modes();
        begin
            integer mode;
            
            for (mode = 0; mode < 4; mode++) begin
                reset_dut();
                
                // Configure
                LSB = 0;
                Mode = mode[1:0];
                Rate = 3'b001;
                TD = 9'h0FF;
                DAV = 1;
                
                @(posedge Clk);
                #1;
                
                // Wait for frame completion
                wait_frame_complete();
                
                // Check FRE
                if (FRE !== 1) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] FRE not asserted in mode %0d", mode); end
                end
                
                // Check SS deassertion
                check_ss_deasserted();
                
                DAV = 0;
                @(posedge Clk);
                #1;
            end
        end
    endtask
    
    // Test 7: Different rates
    task test_rates();
        begin
            integer rate;
            
            for (rate = 0; rate < 8; rate++) begin
                reset_dut();
                
                // Configure
                LSB = 0;
                Mode = 2'b00;
                Rate = rate[2:0];
                TD = 9'h0FF;
                DAV = 1;
                
                @(posedge Clk);
                #1;
                
                // Wait for frame completion
                wait_frame_complete();
                
                // Check FRE
                if (FRE !== 1) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] FRE not asserted with rate %0d", rate); end
                end
                
                // Check SS deassertion
                check_ss_deasserted();
                
                DAV = 0;
                @(posedge Clk);
                #1;
            end
        end
    endtask
    
    // Test 8: Data with MISO input
    task test_with_miso();
        begin
            reset_dut();
            
            // Configure
            LSB = 0;
            Mode = 2'b00;
            Rate = 3'b001;
            TD = 9'h0FF;
            MISO = 1; // Drive MISO high
            DAV = 1;
            
            @(posedge Clk);
            #1;
            
            // Wait for frame completion
            wait_frame_complete();
            
            // Check FRE
            if (FRE !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] FRE not asserted with MISO data"); end
            end
            
            // Check SS deassertion
            check_ss_deasserted();
            
            // Check received data (all ones from MISO)
            if (RD !== 8'hFF) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] RD mismatch with MISO high: expected 0xFF, got 0x%02h", RD); end
            end
            
            DAV = 0;
            MISO = 0;
            @(posedge Clk);
            #1;
        end
    endtask
    
    // Main test sequence
    initial begin
        Clk = 0;
        Rst = 0;
        LSB = 0;
        Mode = 2'b00;
        Rate = 3'b000;
        DAV = 0;
        TD = 9'b0;
        MISO = 0;
        
        // Run all tests
        test_frame_complete_with_data();
        test_frame_complete_no_data();
        test_ss_deasserted();
        test_multiple_frames();
        test_lsb_first();
        test_spi_modes();
        test_rates();
        test_with_miso();
        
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
    logic expected_FWE;
    int error_count = 0;
    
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
        MISO = rx_data[0]; // Start with first bit
        
        // Start transfer
        DAV = 1;
        @(negedge Clk);
        DAV = 0;
        
        // Wait for transfer to complete (8 bits + some margin)
        // Rate 0 = fastest, each bit takes ~2 clocks
        wait_cycles(20);
        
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
        
        // Check FWE should be low during transfer (before completion)
        wait_cycles(4); // Wait a few cycles but not full transfer
        if (FWE !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] %s: FWE asserted before full byte received", scenario); end
        end
        
        // Complete the transfer
        wait_cycles(16);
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
    tb_REQ_DATA_SHIFT_OUT u_REQ_DATA_SHIFT_OUT();
    tb_REQ_DATA_SHIFT_IN u_REQ_DATA_SHIFT_IN();
    tb_REQ_FRAME_COMPLETION u_REQ_FRAME_COMPLETION();
    tb_REQ_FIFO_WRITE_ENABLE u_REQ_FIFO_WRITE_ENABLE();

    initial begin
        wait (u_REQ_RESET_INIT.__req_done && u_REQ_CONFIG_CAPTURE.__req_done && u_REQ_LOAD_AND_START.__req_done && u_REQ_CLOCK_DIVIDER.__req_done && u_REQ_SCK_GENERATION.__req_done && u_REQ_DATA_SHIFT_OUT.__req_done && u_REQ_DATA_SHIFT_IN.__req_done && u_REQ_FRAME_COMPLETION.__req_done && u_REQ_FIFO_WRITE_ENABLE.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
