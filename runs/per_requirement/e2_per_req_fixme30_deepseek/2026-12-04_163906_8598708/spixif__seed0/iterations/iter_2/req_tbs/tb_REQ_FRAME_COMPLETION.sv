module tb_REQ_FRAME_COMPLETION;
    // DUT signals
    reg Rst, Clk, LSB, DAV;
    reg [1:0] Mode;
    reg [2:0] Rate;
    reg [8:0] TD;
    reg MISO;
    wire FRE, FWE;
    wire [7:0] RD;
    wire SS, SCK, MOSI;
    
    // Testbench control
    integer test_count = 0;
    reg fre_seen;
    reg ss_low_seen;
    reg fwe_seen;
    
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
    
    // Task to reset DUT
    task reset_dut();
        begin
            Rst = 1;
            Clk = 0;
            LSB = 0;
            Mode = 2'b00;
            Rate = 3'b000;
            DAV = 0;
            TD = 9'b0;
            MISO = 0;
            #(CLK_PERIOD);
            Rst = 0;
            #(CLK_PERIOD);
        end
    endtask
    
    // Task to wait for SS to go low (start of frame)
    task wait_for_ss_low();
        integer wait_count;
        begin
            wait_count = 0;
            ss_low_seen = 0;
            while (wait_count < 200) begin
                @(posedge Clk);
                #1;
                if (SS === 0) begin
                    ss_low_seen = 1;
                    break;
                end
                wait_count = wait_count + 1;
            end
            if (!ss_low_seen) begin
                $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] SS never asserted low");
            end
        end
    endtask
    
    // Task to monitor frame completion and check FRE
    task check_frame_completion(integer expect_fre);
        integer wait_count;
        integer sck_count;
        begin
            fre_seen = 0;
            wait_count = 0;
            sck_count = 0;
            
            // Monitor for frame completion - check FRE on every clock edge
            while (wait_count < 500) begin
                @(posedge Clk);
                #1;
                
                // Count SCK edges for reference
                if (SCK === 1) begin
                    sck_count = sck_count + 1;
                end
                
                // Check FRE assertion
                if (FRE === 1) begin
                    fre_seen = 1;
                end
                
                // Check if frame completed (SS goes high after being low)
                if (ss_low_seen && SS === 1 && sck_count >= 8) begin
                    break;
                end
                
                wait_count = wait_count + 1;
            end
            
            if (wait_count >= 500) begin
                $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] Frame did not complete within expected time");
            end
            
            // Check FRE based on expected behavior
            if (expect_fre && !fre_seen) begin
                $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] FRE not asserted during frame completion");
            end
            if (!expect_fre && fre_seen) begin
                $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] FRE asserted when DAV is low");
            end
        end
    endtask
    
    // Task to check SS deassertion after frame
    task check_ss_deasserted();
        integer wait_count;
        begin
            wait_count = 0;
            while (SS !== 1 && wait_count < 100) begin
                @(posedge Clk);
                #1;
                wait_count = wait_count + 1;
            end
            if (wait_count >= 100) begin
                $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] SS not deasserted after frame");
            end
        end
    endtask
    
    // Task to check FWE assertion
    task check_fwe_asserted();
        integer wait_count;
        begin
            wait_count = 0;
            fwe_seen = 0;
            while (wait_count < 100) begin
                @(posedge Clk);
                #1;
                if (FWE === 1) begin
                    fwe_seen = 1;
                    break;
                end
                wait_count = wait_count + 1;
            end
            if (!fwe_seen) begin
                $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] FWE not asserted after frame");
            end
        end
    endtask
    
    // Test 1: frame_complete_with_data
    task test_frame_complete_with_data();
        begin
            $display("Starting test: frame_complete_with_data");
            reset_dut();
            
            // Configure for MSB-first, Mode 0, slow rate
            LSB = 0;
            Mode = 2'b00;
            Rate = 3'b001;
            DAV = 1;
            TD = 9'b1_10101010; // 9-bit data with read/write bit
            MISO = 1; // Provide some data on MISO
            
            // Start frame
            @(posedge Clk);
            #1;
            
            // Wait for SS to go low
            wait_for_ss_low();
            
            // Check frame completion and FRE (expect FRE since DAV is high)
            check_frame_completion(1);
            
            // Check SS deasserted
            check_ss_deasserted();
            
            // Check FWE asserted
            check_fwe_asserted();
            
            test_count = test_count + 1;
            $display("Test frame_complete_with_data passed");
        end
    endtask
    
    // Test 2: frame_complete_no_data
    task test_frame_complete_no_data();
        begin
            $display("Starting test: frame_complete_no_data");
            reset_dut();
            
            // Configure for MSB-first, Mode 0, slow rate
            LSB = 0;
            Mode = 2'b00;
            Rate = 3'b001;
            DAV = 0; // No data available
            TD = 9'b0;
            MISO = 0;
            
            // Start frame
            @(posedge Clk);
            #1;
            
            // Wait for SS to go low (frame should still start)
            wait_for_ss_low();
            
            // Check frame completion - FRE should NOT be asserted when DAV is low
            check_frame_completion(0);
            
            // Check SS deasserted
            check_ss_deasserted();
            
            // Check FWE asserted (data still received)
            check_fwe_asserted();
            
            test_count = test_count + 1;
            $display("Test frame_complete_no_data passed");
        end
    endtask
    
    // Test 3: ss_deasserted
    task test_ss_deasserted();
        begin
            $display("Starting test: ss_deasserted");
            reset_dut();
            
            // Configure for MSB-first, Mode 0, slow rate
            LSB = 0;
            Mode = 2'b00;
            Rate = 3'b001;
            DAV = 1;
            TD = 9'b1_01010101;
            MISO = 0;
            
            // Start frame
            @(posedge Clk);
            #1;
            
            // Wait for SS to go low
            wait_for_ss_low();
            
            // Check frame completion and FRE
            check_frame_completion(1);
            
            // Check SS deasserted
            check_ss_deasserted();
            
            // Verify SS remains high after frame
            #(CLK_PERIOD);
            if (SS !== 1) begin
                $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] SS not staying high after frame");
            end
            
            test_count = test_count + 1;
            $display("Test ss_deasserted passed");
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        Clk = 0;
        Rst = 0;
        LSB = 0;
        Mode = 2'b00;
        Rate = 3'b000;
        DAV = 0;
        TD = 9'b0;
        MISO = 0;
        
        // Run tests
        test_frame_complete_with_data();
        test_frame_complete_no_data();
        test_ss_deasserted();
        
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
