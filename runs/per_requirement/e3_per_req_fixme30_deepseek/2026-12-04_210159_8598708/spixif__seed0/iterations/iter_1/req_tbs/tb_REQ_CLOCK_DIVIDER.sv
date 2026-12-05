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
    reg [7:0] cycle_count;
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
            #1;
            Rst = 0;
            @(posedge Clk);
            #1;
        end
    endtask
    
    // Task to start a transaction and wait for SS low
    task start_transaction;
        input [2:0] rate_value;
        begin
            Rate = rate_value;
            DAV = 1;
            // Wait for SS to go low (transaction starts)
            wait (SS == 0);
            #1;
            DAV = 0;
        end
    endtask
    
    // Task to check SCK toggling over a period
    task check_sck_toggling;
        input [7:0] num_cycles;
        output reg toggled;
        begin
            toggled = 0;
            prev_sck = SCK;
            repeat (num_cycles) begin
                @(posedge Clk);
                #1;
                if (SCK !== prev_sck) begin
                    toggled = 1;
                end
                prev_sck = SCK;
            end
        end
    endtask
    
    // Task to count SCK high periods
    task count_sck_highs;
        input [7:0] num_cycles;
        output reg [7:0] high_count;
        begin
            high_count = 0;
            repeat (num_cycles) begin
                @(posedge Clk);
                #1;
                if (SCK === 1'b1) high_count++;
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
                $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] SCK not toggling with Rate=0");
            end
            
            // Wait for transaction to complete (SS goes high)
            wait (SS == 1);
            #1;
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
                $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] SCK not toggling with Rate=7");
            end
            
            // Count SCK highs over 20 cycles
            count_sck_highs(20, high_count_rate7);
            
            // Wait for transaction to complete
            wait (SS == 1);
            #1;
            
            // Now check Rate=0 for comparison
            reset_dut;
            start_transaction(3'b000);
            count_sck_highs(20, high_count_rate0);
            
            // Rate=7 should have fewer or equal SCK highs than Rate=0
            if (high_count_rate7 > high_count_rate0) begin
                $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] Rate=7 has more SCK activity than Rate=0");
            }
            
            wait (SS == 1);
            #1;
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
                $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] Counter not decrementing - no SCK toggles");
            end
            
            wait (SS == 1);
            #1;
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
                $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] SCK not toggling when counter reaches zero");
            end
            
            // Verify SCK toggles on consecutive cycles (counter stays at zero)
            prev_sck = SCK;
            @(posedge Clk);
            #1;
            if (SCK === prev_sck) begin
                $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] SCK not toggling on consecutive cycles");
            end
            
            wait (SS == 1);
            #1;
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
