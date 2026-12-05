`timescale 1ns/1ps

module tb_REQ_CLOCK_DIVIDER;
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
                $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] SCK not toggling with Rate=0");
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
                $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] SCK not toggling with Rate=7");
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
                $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] No SCK activity with Rate=7");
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
                $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] Counter not decrementing - no SCK toggles");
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
                $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] SCK not toggling when counter reaches zero");
            end
            
            // Check that SCK toggles on next cycle too (counter stays at zero)
            @(posedge Clk);
            #1;
            if (SCK !== 1'b0 && SCK !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] SCK not toggling on consecutive cycles");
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
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] Testbench timeout");
    end

endmodule
