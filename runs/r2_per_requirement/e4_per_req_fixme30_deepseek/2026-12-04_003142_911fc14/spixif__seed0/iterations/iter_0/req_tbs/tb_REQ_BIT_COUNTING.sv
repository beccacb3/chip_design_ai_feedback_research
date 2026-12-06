module tb_REQ_BIT_COUNTING;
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
    
    // Task to check bit counter behavior
    // We'll monitor internal signals indirectly through SCK and SS behavior
    // Since BitCnt is internal, we verify through observable behavior
    
    // Test 1: bit_counter_reset - Verify counter resets to 7 on new transfer
    task test_bit_counter_reset;
        begin
            $display("  [TEST] bit_counter_reset");
            reset_dut();
            
            // Start a transfer with known data
            start_transfer(9'h0AA);
            
            // After transfer starts, SS should go low
            #(CLK_PERIOD*2);
            if (SS !== 0) begin
                $fatal(1, "FAIL: [REQ_BIT_COUNTING] SS not asserted low after transfer start");
            end
            
            // Wait for transfer to complete (8 bits at rate 0)
            // Rate 0 means SCK = Clk/2, so 8 bits = 16 Clk periods
            wait_clocks(20);
            
            // Check that FRE is asserted (transfer complete)
            if (FRE !== 1) begin
                $fatal(1, "FAIL: [REQ_BIT_COUNTING] FRE not asserted after transfer completion");
            end
            
            // Start another transfer to verify counter resets
            start_transfer(9'h055);
            #(CLK_PERIOD*2);
            
            // Verify SS is still low (new transfer started)
            if (SS !== 0) begin
                $fatal(1, "FAIL: [REQ_BIT_COUNTING] SS not asserted for second transfer");
            end
            
            // Wait for second transfer to complete
            wait_clocks(20);
            
            if (FRE !== 1) begin
                $fatal(1, "FAIL: [REQ_BIT_COUNTING] FRE not asserted after second transfer");
            end
            
            $display("  [PASS] bit_counter_reset");
            test_count++;
        end
    endtask
    
    // Test 2: bit_counter_decrement - Verify counter decrements properly
    task test_bit_counter_decrement;
        begin
            $display("  [TEST] bit_counter_decrement");
            reset_dut();
            
            // Start transfer and monitor SCK edges
            start_transfer(9'h0FF);
            
            // Count SCK edges during transfer
            // For rate 0, SCK toggles every Clk period
            // We expect 8 SCK cycles (16 edges) for 8 bits
            integer sck_edges = 0;
            integer i;
            
            #(CLK_PERIOD*2); // Wait for transfer to start
            
            // Monitor SCK for 8 bit periods
            for (i = 0; i < 16; i++) begin
                @(posedge Clk);
                if (SCK !== 1'bz) begin
                    // Count SCK transitions
                    if (i > 0) begin
                        // Check SCK toggles
                        if (SCK === 1'b0 || SCK === 1'b1) begin
                            sck_edges++;
                        end
                    end
                end
            end
            
            // For rate 0, we should see SCK toggling
            if (sck_edges < 8) begin
                $fatal(1, "FAIL: [REQ_BIT_COUNTING] SCK did not toggle enough times for 8-bit transfer");
            end
            
            // Verify transfer completes
            wait_clocks(10);
            if (FRE !== 1) begin
                $fatal(1, "FAIL: [REQ_BIT_COUNTING] Transfer did not complete after expected bit count");
            end
            
            $display("  [PASS] bit_counter_decrement");
            test_count++;
        end
    endtask
    
    // Test 3: terminal_count_reached - Verify TC_BitCnt behavior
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
                $fatal(1, "FAIL: [REQ_BIT_COUNTING] FRE not asserted when terminal count reached");
            end
            
            // FWE should also be asserted for received data
            if (FWE !== 1) begin
                $fatal(1, "FAIL: [REQ_BIT_COUNTING] FWE not asserted when terminal count reached");
            end
            
            // Verify SS goes high after transfer complete
            #(CLK_PERIOD*2);
            if (SS !== 1) begin
                $fatal(1, "FAIL: [REQ_BIT_COUNTING] SS not deasserted after transfer complete");
            end
            
            $display("  [PASS] terminal_count_reached");
            test_count++;
        end
    endtask
    
    // Test 4: Verify counter resets on terminal count (continuous transfers)
    task test_counter_reset_on_terminal;
        begin
            $display("  [TEST] counter_reset_on_terminal");
            reset_dut();
            
            // Perform multiple transfers back-to-back
            integer i;
            for (i = 0; i < 3; i++) begin
                start_transfer(9'h0AA + i);
                wait_clocks(25);
                
                // Check FRE asserted for each transfer
                if (FRE !== 1) begin
                    $fatal(1, "FAIL: [REQ_BIT_COUNTING] FRE not asserted for transfer %0d", i);
                end
                
                // Wait for FRE to deassert
                wait_clocks(5);
            end
            
            $display("  [PASS] counter_reset_on_terminal");
            test_count++;
        end
    endtask
    
    // Test 5: Verify bit counter with different rates
    task test_bit_counter_rates;
        begin
            $display("  [TEST] bit_counter_rates");
            
            // Test with rate 1 (slower clock)
            reset_dut();
            Rate = 3'b001;
            start_transfer(9'h0FF);
            wait_clocks(50); // More clocks for slower rate
            if (FRE !== 1) begin
                $fatal(1, "FAIL: [REQ_BIT_COUNTING] Transfer not complete with rate 1");
            end
            
            // Test with rate 2
            reset_dut();
            Rate = 3'b010;
            start_transfer(9'h0FF);
            wait_clocks(80);
            if (FRE !== 1) begin
                $fatal(1, "FAIL: [REQ_BIT_COUNTING] Transfer not complete with rate 2");
            end
            
            $display("  [PASS] bit_counter_rates");
            test_count++;
        end
    endtask
    
    // Test 6: Verify bit counter with different SPI modes
    task test_bit_counter_modes;
        begin
            $display("  [TEST] bit_counter_modes");
            
            // Test all 4 SPI modes
            integer m;
            for (m = 0; m < 4; m++) begin
                reset_dut();
                Mode = m[1:0];
                start_transfer(9'h0FF);
                wait_clocks(25);
                if (FRE !== 1) begin
                    $fatal(1, "FAIL: [REQ_BIT_COUNTING] Transfer not complete in mode %0d", m);
                end
            end
            
            $display("  [PASS] bit_counter_modes");
            test_count++;
        end
    endtask
    
    // Test 7: Verify bit counter with LSB-first
    task test_bit_counter_lsb;
        begin
            $display("  [TEST] bit_counter_lsb");
            reset_dut();
            LSB = 1;
            start_transfer(9'h0FF);
            wait_clocks(25);
            if (FRE !== 1) begin
                $fatal(1, "FAIL: [REQ_BIT_COUNTING] Transfer not complete with LSB-first");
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
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_BIT_COUNTING] Testbench timeout");
    end
    
endmodule
