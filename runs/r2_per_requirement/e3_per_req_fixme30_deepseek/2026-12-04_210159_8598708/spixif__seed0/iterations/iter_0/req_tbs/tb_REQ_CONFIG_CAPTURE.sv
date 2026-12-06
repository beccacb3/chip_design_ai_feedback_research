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
                    if (SCK !== 0) $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] SCK idle level incorrect for mode %0d", expected_mode);
                end
                2'b10, 2'b11: begin
                    if (SCK !== 1) $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] SCK idle level incorrect for mode %0d", expected_mode);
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
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] Testbench timeout");
    end
    
endmodule
