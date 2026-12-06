module tb_REQ_DATA_SHIFT_IN;
    // DUT signals
    logic Rst, Clk, LSB, DAV, MISO;
    logic [1:0] Mode;
    logic [2:0] Rate;
    logic [8:0] TD;
    logic FRE, FWE;
    logic [7:0] RD;
    logic SS, SCK, MOSI;
    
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
    
    // Test control
    integer errors = 0;
    
    // Task to reset DUT
    task reset_dut();
        Rst = 1;
        LSB = 0;
        Mode = 2'b00;
        Rate = 3'b000;
        DAV = 0;
        TD = 9'b0;
        MISO = 0;
        @(negedge Clk);
        Rst = 0;
        @(negedge Clk);
    endtask
    
    // Task to wait for a specific number of clock cycles
    task wait_cycles(input int cycles);
        repeat(cycles) @(negedge Clk);
    endtask
    
    // Task to wait for FWE with timeout
    task wait_for_fwe();
        int timeout = 0;
        while (FWE !== 1) begin
            @(negedge Clk);
            timeout++;
            if (timeout > 1000) begin
                $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] Timeout waiting for FWE");
            end
        end
    endtask
    
    // Task to wait for FWE deassert with timeout
    task wait_for_fwe_clear();
        int timeout = 0;
        while (FWE !== 0) begin
            @(negedge Clk);
            timeout++;
            if (timeout > 1000) begin
                $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] Timeout waiting for FWE clear");
            end
        end
    endtask
    
    // Task to wait for SS low with timeout
    task wait_for_ss_low();
        int timeout = 0;
        while (SS !== 0) begin
            @(negedge Clk);
            timeout++;
            if (timeout > 1000) begin
                $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] Timeout waiting for SS low");
            end
        end
    endtask
    
    // Task to drive MISO bits with proper timing
    // Drives MISO on the opposite edge of SCK from where DUT samples
    // For mode 0 (CPOL=0, CPHA=0), DUT samples on posedge SCK, so drive on negedge
    task drive_miso_bits(input [7:0] pattern, input lsb_first);
        int timeout = 0;
        if (lsb_first) begin
            for (int i = 0; i < 8; i++) begin
                // Wait for negedge SCK to drive MISO
                timeout = 0;
                while (SCK !== 0) begin
                    @(negedge Clk);
                    timeout++;
                    if (timeout > 1000) begin
                        $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] Timeout waiting for SCK low");
                    end
                end
                MISO = pattern[i];
                // Wait for posedge SCK (DUT samples here)
                timeout = 0;
                while (SCK !== 1) begin
                    @(negedge Clk);
                    timeout++;
                    if (timeout > 1000) begin
                        $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] Timeout waiting for SCK high");
                    end
                end
            end
        end else begin
            for (int i = 7; i >= 0; i--) begin
                // Wait for negedge SCK to drive MISO
                timeout = 0;
                while (SCK !== 0) begin
                    @(negedge Clk);
                    timeout++;
                    if (timeout > 1000) begin
                        $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] Timeout waiting for SCK low");
                    end
                end
                MISO = pattern[i];
                // Wait for posedge SCK (DUT samples here)
                timeout = 0;
                while (SCK !== 1) begin
                    @(negedge Clk);
                    timeout++;
                    if (timeout > 1000) begin
                        $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] Timeout waiting for SCK high");
                    end
                end
            end
        end
    endtask
    
    // Task to perform one SPI transfer and capture MISO data
    // mode: SPI mode, lsb: LSB-first flag, miso_data: data to drive on MISO
    // expected_rd: expected received data
    task spi_transfer(input [1:0] mode, input lsb, input [7:0] miso_data, input [7:0] expected_rd);
        // Configure
        Mode = mode;
        LSB = lsb;
        Rate = 3'b000; // fastest rate for test
        DAV = 1;
        TD = 9'b0; // don't care for shift-in test
        MISO = 0;
        
        // Start transfer
        @(negedge Clk);
        DAV = 0;
        
        // Wait for transfer to complete (8 bits + overhead)
        wait_for_fwe();
        @(negedge Clk);
        
        // Check received data
        if (RD !== expected_rd) begin
            $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] RD mismatch: expected %02h, got %02h (mode=%02b, lsb=%0b)", expected_rd, RD, mode, lsb);
        end
        
        // Wait for FWE to deassert
        wait_for_fwe_clear();
        @(negedge Clk);
    endtask
    
    // Test 1: LSB-first capture with alternating bits
    task test_lsb_first_capture();
        $display("  Testing LSB-first capture...");
        
        // Test with pattern 0xA5 (10100101) - LSB first means bit0 first
        // MISO sequence: 1,0,1,0,0,1,0,1 (LSB first)
        // Expected RD: 0xA5
        begin
            logic [7:0] miso_pattern = 8'b10100101; // LSB first order
            logic [7:0] expected = 8'b10100101; // same as pattern for LSB-first
            
            // Drive MISO sequence manually
            Mode = 2'b00; // CPOL=0, CPHA=0
            LSB = 1;
            Rate = 3'b000;
            DAV = 1;
            TD = 9'b0;
            
            @(negedge Clk);
            DAV = 0;
            
            // Wait for SS to go low (transfer start)
            wait_for_ss_low();
            
            // Drive MISO bits LSB first
            drive_miso_bits(miso_pattern, 1);
            
            // Wait for transfer complete
            wait_for_fwe();
            @(negedge Clk);
            
            if (RD !== expected) begin
                $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] LSB-first capture mismatch: expected %02h, got %02h", expected, RD);
            end
            
            wait_for_fwe_clear();
            @(negedge Clk);
        end
    endtask
    
    // Test 2: MSB-first capture with alternating bits
    task test_msb_first_capture();
        $display("  Testing MSB-first capture...");
        
        // Test with pattern 0xA5 (10100101) - MSB first means bit7 first
        // MISO sequence: 1,0,1,0,0,1,0,1 (MSB first)
        // Expected RD: 0xA5
        begin
            logic [7:0] miso_pattern = 8'b10100101; // MSB first order
            logic [7:0] expected = 8'b10100101;
            
            Mode = 2'b00;
            LSB = 0;
            Rate = 3'b000;
            DAV = 1;
            TD = 9'b0;
            
            @(negedge Clk);
            DAV = 0;
            
            wait_for_ss_low();
            
            // Drive MISO bits MSB first
            drive_miso_bits(miso_pattern, 0);
            
            wait_for_fwe();
            @(negedge Clk);
            
            if (RD !== expected) begin
                $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] MSB-first capture mismatch: expected %02h, got %02h", expected, RD);
            end
            
            wait_for_fwe_clear();
            @(negedge Clk);
        end
    endtask
    
    // Test 3: MISO captured high (all ones)
    task test_miso_captured_high();
        $display("  Testing MISO captured high...");
        
        // All ones pattern
        begin
            logic [7:0] expected = 8'hFF;
            
            Mode = 2'b00;
            LSB = 0;
            Rate = 3'b000;
            DAV = 1;
            TD = 9'b0;
            
            @(negedge Clk);
            DAV = 0;
            
            wait_for_ss_low();
            
            // Drive MISO high for all bits
            drive_miso_bits(8'hFF, 0);
            
            wait_for_fwe();
            @(negedge Clk);
            
            if (RD !== expected) begin
                $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] MISO high capture mismatch: expected %02h, got %02h", expected, RD);
            end
            
            wait_for_fwe_clear();
            @(negedge Clk);
        end
    endtask
    
    // Test 4: MISO captured low (all zeros)
    task test_miso_captured_low();
        $display("  Testing MISO captured low...");
        
        // All zeros pattern
        begin
            logic [7:0] expected = 8'h00;
            
            Mode = 2'b00;
            LSB = 0;
            Rate = 3'b000;
            DAV = 1;
            TD = 9'b0;
            
            @(negedge Clk);
            DAV = 0;
            
            wait_for_ss_low();
            
            // Drive MISO low for all bits
            drive_miso_bits(8'h00, 0);
            
            wait_for_fwe();
            @(negedge Clk);
            
            if (RD !== expected) begin
                $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] MISO low capture mismatch: expected %02h, got %02h", expected, RD);
            end
            
            wait_for_fwe_clear();
            @(negedge Clk);
        end
    endtask
    
    // Test 5: LSB-first with specific pattern
    task test_lsb_first_pattern();
        $display("  Testing LSB-first with pattern 0x5A...");
        
        // Pattern 0x5A (01011010) - LSB first means bit0 first
        // MISO sequence: 0,1,0,1,1,0,1,0 (LSB first)
        // Expected RD: 0x5A
        begin
            logic [7:0] miso_pattern = 8'b01011010;
            logic [7:0] expected = 8'b01011010;
            
            Mode = 2'b00;
            LSB = 1;
            Rate = 3'b000;
            DAV = 1;
            TD = 9'b0;
            
            @(negedge Clk);
            DAV = 0;
            
            wait_for_ss_low();
            
            drive_miso_bits(miso_pattern, 1);
            
            wait_for_fwe();
            @(negedge Clk);
            
            if (RD !== expected) begin
                $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] LSB-first pattern mismatch: expected %02h, got %02h", expected, RD);
            end
            
            wait_for_fwe_clear();
            @(negedge Clk);
        end
    endtask
    
    // Test 6: MSB-first with specific pattern
    task test_msb_first_pattern();
        $display("  Testing MSB-first with pattern 0x5A...");
        
        // Pattern 0x5A (01011010) - MSB first means bit7 first
        // MISO sequence: 0,1,0,1,1,0,1,0 (MSB first)
        // Expected RD: 0x5A
        begin
            logic [7:0] miso_pattern = 8'b01011010;
            logic [7:0] expected = 8'b01011010;
            
            Mode = 2'b00;
            LSB = 0;
            Rate = 3'b000;
            DAV = 1;
            TD = 9'b0;
            
            @(negedge Clk);
            DAV = 0;
            
            wait_for_ss_low();
            
            drive_miso_bits(miso_pattern, 0);
            
            wait_for_fwe();
            @(negedge Clk);
            
            if (RD !== expected) begin
                $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] MSB-first pattern mismatch: expected %02h, got %02h", expected, RD);
            end
            
            wait_for_fwe_clear();
            @(negedge Clk);
        end
    endtask
    
    // Test 7: Different SPI modes
    task test_spi_modes();
        $display("  Testing different SPI modes...");
        
        // Test mode 1 (CPOL=0, CPHA=1)
        begin
            logic [7:0] miso_pattern = 8'b11001100;
            logic [7:0] expected = 8'b11001100;
            
            Mode = 2'b01;
            LSB = 0;
            Rate = 3'b000;
            DAV = 1;
            TD = 9'b0;
            
            @(negedge Clk);
            DAV = 0;
            
            wait_for_ss_low();
            
            // For mode 1, DUT samples on negedge SCK, so drive on posedge
            for (int i = 7; i >= 0; i--) begin
                int timeout = 0;
                while (SCK !== 1) begin
                    @(negedge Clk);
                    timeout++;
                    if (timeout > 1000) begin
                        $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] Timeout waiting for SCK high");
                    end
                end
                MISO = miso_pattern[i];
                timeout = 0;
                while (SCK !== 0) begin
                    @(negedge Clk);
                    timeout++;
                    if (timeout > 1000) begin
                        $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] Timeout waiting for SCK low");
                    end
                end
            end
            
            wait_for_fwe();
            @(negedge Clk);
            
            if (RD !== expected) begin
                $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] Mode 1 capture mismatch: expected %02h, got %02h", expected, RD);
            end
            
            wait_for_fwe_clear();
            @(negedge Clk);
        end
        
        // Test mode 2 (CPOL=1, CPHA=0)
        begin
            logic [7:0] miso_pattern = 8'b10101010;
            logic [7:0] expected = 8'b10101010;
            
            Mode = 2'b10;
            LSB = 0;
            Rate = 3'b000;
            DAV = 1;
            TD = 9'b0;
            
            @(negedge Clk);
            DAV = 0;
            
            wait_for_ss_low();
            
            // For mode 2, DUT samples on negedge SCK, so drive on posedge
            for (int i = 7; i >= 0; i--) begin
                int timeout = 0;
                while (SCK !== 1) begin
                    @(negedge Clk);
                    timeout++;
                    if (timeout > 1000) begin
                        $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] Timeout waiting for SCK high");
                    end
                end
                MISO = miso_pattern[i];
                timeout = 0;
                while (SCK !== 0) begin
                    @(negedge Clk);
                    timeout++;
                    if (timeout > 1000) begin
                        $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] Timeout waiting for SCK low");
                    end
                end
            end
            
            wait_for_fwe();
            @(negedge Clk);
            
            if (RD !== expected) begin
                $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] Mode 2 capture mismatch: expected %02h, got %02h", expected, RD);
            end
            
            wait_for_fwe_clear();
            @(negedge Clk);
        end
        
        // Test mode 3 (CPOL=1, CPHA=1)
        begin
            logic [7:0] miso_pattern = 8'b01010101;
            logic [7:0] expected = 8'b01010101;
            
            Mode = 2'b11;
            LSB = 0;
            Rate = 3'b000;
            DAV = 1;
            TD = 9'b0;
            
            @(negedge Clk);
            DAV = 0;
            
            wait_for_ss_low();
            
            // For mode 3, DUT samples on posedge SCK, so drive on negedge
            for (int i = 7; i >= 0; i--) begin
                int timeout = 0;
                while (SCK !== 0) begin
                    @(negedge Clk);
                    timeout++;
                    if (timeout > 1000) begin
                        $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] Timeout waiting for SCK low");
                    end
                end
                MISO = miso_pattern[i];
                timeout = 0;
                while (SCK !== 1) begin
                    @(negedge Clk);
                    timeout++;
                    if (timeout > 1000) begin
                        $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] Timeout waiting for SCK high");
                    end
                end
            end
            
            wait_for_fwe();
            @(negedge Clk);
            
            if (RD !== expected) begin
                $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] Mode 3 capture mismatch: expected %02h, got %02h", expected, RD);
            end
            
            wait_for_fwe_clear();
            @(negedge Clk);
        end
    endtask
    
    // Test 8: Different rates
    task test_rates();
        $display("  Testing different rates...");
        
        // Test rate 1
        begin
            logic [7:0] miso_pattern = 8'b11110000;
            logic [7:0] expected = 8'b11110000;
            
            Mode = 2'b00;
            LSB = 0;
            Rate = 3'b001;
            DAV = 1;
            TD = 9'b0;
            
            @(negedge Clk);
            DAV = 0;
            
            wait_for_ss_low();
            
            // For mode 0, DUT samples on posedge SCK, so drive on negedge
            for (int i = 7; i >= 0; i--) begin
                int timeout = 0;
                while (SCK !== 0) begin
                    @(negedge Clk);
                    timeout++;
                    if (timeout > 1000) begin
                        $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] Timeout waiting for SCK low");
                    end
                end
                MISO = miso_pattern[i];
                timeout = 0;
                while (SCK !== 1) begin
                    @(negedge Clk);
                    timeout++;
                    if (timeout > 1000) begin
                        $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] Timeout waiting for SCK high");
                    end
                end
            end
            
            wait_for_fwe();
            @(negedge Clk);
            
            if (RD !== expected) begin
                $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] Rate 1 capture mismatch: expected %02h, got %02h", expected, RD);
            end
            
            wait_for_fwe_clear();
            @(negedge Clk);
        end
        
        // Test rate 7 (max)
        begin
            logic [7:0] miso_pattern = 8'b00001111;
            logic [7:0] expected = 8'b00001111;
            
            Mode = 2'b00;
            LSB = 0;
            Rate = 3'b111;
            DAV = 1;
            TD = 9'b0;
            
            @(negedge Clk);
            DAV = 0;
            
            wait_for_ss_low();
            
            // For mode 0, DUT samples on posedge SCK, so drive on negedge
            for (int i = 7; i >= 0; i--) begin
                int timeout = 0;
                while (SCK !== 0) begin
                    @(negedge Clk);
                    timeout++;
                    if (timeout > 1000) begin
                        $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] Timeout waiting for SCK low");
                    end
                end
                MISO = miso_pattern[i];
                timeout = 0;
                while (SCK !== 1) begin
                    @(negedge Clk);
                    timeout++;
                    if (timeout > 1000) begin
                        $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] Timeout waiting for SCK high");
                    end
                end
            end
            
            wait_for_fwe();
            @(negedge Clk);
            
            if (RD !== expected) begin
                $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] Rate 7 capture mismatch: expected %02h, got %02h", expected, RD);
            end
            
            wait_for_fwe_clear();
            @(negedge Clk);
        end
    endtask
    
    // Test 9: Random patterns
    task test_random_patterns();
        $display("  Testing random patterns...");
        
        for (int test = 0; test < 5; test++) begin
            logic [7:0] pattern;
            logic [7:0] expected;
            
            // Generate random pattern
            pattern = $urandom;
            expected = pattern;
            
            // Test LSB-first
            begin
                Mode = 2'b00;
                LSB = 1;
                Rate = 3'b000;
                DAV = 1;
                TD = 9'b0;
                
                @(negedge Clk);
                DAV = 0;
                
                wait_for_ss_low();
                
                drive_miso_bits(pattern, 1);
                
                wait_for_fwe();
                @(negedge Clk);
                
                if (RD !== expected) begin
                    $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] Random LSB-first capture mismatch: expected %02h, got %02h", expected, RD);
                end
                
                wait_for_fwe_clear();
                @(negedge Clk);
            end
            
            // Test MSB-first
            begin
                Mode = 2'b00;
                LSB = 0;
                Rate = 3'b000;
                DAV = 1;
                TD = 9'b0;
                
                @(negedge Clk);
                DAV = 0;
                
                wait_for_ss_low();
                
                drive_miso_bits(pattern, 0);
                
                wait_for_fwe();
                @(negedge Clk);
                
                if (RD !== expected) begin
                    $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] Random MSB-first capture mismatch: expected %02h, got %02h", expected, RD);
                end
                
                wait_for_fwe_clear();
                @(negedge Clk);
            end
        end
    endtask
    
    // Initial block to run tests
    initial begin
        // Initialize clock
        Clk = 0;
        
        // Reset DUT
        reset_dut();
        
        $display("Starting REQ_DATA_SHIFT_IN tests...");
        
        // Run all tests
        test_lsb_first_capture();
        test_msb_first_capture();
        test_miso_captured_high();
        test_miso_captured_low();
        test_lsb_first_pattern();
        test_msb_first_pattern();
        test_spi_modes();
        test_rates();
        test_random_patterns();
        
        // All tests passed
        $display("PASS: [REQ_DATA_SHIFT_IN]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #1000000;
        $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] Testbench timeout");
    end

endmodule
