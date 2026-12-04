module tb_REQ_CONFIG_CAPTURE;
    // DUT signals
    reg Rst, Clk, LSB, DAV, MISO;
    reg [1:0] Mode;
    reg [2:0] Rate;
    reg [8:0] TD;
    wire FRE, FWE, SS, SCK, MOSI;
    wire [7:0] RD;
    
    // Testbench control
    integer timeout_count;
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
            repeat (4) @(posedge Clk);
            #1;
        end
    endtask
    
    // Task to wait for SS low with timeout
    task wait_for_ss_low;
        begin
            timeout_count = 0;
            while (SS !== 0) begin
                @(posedge Clk);
                timeout_count = timeout_count + 1;
                if (timeout_count > 100) begin
                    $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] Timeout waiting for SS to go low");
                end
            end
            #1;
        end
    endtask
    
    // Task to verify configuration capture by observing SCK and MOSI behavior
    task verify_config_capture(input bit lsb_val, input [1:0] mode_val, input [2:0] rate_val, input string scenario);
        reg [7:0] expected_first_bit;
        reg [7:0] observed_bits;
        integer bit_idx;
        reg expected_sck_idle;
        reg expected_sck_edge;
        reg prev_sck;
        integer sck_edges;
        integer max_edges;
        reg [8:0] test_data;
        begin
            // Set configuration while SS is high
            LSB = lsb_val;
            Mode = mode_val;
            Rate = rate_val;
            DAV = 0;
            @(posedge Clk);
            #1;
            
            // Assert DAV to start transfer
            test_data = 9'b101010101; // Test pattern
            TD = test_data;
            DAV = 1;
            @(posedge Clk);
            #1;
            
            // Wait for SS to go low (transfer starts)
            wait_for_ss_low;
            
            // Deassert DAV after transfer starts
            DAV = 0;
            
            // Determine expected SCK idle level based on mode
            // Mode[1] = CPOL: 0 = idle low, 1 = idle high
            expected_sck_idle = mode_val[1];
            
            // Check SCK idle level before first edge
            #1;
            if (SCK !== expected_sck_idle) begin
                $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] %s - SCK idle level incorrect. Expected %0d, got %0d", 
                       scenario, expected_sck_idle, SCK);
            end
            
            // Determine expected first bit based on LSB setting
            // MSB-first: bit 7 first, LSB-first: bit 0 first
            if (lsb_val) begin
                expected_first_bit = test_data[0];
            end else begin
                expected_first_bit = test_data[7];
            end
            
            // Count SCK edges and check first MOSI bit
            sck_edges = 0;
            max_edges = 20; // Should see at least 8 edges for 8 bits
            prev_sck = SCK;
            
            // Wait for first SCK edge
            while (sck_edges < 1) begin
                @(posedge Clk);
                #1;
                if (SCK !== prev_sck) begin
                    sck_edges = sck_edges + 1;
                    prev_sck = SCK;
                end
                if (sck_edges == 0 && timeout_count > 100) begin
                    $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] %s - No SCK edges observed", scenario);
                end
            end
            
            // Check first MOSI bit after first SCK edge
            #1;
            if (MOSI !== expected_first_bit) begin
                $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] %s - First MOSI bit incorrect. Expected %0d, got %0d", 
                       scenario, expected_first_bit, MOSI);
            end
            
            // Verify rate by counting SCK edges over a fixed period
            // For rate=0, expect fastest clock; for rate=7, expect slowest
            // Count edges in 100 clock cycles
            sck_edges = 0;
            prev_sck = SCK;
            repeat (100) begin
                @(posedge Clk);
                #1;
                if (SCK !== prev_sck) begin
                    sck_edges = sck_edges + 1;
                    prev_sck = SCK;
                end
            end
            
            // Rate 0 should have more edges than rate 7
            if (rate_val == 3'b000) begin
                if (sck_edges < 10) begin
                    $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] %s - Rate 0 too slow, only %0d edges in 100 cycles", 
                           scenario, sck_edges);
                end
            end else if (rate_val == 3'b111) begin
                if (sck_edges > 5) begin
                    $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] %s - Rate 7 too fast, %0d edges in 100 cycles", 
                           scenario, sck_edges);
                end
            end
            
            // Wait for SS to return high (transfer complete)
            timeout_count = 0;
            while (SS !== 1) begin
                @(posedge Clk);
                timeout_count = timeout_count + 1;
                if (timeout_count > 200) begin
                    $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] %s - Timeout waiting for SS to go high", scenario);
                end
            end
            #1;
            
            test_count = test_count + 1;
            $display("INFO: [REQ_CONFIG_CAPTURE] %s - configuration verified", scenario);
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
        verify_config_capture(0, 2'b00, 3'b000, "config_capture_active");
        
        // Test 2: lsb_first_selected
        apply_reset;
        verify_config_capture(1, 2'b00, 3'b000, "lsb_first_selected");
        
        // Test 3: msb_first_selected
        apply_reset;
        verify_config_capture(0, 2'b00, 3'b000, "msb_first_selected");
        
        // Test 4: mode_zero
        apply_reset;
        verify_config_capture(0, 2'b00, 3'b000, "mode_zero");
        
        // Test 5: mode_three
        apply_reset;
        verify_config_capture(0, 2'b11, 3'b000, "mode_three");
        
        // Test 6: rate_max
        apply_reset;
        verify_config_capture(0, 2'b00, 3'b111, "rate_max");
        
        // Test 7: mode_one
        apply_reset;
        verify_config_capture(0, 2'b01, 3'b000, "mode_one");
        
        // Test 8: mode_two
        apply_reset;
        verify_config_capture(0, 2'b10, 3'b000, "mode_two");
        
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
