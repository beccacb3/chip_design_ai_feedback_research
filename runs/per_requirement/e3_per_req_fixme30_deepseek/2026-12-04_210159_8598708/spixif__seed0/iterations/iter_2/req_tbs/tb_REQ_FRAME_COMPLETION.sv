module tb_REQ_FRAME_COMPLETION;
    // DUT signals
    logic Rst, Clk, LSB, DAV, MISO;
    logic [1:0] Mode;
    logic [2:0] Rate;
    logic [8:0] TD;
    logic FRE, FWE, SS, SCK, MOSI;
    logic [7:0] RD;
    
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
    
    // Task: Reset DUT
    task reset_dut();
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
    
    // Task: Wait for frame completion (FRE or FWE) with timeout
    // Returns 1 if FRE observed, 2 if FWE observed, 0 on timeout
    task wait_frame_completion(output int result);
        begin
            integer timeout;
            timeout = 0;
            result = 0;
            while (timeout < 2000) begin
                @(posedge Clk);
                #1;
                if (FRE === 1) begin
                    result = 1;
                    return;
                end
                if (FWE === 1) begin
                    result = 2;
                    return;
                end
                timeout++;
            end
            $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] Timeout waiting for frame completion");
        end
    endtask
    
    // Task: Wait for SS deassertion with timeout
    task wait_ss_high();
        begin
            integer timeout;
            timeout = 0;
            while (SS !== 1) begin
                @(posedge Clk);
                #1;
                timeout++;
                if (timeout > 2000) begin
                    $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] Timeout waiting for SS high");
                end
            end
        end
    endtask
    
    // Task: Start a frame transfer
    task start_transfer(input [8:0] data, input logic lsb, input logic [1:0] mode, input logic [2:0] rate);
        begin
            LSB = lsb;
            Mode = mode;
            Rate = rate;
            TD = data;
            DAV = 1;
            @(posedge Clk);
            #1;
        end
    endtask
    
    // Task: Complete a frame and verify FRE, FWE, SS
    // This task keeps DAV high until all completion signals are observed
    task complete_frame_check();
        begin
            int result;
            logic fre_seen, fwe_seen;
            
            fre_seen = 0;
            fwe_seen = 0;
            
            // Wait for first completion signal
            wait_frame_completion(result);
            
            // Check FRE if it was the first signal
            if (result == 1) begin
                fre_seen = 1;
                if (FRE !== 1) begin
                    $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] FRE not asserted");
                end
                // Check FWE on same or next cycle
                if (FWE === 1) begin
                    fwe_seen = 1;
                end
            end else if (result == 2) begin
                fwe_seen = 1;
                if (FWE !== 1) begin
                    $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] FWE not asserted");
                end
                // Check FRE on same or next cycle
                if (FRE === 1) begin
                    fre_seen = 1;
                end
            end
            
            // Wait for both signals if not yet seen
            if (!fre_seen) begin
                wait_frame_completion(result);
                if (result == 1) begin
                    fre_seen = 1;
                    if (FRE !== 1) begin
                        $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] FRE not asserted");
                    end
                end else if (result == 2) begin
                    fwe_seen = 1;
                    if (FWE !== 1) begin
                        $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] FWE not asserted");
                    end
                end
            end
            
            if (!fwe_seen) begin
                wait_frame_completion(result);
                if (result == 2) begin
                    fwe_seen = 1;
                    if (FWE !== 1) begin
                        $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] FWE not asserted");
                    end
                end
            end
            
            // Verify both signals were seen
            if (!fre_seen) begin
                $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] FRE never asserted during frame");
            end
            if (!fwe_seen) begin
                $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] FWE never asserted during frame");
            end
            
            // Wait for SS deassertion
            wait_ss_high();
            if (SS !== 1) begin
                $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] SS not deasserted");
            end
            
            // Deassert DAV after frame completion
            DAV = 0;
            @(posedge Clk);
            #1;
        end
    endtask
    
    // Test 1: frame_complete_with_data
    task test_frame_complete_with_data();
        begin
            reset_dut();
            start_transfer(9'h0A5, 0, 2'b00, 3'b001);
            complete_frame_check();
            
            // Check received data (MISO is 0, so RD should be 0)
            if (RD !== 8'h00) begin
                $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] RD mismatch: expected 0x00, got 0x%02h", RD);
            end
        end
    endtask
    
    // Test 2: frame_complete_no_data
    task test_frame_complete_no_data();
        begin
            reset_dut();
            
            // Configure but no DAV
            LSB = 0;
            Mode = 2'b00;
            Rate = 3'b001;
            TD = 9'b0;
            DAV = 0;
            
            // Run for several clock cycles
            repeat (20) @(posedge Clk);
            #1;
            
            // FRE should not be asserted without DAV
            if (FRE !== 0) begin
                $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] FRE asserted without DAV");
            end
            
            // SS should remain high
            if (SS !== 1) begin
                $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] SS asserted without DAV");
            end
        end
    endtask
    
    // Test 3: ss_deasserted
    task test_ss_deasserted();
        begin
            reset_dut();
            start_transfer(9'h1FF, 0, 2'b00, 3'b001);
            complete_frame_check();
        end
    endtask
    
    // Test 4: Multiple frames with data
    task test_multiple_frames();
        begin
            integer i;
            logic [7:0] test_data;
            
            reset_dut();
            
            // Configure
            LSB = 0;
            Mode = 2'b00;
            Rate = 3'b001;
            
            // Send multiple frames
            for (i = 0; i < 3; i++) begin
                test_data = 8'h00 + i;
                start_transfer({1'b0, test_data}, 0, 2'b00, 3'b001);
                complete_frame_check();
            end
        end
    endtask
    
    // Test 5: LSB-first mode
    task test_lsb_first();
        begin
            reset_dut();
            start_transfer(9'h0A5, 1, 2'b00, 3'b001);
            complete_frame_check();
        end
    endtask
    
    // Test 6: Different SPI modes
    task test_spi_modes();
        begin
            integer mode;
            
            for (mode = 0; mode < 4; mode++) begin
                reset_dut();
                start_transfer(9'h0FF, 0, mode[1:0], 3'b001);
                complete_frame_check();
            end
        end
    endtask
    
    // Test 7: Different rates
    task test_rates();
        begin
            integer rate;
            
            for (rate = 0; rate < 8; rate++) begin
                reset_dut();
                start_transfer(9'h0FF, 0, 2'b00, rate[2:0]);
                complete_frame_check();
            end
        end
    endtask
    
    // Test 8: Data with MISO input
    task test_with_miso();
        begin
            reset_dut();
            
            // Configure
            LSB = 0;
            Mode = 2'b00;
            Rate = 3'b001;
            TD = 9'h0FF;
            MISO = 1; // Drive MISO high
            DAV = 1;
            
            @(posedge Clk);
            #1;
            
            // Wait for frame completion
            complete_frame_check();
            
            // Check received data (all ones from MISO)
            if (RD !== 8'hFF) begin
                $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] RD mismatch with MISO high: expected 0xFF, got 0x%02h", RD);
            end
            
            MISO = 0;
            @(posedge Clk);
            #1;
        end
    endtask
    
    // Main test sequence
    initial begin
        Clk = 0;
        Rst = 0;
        LSB = 0;
        Mode = 2'b00;
        Rate = 3'b000;
        DAV = 0;
        TD = 9'b0;
        MISO = 0;
        
        // Run all tests
        test_frame_complete_with_data();
        test_frame_complete_no_data();
        test_ss_deasserted();
        test_multiple_frames();
        test_lsb_first();
        test_spi_modes();
        test_rates();
        test_with_miso();
        
        // All tests passed
        $display("PASS: [REQ_FRAME_COMPLETION]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #500000;
        $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] Testbench timeout");
    end
    
endmodule
