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
    logic [7:0] expected_rd;
    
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
    
    // Task: Wait for frame completion
    task wait_frame_complete();
        begin
            // Wait for FRE assertion
            wait(FRE == 1);
            #1;
        end
    endtask
    
    // Task: Check SS deassertion
    task check_ss_deasserted();
        begin
            // After FRE, SS should eventually go high
            wait(SS == 1);
            #1;
            if (SS !== 1) begin
                $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] SS not deasserted after frame completion");
            end
        end
    endtask
    
    // Test 1: frame_complete_with_data
    task test_frame_complete_with_data();
        begin
            logic [7:0] test_data;
            test_data = 8'hA5;
            
            reset_dut();
            
            // Configure for simple mode
            LSB = 0;
            Mode = 2'b00;
            Rate = 3'b001;
            TD = {1'b0, test_data};
            DAV = 1;
            
            // Start transfer
            @(posedge Clk);
            #1;
            
            // Wait for frame completion
            wait_frame_complete();
            
            // Check FRE is high
            if (FRE !== 1) begin
                $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] FRE not asserted when frame complete with data");
            end
            
            // Check SS deassertion
            check_ss_deasserted();
            
            // Check FWE should be high after frame
            if (FWE !== 1) begin
                $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] FWE not asserted after frame complete");
            end
            
            // Check received data (MISO is 0, so RD should be 0)
            if (RD !== 8'h00) begin
                $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] RD mismatch: expected 0x00, got 0x%02h", RD);
            end
            
            // Deassert DAV
            DAV = 0;
            @(posedge Clk);
            #1;
        end
    endtask
    
    // Test 2: frame_complete_no_data
    task test_frame_complete_no_data();
        begin
            reset_dut();
            
            // Configure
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
            
            // Configure
            LSB = 0;
            Mode = 2'b00;
            Rate = 3'b001;
            TD = 9'h1FF; // All ones
            DAV = 1;
            
            // Start transfer
            @(posedge Clk);
            #1;
            
            // Wait for frame completion
            wait_frame_complete();
            
            // Check SS is deasserted (high)
            if (SS !== 1) begin
                $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] SS not deasserted after frame completion");
            end
            
            // Check FRE is high
            if (FRE !== 1) begin
                $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] FRE not asserted when frame complete");
            end
            
            DAV = 0;
            @(posedge Clk);
            #1;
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
                TD = {1'b0, test_data};
                DAV = 1;
                
                @(posedge Clk);
                #1;
                
                // Wait for frame completion
                wait_frame_complete();
                
                // Check FRE
                if (FRE !== 1) begin
                    $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] FRE not asserted for frame %0d", i);
                end
                
                // Check SS deassertion
                check_ss_deasserted();
                
                // Deassert DAV
                DAV = 0;
                @(posedge Clk);
                #1;
            end
        end
    endtask
    
    // Test 5: LSB-first mode
    task test_lsb_first();
        begin
            reset_dut();
            
            // Configure LSB-first
            LSB = 1;
            Mode = 2'b00;
            Rate = 3'b001;
            TD = 9'h0A5;
            DAV = 1;
            
            @(posedge Clk);
            #1;
            
            // Wait for frame completion
            wait_frame_complete();
            
            // Check FRE
            if (FRE !== 1) begin
                $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] FRE not asserted in LSB-first mode");
            end
            
            // Check SS deassertion
            check_ss_deasserted();
            
            DAV = 0;
            @(posedge Clk);
            #1;
        end
    endtask
    
    // Test 6: Different SPI modes
    task test_spi_modes();
        begin
            integer mode;
            
            for (mode = 0; mode < 4; mode++) begin
                reset_dut();
                
                // Configure
                LSB = 0;
                Mode = mode[1:0];
                Rate = 3'b001;
                TD = 9'h0FF;
                DAV = 1;
                
                @(posedge Clk);
                #1;
                
                // Wait for frame completion
                wait_frame_complete();
                
                // Check FRE
                if (FRE !== 1) begin
                    $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] FRE not asserted in mode %0d", mode);
                end
                
                // Check SS deassertion
                check_ss_deasserted();
                
                DAV = 0;
                @(posedge Clk);
                #1;
            end
        end
    endtask
    
    // Test 7: Different rates
    task test_rates();
        begin
            integer rate;
            
            for (rate = 0; rate < 8; rate++) begin
                reset_dut();
                
                // Configure
                LSB = 0;
                Mode = 2'b00;
                Rate = rate[2:0];
                TD = 9'h0FF;
                DAV = 1;
                
                @(posedge Clk);
                #1;
                
                // Wait for frame completion
                wait_frame_complete();
                
                // Check FRE
                if (FRE !== 1) begin
                    $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] FRE not asserted with rate %0d", rate);
                end
                
                // Check SS deassertion
                check_ss_deasserted();
                
                DAV = 0;
                @(posedge Clk);
                #1;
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
            wait_frame_complete();
            
            // Check FRE
            if (FRE !== 1) begin
                $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] FRE not asserted with MISO data");
            end
            
            // Check SS deassertion
            check_ss_deasserted();
            
            // Check received data (all ones from MISO)
            if (RD !== 8'hFF) begin
                $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] RD mismatch with MISO high: expected 0xFF, got 0x%02h", RD);
            end
            
            DAV = 0;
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
        #100000;
        $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] Testbench timeout");
    end
    
endmodule
