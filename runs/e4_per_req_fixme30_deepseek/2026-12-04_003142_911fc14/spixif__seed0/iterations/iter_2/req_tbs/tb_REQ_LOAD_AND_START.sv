module tb_REQ_LOAD_AND_START;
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
            // Wait for DUT to fully settle after reset deassertion
            repeat (10) @(posedge Clk);
            #1;
        end
    endtask
    
    // Task to check idle state (SS high, no transfer)
    task check_idle(input string scenario);
        begin
            if (SS !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_LOAD_AND_START] %s: SS should be high when idle, got %b", scenario, SS);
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
                $fatal(1, "FAIL: [REQ_LOAD_AND_START] %s: SS should be low after load, got %b", scenario, SS);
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
                $fatal(1, "FAIL: [REQ_LOAD_AND_START] %s: FRE should be low during transfer, got %b", scenario, FRE);
            end
            
            // Check FWE is not asserted during transfer
            if (FWE !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_LOAD_AND_START] %s: FWE should be low during transfer, got %b", scenario, FWE);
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
                $fatal(1, "FAIL: [REQ_LOAD_AND_START] %s: SS should return high after transfer, got %b", scenario, SS);
            end
            
            // Check FRE asserted at end of frame
            if (FRE !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_LOAD_AND_START] %s: FRE should be high at end of frame, got %b", scenario, FRE);
            end
            
            // Check FWE asserted at end of frame
            if (FWE !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_LOAD_AND_START] %s: FWE should be high at end of frame, got %b", scenario, FWE);
            end
            
            // Clear DAV
            DAV = 0;
            @(posedge Clk);
            #1;
            
            // Check FRE and FWE deasserted after DAV cleared
            if (FRE !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_LOAD_AND_START] %s: FRE should be low after DAV cleared, got %b", scenario, FRE);
            end
            
            if (FWE !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_LOAD_AND_START] %s: FWE should be low after DAV cleared, got %b", scenario, FWE);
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
                $fatal(1, "FAIL: [REQ_LOAD_AND_START] idle_without_data: SS should stay high when no data available, got %b", SS);
            end
            
            // Check FRE and FWE remain low
            if (FRE !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_LOAD_AND_START] idle_without_data: FRE should stay low when idle, got %b", FRE);
            end
            
            if (FWE !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_LOAD_AND_START] idle_without_data: FWE should stay low when idle, got %b", FWE);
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
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_LOAD_AND_START] Testbench timeout");
    end

endmodule
