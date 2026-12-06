`timescale 1ns/1ps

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
    
    // Clock generation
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
            // Wait for DUT to fully initialize after reset deassertion
            // Increased settling time to ensure SS is high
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
            if (FRE !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_LOAD_AND_START] %s: FRE should be low when idle, got %b", scenario, FRE);
            end
            if (FWE !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_LOAD_AND_START] %s: FWE should be low when idle, got %b", scenario, FWE);
            end
        end
    endtask
    
    // Task to check load behavior
    task check_load(input [8:0] td_value, input string scenario);
        begin
            // Apply DAV
            DAV = 1;
            TD = td_value;
            @(posedge Clk);
            #1;
            
            // Check SS asserted (low)
            if (SS !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_LOAD_AND_START] %s: SS should be low after load, got %b", scenario, SS);
            end
            
            // Check that transfer started (FRE should be low)
            if (FRE !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_LOAD_AND_START] %s: FRE should be low during transfer, got %b", scenario, FRE);
            end
            
            // Check MOSI matches first bit of TD based on LSB setting
            if (LSB == 1'b0) begin
                // MSB first
                if (MOSI !== td_value[8]) begin
                    $fatal(1, "FAIL: [REQ_LOAD_AND_START] %s: MOSI should be TD[8]=%b (MSB first), got %b", scenario, td_value[8], MOSI);
                end
            end else begin
                // LSB first
                if (MOSI !== td_value[0]) begin
                    $fatal(1, "FAIL: [REQ_LOAD_AND_START] %s: MOSI should be TD[0]=%b (LSB first), got %b", scenario, td_value[0], MOSI);
                end
            end
            
            // Deassert DAV
            DAV = 0;
            @(posedge Clk);
            #1;
        end
    endtask
    
    // Task to complete a transfer (wait for SS to go high)
    task complete_transfer();
        begin
            integer wait_count;
            wait_count = 0;
            // Wait for SS to go high (transfer complete)
            while (SS !== 1'b1 && wait_count < 500) begin
                @(posedge Clk);
                #1;
                wait_count = wait_count + 1;
            end
            if (wait_count >= 500) begin
                $fatal(1, "FAIL: [REQ_LOAD_AND_START] Transfer did not complete within expected time");
            end
        end
    endtask
    
    // Test 1: new_data_available - basic load with MSB first
    task test_new_data_available();
        begin
            apply_reset();
            check_idle("new_data_available");
            
            // Configure for MSB first, mode 0
            LSB = 0;
            Mode = 2'b00;
            Rate = 3'b001;
            
            // Load data with read bit (TD[8]=1)
            check_load(9'b1_1010_1010, "new_data_available");
            
            // Complete the transfer
            complete_transfer();
            check_idle("new_data_available_after");
            test_count = test_count + 1;
        end
    endtask
    
    // Test 2: load_with_read_bit - verify direction bit handling
    task test_load_with_read_bit();
        begin
            apply_reset();
            check_idle("load_with_read_bit");
            
            LSB = 0;
            Mode = 2'b00;
            Rate = 3'b001;
            
            // Load with read bit set (TD[8]=1)
            check_load(9'b1_0101_0101, "load_with_read_bit");
            
            // Verify MOSI first bit is 1 (read bit)
            if (MOSI !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_LOAD_AND_START] load_with_read_bit: MOSI should be 1 (read bit), got %b", MOSI);
            end
            
            complete_transfer();
            check_idle("load_with_read_bit_after");
            test_count = test_count + 1;
        end
    endtask
    
    // Test 3: load_with_write_bit - verify direction bit handling
    task test_load_with_write_bit();
        begin
            apply_reset();
            check_idle("load_with_write_bit");
            
            LSB = 0;
            Mode = 2'b00;
            Rate = 3'b001;
            
            // Load with write bit clear (TD[8]=0)
            check_load(9'b0_1010_1010, "load_with_write_bit");
            
            // Verify MOSI first bit is 0 (write bit)
            if (MOSI !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_LOAD_AND_START] load_with_write_bit: MOSI should be 0 (write bit), got %b", MOSI);
            end
            
            complete_transfer();
            check_idle("load_with_write_bit_after");
            test_count = test_count + 1;
        end
    endtask
    
    // Test 4: idle_without_data - verify no transfer when DAV low
    task test_idle_without_data();
        begin
            apply_reset();
            check_idle("idle_without_data");
            
            // Keep DAV low, verify no transfer starts
            DAV = 0;
            TD = 9'b0;
            
            // Wait several clock cycles
            repeat (5) @(posedge Clk);
            #1;
            
            // Verify still idle
            check_idle("idle_without_data_after_wait");
            
            // Verify SS remains high
            if (SS !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_LOAD_AND_START] idle_without_data: SS should remain high without DAV, got %b", SS);
            end
            
            test_count = test_count + 1;
        end
    endtask
    
    // Test 5: LSB first mode load
    task test_lsb_first_load();
        begin
            apply_reset();
            check_idle("lsb_first_load");
            
            LSB = 1;
            Mode = 2'b00;
            Rate = 3'b001;
            
            // Load data with LSB first
            check_load(9'b1_1010_1010, "lsb_first_load");
            
            // Verify MOSI first bit is TD[0] (LSB)
            if (MOSI !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_LOAD_AND_START] lsb_first_load: MOSI should be TD[0]=0 (LSB first), got %b", MOSI);
            end
            
            complete_transfer();
            check_idle("lsb_first_load_after");
            test_count = test_count + 1;
        end
    endtask
    
    // Test 6: Different SPI modes
    task test_different_modes();
        begin
            integer mode;
            for (mode = 0; mode < 4; mode = mode + 1) begin
                apply_reset();
                check_idle("different_modes");
                
                LSB = 0;
                Mode = mode[1:0];
                Rate = 3'b001;
                
                // Load data
                check_load(9'b1_1100_0011, "different_modes");
                
                complete_transfer();
                check_idle("different_modes_after");
            end
            test_count = test_count + 1;
        end
    endtask
    
    // Test 7: Different rates
    task test_different_rates();
        begin
            integer rate;
            for (rate = 0; rate < 8; rate = rate + 1) begin
                apply_reset();
                check_idle("different_rates");
                
                LSB = 0;
                Mode = 2'b00;
                Rate = rate[2:0];
                
                // Load data
                check_load(9'b1_0011_1100, "different_rates");
                
                complete_transfer();
                check_idle("different_rates_after");
            end
            test_count = test_count + 1;
        end
    endtask
    
    // Test 8: Verify no re-load during active transfer
    task test_no_reload_during_transfer();
        begin
            apply_reset();
            check_idle("no_reload_during_transfer");
            
            LSB = 0;
            Mode = 2'b00;
            Rate = 3'b001;
            
            // Start transfer
            DAV = 1;
            TD = 9'b1_0101_0101;
            @(posedge Clk);
            #1;
            
            // Verify SS is low (transfer active)
            if (SS !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_LOAD_AND_START] no_reload_during_transfer: SS should be low during transfer");
            end
            
            // Try to load new data during transfer
            DAV = 1;
            TD = 9'b0_1010_1010;
            @(posedge Clk);
            #1;
            
            // Verify MOSI still shows original data (not overwritten)
            if (MOSI !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_LOAD_AND_START] no_reload_during_transfer: MOSI should still be original data bit 1, got %b", MOSI);
            end
            
            DAV = 0;
            complete_transfer();
            check_idle("no_reload_during_transfer_after");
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
        test_lsb_first_load();
        test_different_modes();
        test_different_rates();
        test_no_reload_during_transfer();
        
        // All tests passed
        $display("PASS: [REQ_LOAD_AND_START]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #200000;
        $fatal(1, "FAIL: [REQ_LOAD_AND_START] Testbench timeout");
    end

endmodule
