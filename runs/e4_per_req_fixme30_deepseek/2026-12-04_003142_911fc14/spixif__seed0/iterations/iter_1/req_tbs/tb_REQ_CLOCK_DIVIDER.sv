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
                $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] rate_zero_reload: Expected frequent CE assertions, got %0d", observed_ce_count);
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
                $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] rate_max_reload: Expected fewer CE assertions, got %0d", observed_ce_count);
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
                $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] counter_decrementing: Unexpected CE count %0d for rate=3", observed_ce_count);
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
                $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] counter_reached_zero: Unexpected CE count %0d for rate=1", observed_ce_count);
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
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] Testbench timeout");
    end
    
endmodule
