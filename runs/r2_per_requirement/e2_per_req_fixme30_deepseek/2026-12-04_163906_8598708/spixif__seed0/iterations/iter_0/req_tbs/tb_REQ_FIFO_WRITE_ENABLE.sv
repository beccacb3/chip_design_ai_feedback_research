module tb_REQ_FIFO_WRITE_ENABLE;
    // DUT signals
    logic Rst, Clk, LSB, DAV, MISO;
    logic [1:0] Mode;
    logic [2:0] Rate;
    logic [8:0] TD;
    logic FRE, FWE;
    logic [7:0] RD;
    logic SS, SCK, MOSI;
    
    // Testbench control
    int test_count = 0;
    int errors = 0;
    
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
        Rst = 1;
        DAV = 0;
        LSB = 0;
        Mode = 2'b00;
        Rate = 3'b000;
        TD = 9'b0;
        MISO = 0;
        @(negedge Clk);
        @(negedge Clk);
        Rst = 0;
        @(negedge Clk);
        @(negedge Clk);
    endtask
    
    // Task to wait for FWE assertion
    task wait_for_fwe;
        int wait_count;
        wait_count = 0;
        while (FWE !== 1) begin
            @(negedge Clk);
            wait_count++;
            if (wait_count > 1000) begin
                $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] FWE never asserted");
            end
        end
    endtask
    
    // Task to check FWE not asserted during transmission
    task check_fwe_not_asserted;
        int check_count;
        check_count = 0;
        while (SS === 0 && FWE !== 1) begin
            @(negedge Clk);
            check_count++;
            if (check_count > 1000) begin
                $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] SS stuck low");
            end
        end
        if (FWE === 1) begin
            $display("PASS: [REQ_FIFO_WRITE_ENABLE] FWE asserted at end of frame");
        end else begin
            $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] FWE not asserted when expected");
        end
    endtask
    
    // Test 1: fifo_write_ready - FWE asserted after full byte received
    task test_fifo_write_ready;
        // Reset and configure
        reset_dut();
        LSB = 0; // MSB first
        Mode = 2'b00; // SPI mode 0
        Rate = 3'b001; // Some rate
        TD = 9'b0_10101010; // Data to send
        DAV = 1;
        @(negedge Clk);
        DAV = 0;
        
        // Wait for FWE to be asserted
        wait_for_fwe();
        
        // Check FWE is high
        if (FWE !== 1) begin
            $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] FWE not high after frame");
        end
        
        // Check RD has received data (MISO was 0, so RD should be 0)
        if (RD !== 8'h00) begin
            $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] RD incorrect, got %h", RD);
        end
        
        // Check SS returned high
        if (SS !== 1) begin
            $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] SS not high after frame");
        end
        
        $display("PASS: [REQ_FIFO_WRITE_ENABLE] fifo_write_ready test completed");
        test_count++;
    endtask
    
    // Test 2: fifo_write_not_ready - FWE not asserted before full byte
    task test_fifo_write_not_ready;
        // Reset and configure
        reset_dut();
        LSB = 0;
        Mode = 2'b00;
        Rate = 3'b001;
        TD = 9'b0_10101010;
        DAV = 1;
        @(negedge Clk);
        DAV = 0;
        
        // Check FWE is not asserted immediately after DAV
        if (FWE === 1) begin
            $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] FWE asserted before frame complete");
        end
        
        // Check FWE not asserted during transmission (while SS is low)
        // Wait a few clocks and check FWE remains low
        repeat (4) @(negedge Clk);
        if (FWE === 1) begin
            $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] FWE asserted during transmission");
        end
        
        // Now wait for FWE to be asserted (frame complete)
        wait_for_fwe();
        
        // Verify FWE is high
        if (FWE !== 1) begin
            $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] FWE not high after frame");
        end
        
        $display("PASS: [REQ_FIFO_WRITE_ENABLE] fifo_write_not_ready test completed");
        test_count++;
    endtask
    
    // Test 3: FWE with LSB first
    task test_fifo_write_lsb;
        reset_dut();
        LSB = 1; // LSB first
        Mode = 2'b01; // Different mode
        Rate = 3'b010;
        TD = 9'b1_11001100;
        DAV = 1;
        @(negedge Clk);
        DAV = 0;
        
        // Check FWE not asserted early
        if (FWE === 1) begin
            $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] FWE asserted early in LSB mode");
        end
        
        wait_for_fwe();
        
        if (FWE !== 1) begin
            $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] FWE not high in LSB mode");
        end
        
        $display("PASS: [REQ_FIFO_WRITE_ENABLE] fifo_write_lsb test completed");
        test_count++;
    endtask
    
    // Test 4: FWE with different SPI modes
    task test_fifo_write_modes;
        for (int mode = 0; mode < 4; mode++) begin
            reset_dut();
            LSB = 0;
            Mode = mode[1:0];
            Rate = 3'b001;
            TD = 9'b0_10101010;
            DAV = 1;
            @(negedge Clk);
            DAV = 0;
            
            // Check FWE not asserted early
            if (FWE === 1) begin
                $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] FWE asserted early in mode %0d", mode);
            end
            
            wait_for_fwe();
            
            if (FWE !== 1) begin
                $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] FWE not high in mode %0d", mode);
            end
            
            $display("PASS: [REQ_FIFO_WRITE_ENABLE] mode %0d test completed", mode);
            test_count++;
        end
    endtask
    
    // Test 5: FWE with different rates
    task test_fifo_write_rates;
        for (int rate = 0; rate < 8; rate++) begin
            reset_dut();
            LSB = 0;
            Mode = 2'b00;
            Rate = rate[2:0];
            TD = 9'b0_10101010;
            DAV = 1;
            @(negedge Clk);
            DAV = 0;
            
            // Check FWE not asserted early
            if (FWE === 1) begin
                $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] FWE asserted early with rate %0d", rate);
            end
            
            wait_for_fwe();
            
            if (FWE !== 1) begin
                $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] FWE not high with rate %0d", rate);
            end
            
            $display("PASS: [REQ_FIFO_WRITE_ENABLE] rate %0d test completed", rate);
            test_count++;
        end
    endtask
    
    // Test 6: FWE with MISO data
    task test_fifo_write_miso;
        reset_dut();
        LSB = 0;
        Mode = 2'b00;
        Rate = 3'b001;
        TD = 9'b0_10101010;
        DAV = 1;
        
        // Drive MISO with data during transmission
        fork
            begin
                // Drive MISO with pattern
                int bit_count = 0;
                while (SS === 0) begin
                    @(negedge Clk);
                    if (SCK === 1) begin
                        MISO = (bit_count % 2 == 0) ? 1'b1 : 1'b0;
                        bit_count++;
                    end
                end
            end
        join_none
        
        @(negedge Clk);
        DAV = 0;
        
        wait_for_fwe();
        
        if (FWE !== 1) begin
            $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] FWE not high with MISO data");
        end
        
        // Check RD has some data (not all zeros)
        if (RD === 8'h00) begin
            $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] RD should have data from MISO");
        end
        
        $display("PASS: [REQ_FIFO_WRITE_ENABLE] fifo_write_miso test completed");
        test_count++;
    endtask
    
    // Test 7: FWE not asserted when DAV is low
    task test_fifo_write_no_dav;
        reset_dut();
        LSB = 0;
        Mode = 2'b00;
        Rate = 3'b001;
        TD = 9'b0_10101010;
        DAV = 0; // No data available
        
        // Wait some clocks
        repeat (10) @(negedge Clk);
        
        // FWE should not be asserted
        if (FWE === 1) begin
            $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] FWE asserted without DAV");
        end
        
        $display("PASS: [REQ_FIFO_WRITE_ENABLE] fifo_write_no_dav test completed");
        test_count++;
    endtask
    
    // Test 8: FWE pulse behavior - should be high only briefly
    task test_fifo_write_pulse;
        reset_dut();
        LSB = 0;
        Mode = 2'b00;
        Rate = 3'b001;
        TD = 9'b0_10101010;
        DAV = 1;
        @(negedge Clk);
        DAV = 0;
        
        wait_for_fwe();
        
        // FWE should be high
        if (FWE !== 1) begin
            $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] FWE not high at frame end");
        end
        
        // After a few clocks, FWE should go low (pulse behavior)
        repeat (2) @(negedge Clk);
        if (FWE === 1) begin
            $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] FWE stays high too long");
        end
        
        $display("PASS: [REQ_FIFO_WRITE_ENABLE] fifo_write_pulse test completed");
        test_count++;
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        Rst = 1;
        DAV = 0;
        LSB = 0;
        Mode = 2'b00;
        Rate = 3'b000;
        TD = 9'b0;
        MISO = 0;
        
        // Wait for reset
        @(negedge Clk);
        @(negedge Clk);
        Rst = 0;
        @(negedge Clk);
        @(negedge Clk);
        
        // Run tests
        test_fifo_write_ready();
        test_fifo_write_not_ready();
        test_fifo_write_lsb();
        test_fifo_write_modes();
        test_fifo_write_rates();
        test_fifo_write_miso();
        test_fifo_write_no_dav();
        test_fifo_write_pulse();
        
        // All tests passed
        $display("PASS: [REQ_FIFO_WRITE_ENABLE]");
        $finish;
    end
    
endmodule
