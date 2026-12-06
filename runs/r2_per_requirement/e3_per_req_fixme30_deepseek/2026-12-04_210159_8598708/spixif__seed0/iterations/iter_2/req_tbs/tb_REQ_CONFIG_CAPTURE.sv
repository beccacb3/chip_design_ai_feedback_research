module tb_REQ_CONFIG_CAPTURE;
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
                    $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] SS never asserted");
            end
            // Small delay to avoid sampling during transition
            #1;
            // Wait for SS to go high (transfer end)
            cycle_count = 0;
            while (SS !== 1) begin
                @(posedge Clk);
                cycle_count = cycle_count + 1;
                if (cycle_count > timeout_cycles) 
                    $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] Transfer timeout - SS never deasserted");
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
                    if (SCK !== 0) $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] SCK idle level incorrect for mode %0d", expected_mode);
                end
                2'b10, 2'b11: begin
                    if (SCK !== 1) $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] SCK idle level incorrect for mode %0d", expected_mode);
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
                    $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] SCK edge counting timeout");
            end
            // Expected edges: 9 data bits * 2 edges per bit = 18 edges
            if (sck_edges < 18) 
                $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] Too few SCK edges (%0d) for mode %0d", sck_edges, expected_mode);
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
                if (MOSI !== sent_td[0]) $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] LSB-first MOSI first bit incorrect");
            end else begin
                if (MOSI !== sent_td[8]) $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] MSB-first MOSI first bit incorrect");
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
            if (SS !== 0) $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] SS not asserted during transfer");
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
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #1000000;
        $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] Testbench timeout");
    end
    
endmodule
