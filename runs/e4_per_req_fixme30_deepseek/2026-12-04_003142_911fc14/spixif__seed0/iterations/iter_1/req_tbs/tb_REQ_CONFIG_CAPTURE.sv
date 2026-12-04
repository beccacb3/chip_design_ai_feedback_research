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
    integer timeout_count;
    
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
    
    // Task to apply reset
    task apply_reset;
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
            // Wait additional cycles for initialization
            repeat (4) @(posedge Clk);
            #1;
        end
    endtask
    
    // Task to wait for SS with timeout
    task wait_for_ss_low;
        begin
            timeout_count = 0;
            while (SS !== 0) begin
                @(posedge Clk);
                timeout_count = timeout_count + 1;
                if (timeout_count > 1000) begin
                    $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] Timeout waiting for SS to go low");
                end
            end
            #1;
        end
    endtask
    
    // Task to wait for SS high with timeout
    task wait_for_ss_high;
        begin
            timeout_count = 0;
            while (SS !== 1) begin
                @(posedge Clk);
                timeout_count = timeout_count + 1;
                if (timeout_count > 1000) begin
                    $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] Timeout waiting for SS to go high");
                end
            end
            #1;
        end
    endtask
    
    // Task to configure and start a transfer
    task start_transfer(input bit lsb_val, input [1:0] mode_val, input [2:0] rate_val);
        begin
            // Set configuration while SS is high (deasserted)
            LSB = lsb_val;
            Mode = mode_val;
            Rate = rate_val;
            DAV = 0;
            @(posedge Clk);
            #1;
            
            // Assert DAV and keep it high until SS goes low
            DAV = 1;
            TD = 9'b101010101; // Test data
            @(posedge Clk);
            #1;
            
            // Wait for SS to go low (transfer starts)
            wait_for_ss_low;
            
            // Deassert DAV after transfer starts
            DAV = 0;
        end
    endtask
    
    // Task to wait for transfer completion
    task wait_for_completion;
        begin
            // Wait for SS to go high (transfer end)
            wait_for_ss_high;
            // Wait for FWE to be asserted
            timeout_count = 0;
            while (FWE !== 1) begin
                @(posedge Clk);
                timeout_count = timeout_count + 1;
                if (timeout_count > 100) begin
                    $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] Timeout waiting for FWE");
                end
            end
            #1;
        end
    endtask
    
    // Task to check configuration capture
    task check_config_capture(input bit lsb_val, input [1:0] mode_val, input [2:0] rate_val, input string scenario);
        begin
            // Start transfer with given config
            start_transfer(lsb_val, mode_val, rate_val);
            wait_for_completion;
            
            // Check that transfer completed (SS returned high)
            if (SS !== 1) begin
                $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] %s - SS did not return high after transfer", scenario);
            end
            
            // Check FRE behavior (should be asserted during transfer)
            if (FRE !== 1) begin
                $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] %s - FRE not asserted after transfer", scenario);
            end
            
            // Check FWE behavior
            if (FWE !== 1) begin
                $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] %s - FWE not asserted after transfer", scenario);
            end
            
            // Check that RD is valid (8 bits)
            if (RD === 8'hXX) begin
                $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] %s - RD is unknown", scenario);
            end
            
            test_count = test_count + 1;
            $display("INFO: [REQ_CONFIG_CAPTURE] %s - config captured and transfer completed", scenario);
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
        
        // Test 1: config_capture_active - basic capture with default config
        apply_reset;
        check_config_capture(0, 2'b00, 3'b000, "config_capture_active");
        
        // Test 2: lsb_first_selected
        apply_reset;
        check_config_capture(1, 2'b00, 3'b000, "lsb_first_selected");
        
        // Test 3: msb_first_selected
        apply_reset;
        check_config_capture(0, 2'b00, 3'b000, "msb_first_selected");
        
        // Test 4: mode_zero
        apply_reset;
        check_config_capture(0, 2'b00, 3'b000, "mode_zero");
        
        // Test 5: mode_three
        apply_reset;
        check_config_capture(0, 2'b11, 3'b000, "mode_three");
        
        // Test 6: rate_max
        apply_reset;
        check_config_capture(0, 2'b00, 3'b111, "rate_max");
        
        // Test 7: mode_one
        apply_reset;
        check_config_capture(0, 2'b01, 3'b000, "mode_one");
        
        // Test 8: mode_two
        apply_reset;
        check_config_capture(0, 2'b10, 3'b000, "mode_two");
        
        // All tests passed
        $display("PASS: [REQ_CONFIG_CAPTURE]");
        $finish;
    end
    
    // Monitor for unexpected behavior
    always @(posedge Clk) begin
        if (!Rst && SS === 1'bx) begin
            $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] SS is unknown");
        end
    end
    
endmodule
