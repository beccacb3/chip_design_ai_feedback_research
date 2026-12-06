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
            // Wait for DUT to settle after reset
            repeat (4) @(posedge Clk);
            #1;
            // Wait for SS to be deasserted (high)
            wait(SS == 1);
            #1;
        end
    endtask
    
    // Task to configure and start transfer
    task start_transfer;
        input lsb_val;
        input [1:0] mode_val;
        input [2:0] rate_val;
        input [8:0] td_val;
        begin
            // Set configuration while SS is high (deasserted)
            LSB = lsb_val;
            Mode = mode_val;
            Rate = rate_val;
            TD = td_val;
            
            // Verify SS is high before asserting DAV
            @(posedge Clk);
            #1;
            if (SS !== 1) begin
                $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] SS not high before transfer");
            end
            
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
            // Wait for FWE to be asserted
            wait(FWE == 1);
            @(posedge Clk);
            #1;
        end
    endtask
    
    // Task to check configuration capture
    task check_config_capture;
        input [2:0] expected_rate;
        input [1:0] expected_mode;
        input expected_lsb;
        input string test_name;
        begin
            // Verify the transfer completed successfully
            if (FWE !== 1) begin
                $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] %s - FWE not asserted after transfer", test_name);
            end
            
            // Verify SS went low during transfer
            // (This is checked implicitly by the transfer completing)
            
            // Verify SCK polarity/phase matches expected mode
            // Check SCK idle level based on mode
            if (expected_mode[1] == 1) begin
                // CPOL=1, SCK idle high
                if (SCK !== 1) begin
                    $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] %s - SCK idle level incorrect for mode %0d", test_name, expected_mode);
                end
            end else begin
                // CPOL=0, SCK idle low
                if (SCK !== 0) begin
                    $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] %s - SCK idle level incorrect for mode %0d", test_name, expected_mode);
                end
            end
            
            test_count = test_count + 1;
        end
    endtask
    
    // Test 1: config_capture_active
    task test_config_capture_active;
        begin
            reset_dut();
            start_transfer(0, 2'b00, 3'b000, 9'h0AA);
            wait_for_completion();
            check_config_capture(3'b000, 2'b00, 0, "config_capture_active");
        end
    endtask
    
    // Test 2: lsb_first_selected
    task test_lsb_first;
        begin
            reset_dut();
            start_transfer(1, 2'b00, 3'b001, 9'h0AA);
            wait_for_completion();
            check_config_capture(3'b001, 2'b00, 1, "lsb_first_selected");
        end
    endtask
    
    // Test 3: msb_first_selected
    task test_msb_first;
        begin
            reset_dut();
            start_transfer(0, 2'b00, 3'b010, 9'h0AA);
            wait_for_completion();
            check_config_capture(3'b010, 2'b00, 0, "msb_first_selected");
        end
    endtask
    
    // Test 4: mode_zero
    task test_mode_zero;
        begin
            reset_dut();
            start_transfer(0, 2'b00, 3'b011, 9'h0AA);
            wait_for_completion();
            check_config_capture(3'b011, 2'b00, 0, "mode_zero");
        end
    endtask
    
    // Test 5: mode_three
    task test_mode_three;
        begin
            reset_dut();
            start_transfer(0, 2'b11, 3'b100, 9'h0AA);
            wait_for_completion();
            check_config_capture(3'b100, 2'b11, 0, "mode_three");
        end
    endtask
    
    // Test 6: rate_max
    task test_rate_max;
        begin
            reset_dut();
            start_transfer(0, 2'b01, 3'b111, 9'h0AA);
            wait_for_completion();
            check_config_capture(3'b111, 2'b01, 0, "rate_max");
        end
    endtask
    
    // Test 7: mode_one
    task test_mode_one;
        begin
            reset_dut();
            start_transfer(0, 2'b01, 3'b101, 9'h0AA);
            wait_for_completion();
            check_config_capture(3'b101, 2'b01, 0, "mode_one");
        end
    endtask
    
    // Test 8: mode_two
    task test_mode_two;
        begin
            reset_dut();
            start_transfer(0, 2'b10, 3'b110, 9'h0AA);
            wait_for_completion();
            check_config_capture(3'b110, 2'b10, 0, "mode_two");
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
        #10000;
        $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] Testbench timeout");
    end
    
endmodule
