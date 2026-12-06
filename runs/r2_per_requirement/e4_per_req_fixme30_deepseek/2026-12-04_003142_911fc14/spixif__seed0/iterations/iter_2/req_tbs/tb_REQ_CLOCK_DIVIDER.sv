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
    reg prev_sck;
    integer i;
    integer count;
    integer timeout_cycles;
    integer num_cycles;
    reg found;
    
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
    
    // Task to measure SCK period (in clock cycles)
    task measure_sck_period;
        input integer max_wait;
        output integer period_cycles;
        integer j;
        reg first_edge_seen;
        reg second_edge_seen;
        reg sck_prev;
        begin
            period_cycles = 0;
            first_edge_seen = 0;
            second_edge_seen = 0;
            sck_prev = SCK;
            
            for (j = 0; j < max_wait && !second_edge_seen; j = j + 1) begin
                @(posedge Clk);
                #1;
                if (SCK !== 1'bx && SCK !== 1'bz) begin
                    if (SCK !== sck_prev) begin
                        if (!first_edge_seen) begin
                            first_edge_seen = 1;
                            period_cycles = 0;
                        end else begin
                            second_edge_seen = 1;
                        end
                    end
                end
                if (first_edge_seen && !second_edge_seen) begin
                    period_cycles = period_cycles + 1;
                end
                sck_prev = SCK;
            end
            
            if (!second_edge_seen) begin
                period_cycles = -1; // Indicate timeout
            end
        end
    endtask
    
    // Task to count SCK toggles over a period
    task count_sck_toggles;
        input integer num_cycles;
        output integer count;
        integer k;
        reg sck_prev;
        begin
            count = 0;
            sck_prev = SCK;
            for (k = 0; k < num_cycles; k = k + 1) begin
                @(posedge Clk);
                #1;
                if (SCK !== 1'bx && SCK !== 1'bz) begin
                    if (SCK !== sck_prev) begin
                        count = count + 1;
                    end
                end
                sck_prev = SCK;
            end
        end
    endtask
    
    // Test 1: rate_zero_reload
    task test_rate_zero_reload;
        integer sck_period;
        integer toggle_count;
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
            
            // Measure SCK period - with rate=0, SCK should toggle frequently
            measure_sck_period(50, sck_period);
            
            // With rate=0, SCK period should be very short (1-2 clock cycles)
            if (sck_period < 0 || sck_period > 4) begin
                $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] rate_zero_reload: Expected short SCK period, got %0d cycles", sck_period);
            end
            
            // Count SCK toggles over 20 cycles
            count_sck_toggles(20, toggle_count);
            
            // With rate=0, expect many toggles (at least 5)
            if (toggle_count < 5) begin
                $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] rate_zero_reload: Expected frequent SCK toggles, got %0d", toggle_count);
            end
            
            $display("    rate_zero_reload passed (SCK period: %0d, toggles: %0d)", sck_period, toggle_count);
        end
    endtask
    
    // Test 2: rate_max_reload
    task test_rate_max_reload;
        integer sck_period;
        integer toggle_count;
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
            
            // Measure SCK period - with rate=7, SCK should toggle slowly
            measure_sck_period(200, sck_period);
            
            // With rate=7, SCK period should be longer (at least 8 cycles)
            if (sck_period < 0 || sck_period < 8) begin
                $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] rate_max_reload: Expected long SCK period, got %0d cycles", sck_period);
            end
            
            // Count SCK toggles over 50 cycles
            count_sck_toggles(50, toggle_count);
            
            // With rate=7, expect fewer toggles (at most 6)
            if (toggle_count > 6) begin
                $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] rate_max_reload: Expected fewer SCK toggles, got %0d", toggle_count);
            end
            
            $display("    rate_max_reload passed (SCK period: %0d, toggles: %0d)", sck_period, toggle_count);
        end
    endtask
    
    // Test 3: counter_decrementing
    task test_counter_decrementing;
        integer sck_period;
        integer toggle_count;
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
            
            // Measure SCK period - with rate=3, expect period around 4 cycles
            measure_sck_period(100, sck_period);
            
            // With rate=3, SCK period should be around 4 cycles (3-5)
            if (sck_period < 0 || sck_period < 3 || sck_period > 5) begin
                $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] counter_decrementing: Unexpected SCK period %0d for rate=3", sck_period);
            end
            
            // Count SCK toggles over 30 cycles
            count_sck_toggles(30, toggle_count);
            
            // With rate=3, expect roughly 30/4 = 7-8 toggles
            if (toggle_count < 5 || toggle_count > 10) begin
                $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] counter_decrementing: Unexpected SCK toggle count %0d for rate=3", toggle_count);
            end
            
            $display("    counter_decrementing passed (SCK period: %0d, toggles: %0d)", sck_period, toggle_count);
        end
    endtask
    
    // Test 4: counter_reached_zero
    task test_counter_reached_zero;
        integer sck_period;
        integer toggle_count;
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
            
            // Measure SCK period - with rate=1, expect period around 2 cycles
            measure_sck_period(50, sck_period);
            
            // With rate=1, SCK period should be around 2 cycles (1-3)
            if (sck_period < 0 || sck_period < 1 || sck_period > 3) begin
                $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] counter_reached_zero: Unexpected SCK period %0d for rate=1", sck_period);
            end
            
            // Count SCK toggles over 20 cycles
            count_sck_toggles(20, toggle_count);
            
            // With rate=1, expect ~10 toggles in 20 cycles
            if (toggle_count < 6 || toggle_count > 14) begin
                $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] counter_reached_zero: Unexpected SCK toggle count %0d for rate=1", toggle_count);
            end
            
            $display("    counter_reached_zero passed (SCK period: %0d, toggles: %0d)", sck_period, toggle_count);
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
        #200000;
        $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] Testbench timeout");
    end
    
endmodule
